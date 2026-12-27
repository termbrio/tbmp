#Requires -Version 7.4
param([string]$RepositoryRoot = (Split-Path -Parent $PSScriptRoot))
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$market = Get-Content -LiteralPath "$RepositoryRoot/.agents/plugins/marketplace.json" -Raw | ConvertFrom-Json
$rows = @($market.plugins | Where-Object { $_.name -eq 'tba' -or $_.source.path -eq './plugins/tba' })
if ($rows.Count -ne 1 -or $rows[0].name -cne 'tba' -or $rows[0].source.source -cne 'local' -or
    $rows[0].source.path -cne './plugins/tba' -or $rows[0].policy.installation -cne 'AVAILABLE' -or
    $rows[0].policy.authentication -cne 'ON_INSTALL') { throw 'Invalid tba@tbmp entry.' }
$root = "$RepositoryRoot/plugins/tba"
$manifest = Get-Content -LiteralPath "$root/.codex-plugin/plugin.json" -Raw | ConvertFrom-Json -AsHashtable
if ($manifest.name -cne 'tba' -or $manifest.version -cne '0.1.0' -or $manifest.skills -cne './skills/' -or
    ($manifest.interface.capabilities -join ',') -cne 'Skills' -or
    @($manifest.Keys | Where-Object { $_ -notin 'name','version','description','author','skills','interface' }).Count -or
    @(Get-ChildItem -LiteralPath $root -Force -File -Recurse).Count -ne 2) { throw 'Expected a skills-only TBA plugin.' }
$guide = Get-Content -Raw -LiteralPath "$root/skills/tba-automation/SKILL.md"
foreach ($required in 'name: tba-automation','tba github fresh','--personal','tba inbox','tba_group_list',
    'tba_task_respond','tba group monitor','tba rule explain','tba_read_run','approval') {
    if (!$guide.Contains($required)) { throw "Missing Automation guidance for $required" }
}
Write-Host 'TBA plugin validation passed.'
