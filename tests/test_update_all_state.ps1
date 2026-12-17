#requires -Version 5.1
# Run with powershell.exe or pwsh; only temporary local files are touched.
$ErrorActionPreference = 'Stop'
$scriptPath = Join-Path (Split-Path -Parent $PSScriptRoot) 'environments/develop/update-all.ps1'
$tokens = $null
$parseErrors = $null
$ast = [System.Management.Automation.Language.Parser]::ParseFile($scriptPath,[ref]$tokens,[ref]$parseErrors)
if ($parseErrors.Count) { throw ($parseErrors | Out-String) }
$saveState = $ast.Find({
    param($node)
    $node -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $node.Name -eq 'Save-State'
}, $true)
if (-not $saveState) { throw 'Save-State function not found.' }

# Load only Save-State, not the deployment script (no Git, Docker or DB calls).
. ([scriptblock]::Create($saveState.Extent.Text))

$testDir = Join-Path ([IO.Path]::GetTempPath()) ('alice state test ' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $testDir | Out-Null
try {
    $statePath = Join-Path $testDir 'deployment.json'
    $state = @{web=@{source='first';config='config';buildHash='build';image='image'}}
    $PlanOnly = $true
    Save-State
    if (Test-Path -LiteralPath $statePath) { throw 'PlanOnly created a state file.' }

    $PlanOnly = $false
    Save-State
    $saved = Get-Content -LiteralPath $statePath -Raw | ConvertFrom-Json
    if ($saved.schema -ne 1 -or $saved.services.web.source -ne 'first') {
        throw 'Initial state was not saved correctly.'
    }

    $state.web.source = 'second'
    Save-State
    $saved = Get-Content -LiteralPath $statePath -Raw | ConvertFrom-Json
    if ($saved.schema -ne 1 -or $saved.services.web.source -ne 'second') {
        throw 'Existing state was not replaced correctly.'
    }

    $state.web.source = 'third'
    $PlanOnly = $true
    Save-State
    $saved = Get-Content -LiteralPath $statePath -Raw | ConvertFrom-Json
    if ($saved.services.web.source -ne 'second') { throw 'PlanOnly changed existing state.' }

    $files = @(Get-ChildItem -LiteralPath $testDir -Force)
    if ($files.Count -ne 1 -or $files[0].Name -ne 'deployment.json') {
        throw 'Unexpected temporary or backup files remain.'
    }
    Write-Host "PASS: Save-State ($($PSVersionTable.PSVersion))"
} finally {
    Remove-Item -LiteralPath $testDir -Recurse -Force
}
