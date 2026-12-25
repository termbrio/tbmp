#Requires -Version 5.1
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$agy = Get-Command agy -CommandType Application -ErrorAction Stop | Select-Object -First 1
$stage = Join-Path ([IO.Path]::GetTempPath()) ('termbrio-agy-' + [Guid]::NewGuid().ToString('N'))

& (Join-Path $PSScriptRoot 'build-agy-plugin.ps1') -OutputDirectory $stage
try {
    & $agy.Source plugin validate $stage
    if ($LASTEXITCODE -ne 0) {
        throw "Antigravity plugin validation failed with exit code $LASTEXITCODE."
    }

    & $agy.Source plugin install $stage
    if ($LASTEXITCODE -ne 0) {
        throw "Antigravity plugin installation failed with exit code $LASTEXITCODE."
    }
}
finally {
    if ((Split-Path -Parent (Resolve-Path -LiteralPath $stage).Path) -eq
        [IO.Path]::GetTempPath().TrimEnd([IO.Path]::DirectorySeparatorChar)) {
        Remove-Item -LiteralPath $stage -Recurse -Force
    }
}
