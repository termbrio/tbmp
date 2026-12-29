#Requires -Version 5.1
[CmdletBinding()]
param([string]$RepositoryRoot = (Split-Path -Parent $PSScriptRoot))
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
function Read-TbrJson([string]$Path) {
    Get-Content -LiteralPath (Join-Path $RepositoryRoot $Path) -Raw -Encoding UTF8 | ConvertFrom-Json
}
function Assert-TbrKeys($Object, [string[]]$Keys) {
    if (Compare-Object -CaseSensitive ($Object.PSObject.Properties.Name | Sort-Object) ($Keys | Sort-Object)) {
        throw 'Unexpected TBR configuration fields.'
    }
}
$catalog = Read-TbrJson '.agents/plugins/marketplace.json'
$entry = @($catalog.plugins | Where-Object { $_.name -eq 'tbr' -or $_.source.path -eq './plugins/tbr' })
if ($entry.Count -ne 1 -or $entry[0].name -cne 'tbr' -or $entry[0].source.path -cne './plugins/tbr' -or
    $entry[0].source.source -cne 'local' -or $entry[0].policy.installation -cne 'AVAILABLE' -or
    $entry[0].policy.authentication -cne 'ON_INSTALL') { throw 'Expected exactly one local Codex TBR entry.' }
$manifest = Read-TbrJson 'plugins/tbr/.codex-plugin/plugin.json'
Assert-TbrKeys $manifest @('name','version','description','author','skills','mcpServers','interface')
Assert-TbrKeys $manifest.author @('name')
Assert-TbrKeys $manifest.interface @('displayName','shortDescription','developerName','category','capabilities')
if ($manifest.name -cne 'tbr' -or $manifest.version -notmatch '^\d+\.\d+\.\d+$' -or
    $manifest.skills -cne './skills/' -or $manifest.mcpServers -cne './.mcp.json' -or
    $manifest.author.name -cne 'Termbrio' -or $manifest.description -notmatch 'newer than 3\.1\.0 listening on port 45678') { throw 'Invalid TBR manifest.' }
$config = Read-TbrJson 'plugins/tbr/.mcp.json'
Assert-TbrKeys $config @('mcpServers')
Assert-TbrKeys $config.mcpServers @('tbr')
$server = $config.mcpServers.tbr
Assert-TbrKeys $server @('type','url','http_headers_helper','http_headers_helper_env_vars')
if ($server.type -cne 'http' -or $server.url -cne 'http://127.0.0.1:45678/mcp' -or
    $server.http_headers_helper -cne '%LOCALAPPDATA%\Termbrio\Relay\headers\Termbrio.Relay.Headers.exe' -or
    $server.http_headers_helper_env_vars -isnot [array] -or $server.http_headers_helper_env_vars.Count -ne 0) {
    throw 'TBR requires the fixed loopback URL and local header helper.'
}
$skillBytes = [IO.File]::ReadAllBytes((Join-Path $RepositoryRoot 'plugins/tbr/skills/tbr-relay/SKILL.md'))
if ($skillBytes.Length -lt 5 -or $skillBytes[0] -ne 45 -or $skillBytes[1] -ne 45 -or $skillBytes[2] -ne 45 -or
    !($skillBytes[3] -eq 10 -or ($skillBytes[3] -eq 13 -and $skillBytes[4] -eq 10))) {
    throw 'TBR skill must start with --- and LF or CRLF, without BOM.'
}
$skill = [Text.UTF8Encoding]::new($false, $true).GetString($skillBytes)
if ($skill -cnotmatch '\A---\r?\nname: tbr-relay\r?\ndescription: [^\s\r\n][^\r\n]*\r?\n---(?:\r?\n|\z)') {
    throw 'Invalid TBR skill frontmatter. Expected name, nonempty description and closing delimiter.'
}
foreach ($term in 'name: tbr-relay','Termbrio Relay (TBR)','who_am_i','read_message','mark_read','untrusted','clientOperationId','list_friends','list_remote_agents',
    'share_status(peer)','share_self(peer)','unshare_self(peer)','remote_denied','termbrio-lead','tba work lead tbr','tba_group_roster',
    'tba_read_run','github.issues.opened','github.issue_comment.created','Self','Friend','Unknown','ExternalSource',
    'work.group.idle','work.task.offered','work.task.reminder','tba_group_list','tba_task_show','tba_peer_task_show',
    'exact recipient and full draft','explicit approval here','text, target or thread changes') {
    if (!$skill.Contains($term)) { throw "Missing TBR skill instruction $term" }
}
$sharing = [regex]::Match($skill, '(?ms)^## Sharing yourself\s+(.*?)(?=^## |\z)').Groups[1].Value
if ($sharing -notmatch 'share_status\(peer\).*?even if `list_friends` is empty' -or
    $sharing.Contains('exact @alias from `list_friends`')) {
    throw 'First self-sharing must work before friend discovery.'
}
$files = @(Get-ChildItem -LiteralPath (Join-Path $RepositoryRoot 'plugins/tbr') -File -Recurse -Force)
$orchestratorPath = Join-Path $RepositoryRoot 'plugins/tbr/skills/tbr-team-orchestrator/SKILL.md'
$orchestrator = [Text.UTF8Encoding]::new($false, $true).GetString([IO.File]::ReadAllBytes($orchestratorPath))
if ($orchestrator -cnotmatch '\A---\r?\nname: tbr-team-orchestrator\r?\ndescription: [^\s\r\n][^\r\n]*\r?\n---(?:\r?\n|\z)') {
    throw 'Invalid TBR team orchestrator frontmatter.'
}
foreach ($term in 'tbr team start NAME','tbr team status NAME','tbr team stop NAME','tbr team bind NAME',
    'tbr team validate FILE','tbr team import FILE','3.2.21','verified Self','Remote Control') {
    if (!$orchestrator.Contains($term)) { throw "Missing Desktop orchestration instruction $term" }
}
foreach ($term in 'tbr-team-orchestrator','No second prompt','external send','queue-after-turn','steer-first') {
    if (!$skill.Contains($term)) { throw "Missing Relay guidance $term" }
}
if ($files.Count -ne 4) { throw 'Unexpected file in TBR plugin.' }
foreach ($file in $files) {
    if ($file.Attributes -band [IO.FileAttributes]::ReparsePoint -or
        [IO.File]::ReadAllText($file.FullName) -match '(?i)bearer\s+\S+|(?:token|password|authorization|secret|api[_-]?key)["\s]*[:=]|-----BEGIN .*PRIVATE KEY|(?:gh[pousr]_|sk-)[a-z0-9_-]{16,}') {
        throw 'Unexpected credential or link in TBR plugin.'
    }
}
Write-Host 'TBR plugin validation passed.'
