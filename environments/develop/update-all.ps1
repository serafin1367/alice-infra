[CmdletBinding()]
param(
    [switch]$AssumeCurrentDeployed,
    [switch]$PlanOnly,
    [switch]$ForceRebuild,
    [switch]$Library
)

# Standalone incremental DEV deployment (Windows PowerShell 5.1+).
# Existing scripts, Git remotes, databases and volumes are not overwritten.
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '../../..')).Path
$infra = (Resolve-Path (Join-Path $PSScriptRoot '../..')).Path
$envFile = Join-Path $PSScriptRoot '.env'
$projectFile = Join-Path $infra 'config/github-gitlab-projects.json'
$composeArgs = @('compose','--project-directory',$PSScriptRoot,'--env-file',$envFile,'-f',(Join-Path $PSScriptRoot 'docker-compose.yml'))
if ($Library) { $composeArgs += @('-f',(Join-Path $PSScriptRoot 'docker-compose.library.yml')) }

function Invoke-Native {
    param([string]$Program,[string[]]$Arguments)
    $ErrorActionPreference = 'Continue'
    $result = & $Program @Arguments
    $code = $LASTEXITCODE
    if ($code -ne 0) { throw "$Program failed (exit $code): $($Arguments[0])" }
    return $result
}
function Invoke-Git {
    param([string]$Path,[string[]]$Arguments)
    Invoke-Native git (@('-C',$Path) + $Arguments)
}
function Invoke-Compose {
    param([string[]]$Arguments)
    Invoke-Native docker ($composeArgs + $Arguments)
}
function Get-Hash([string]$Value) {
    $sha = [Security.Cryptography.SHA256]::Create()
    try {
        return ([BitConverter]::ToString($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($Value)))).Replace('-','').ToLowerInvariant()
    } finally { $sha.Dispose() }
}
function Get-GitHead([string]$Path) {
    return ([string](Invoke-Git $Path @('rev-parse','HEAD'))).Trim()
}
function Get-Projects {
    $config = Get-Content -LiteralPath $projectFile -Raw | ConvertFrom-Json
    $owner = [string]$config.github_owner
    $branch = [string]$config.branch
    $projects = @($config.projects)
    if ($Library -and -not ($projects | Where-Object { $_.github -eq 'alice-microservices-library' })) {
        $projects += [pscustomobject]@{github='alice-microservices-library';gitlab='alice/microservices/library'}
    }
    if (-not ($projects | Where-Object { $_.github -eq 'iot-workshop' })) {
        $projects += [pscustomobject]@{github='iot-workshop';gitlab='alice/microservices/iot-workshop'}
    }
    foreach ($project in $projects) {
        $name = [string]$project.github
        $candidates = @()
        switch ($name) {
            'alice-infra' { $candidates = @($infra) }
            'alice-web' { $candidates = @((Join-Path $root 'alice-web')) }
            'alice-node' { $candidates = @((Join-Path $root 'node'),(Join-Path $root 'alice-node')) }
            'alice-desktop' { $candidates = @((Join-Path $root 'desktop'),(Join-Path $root 'alice-desktop')) }
            'alice-browser-extension' { $candidates = @((Join-Path $root 'browser-extension'),(Join-Path $root 'alice-browser-extension')) }
            default {
                $leaf = ([string]$project.gitlab).Split('/')[-1]
                if ($leaf -eq 'shop') { $leaf = 'shopping' }
                if ([string]$project.gitlab -like '*/microservices/*') {
                    $candidates = @((Join-Path $root "microservices/$($leaf.ToLowerInvariant())"))
                } else { $candidates = @((Join-Path $root $name)) }
            }
        }
        $existing = @($candidates | Where-Object { Test-Path -LiteralPath (Join-Path $_ '.git') })
        if ($existing.Count -gt 1) { throw "Multiple checkouts of $name. Resolve ambiguity before deployment." }
        $path = if ($existing.Count) { $existing[0] } else { $candidates[0] }
        [pscustomobject]@{
            Name=$name; Path=$path; Owner=$owner; Branch=$branch; Gitlab=[string]$project.gitlab
            Url="https://github.com/$owner/$name.git"
        }
    }
}
function Sync-Project($Project) {
    $path = $Project.Path
    Write-Host "=== $($Project.Name) ===" -ForegroundColor Cyan
    if (-not (Test-Path -LiteralPath (Join-Path $path '.git'))) {
        if (Test-Path -LiteralPath $path) { throw "Existing path is not a Git checkout: $path" }
        New-Item -ItemType Directory -Force -Path (Split-Path -Parent $path) | Out-Null
        Invoke-Native git @('clone','--branch',$Project.Branch,$Project.Url,$path) | Out-Host
        return 'CLONED'
    }
    $top = [IO.Path]::GetFullPath([string](Invoke-Git $path @('rev-parse','--show-toplevel')))
    if ($top.TrimEnd('/','\') -ne [IO.Path]::GetFullPath($path).TrimEnd('/','\')) {
        throw "Unexpected Git root for $path"
    }
    # Use a matching GitHub remote (HTTPS or SSH), or the canonical GitHub URL.
    # Do not change origin or tracking configuration.
    $url = $Project.Url
    $pattern = '(?i)github\.com[:/]' + [regex]::Escape($Project.Owner + '/' + $Project.Name) + '(?:\.git)?/?$'
    $matchingRemote = $false
    foreach ($remote in @(Invoke-Git $path @('remote'))) {
        $remoteUrl = [string](Invoke-Git $path @('remote','get-url',$remote))
        if ($remoteUrl -match $pattern) { $url = $remoteUrl; $matchingRemote = $true; break }
    }
    if (-not $matchingRemote) {
        $remoteUrls = @(Invoke-Git $path @('remote','-v'))
        $gitlabPattern = '(?i)[:/]' + [regex]::Escape($Project.Gitlab) + '(?:\.git)?(?:\s|$)'
        if (-not $Project.Gitlab -or -not ($remoteUrls | Where-Object { $_ -match $gitlabPattern })) {
            throw "Cannot verify remote identity for $path"
        }
    }
    $before = Get-GitHead $path
    Invoke-Git $path @('fetch','--no-tags',$url,("refs/heads/" + $Project.Branch)) | Out-Host
    $remoteHead = ([string](Invoke-Git $path @('rev-parse','FETCH_HEAD'))).Trim()
    $branch = ([string](Invoke-Git $path @('rev-parse','--abbrev-ref','HEAD'))).Trim()
    if ($branch -ne $Project.Branch) { throw "Unexpected branch $branch; expected $($Project.Branch)." }
    if (@(Invoke-Git $path @('status','--porcelain')).Count -gt 0) { throw "Local changes present. No merge or deployment." }
    if ($before -eq $remoteHead) { return 'UP_TO_DATE' }
    Invoke-Git $path @('merge-base','--is-ancestor','HEAD','FETCH_HEAD') | Out-Null
    Invoke-Git $path @('merge','--ff-only','FETCH_HEAD') | Out-Host
    if ((Get-GitHead $path) -ne $remoteHead) { throw 'Local and remote HEAD differ after merge.' }
    return 'UPDATED'
}
function Get-ComposeModel {
    Invoke-Compose @('config','--quiet') | Out-Null
    $model = (Invoke-Compose @('config','--format','json') | Out-String) | ConvertFrom-Json
    $active = @(Invoke-Compose @('config','--services'))
    $plans = @{}
    foreach ($name in $active) {
        $service = $model.services.PSObject.Properties[$name].Value
        $source = ''
        if ($service.build) {
            $context = if ($service.build -is [string]) { $service.build } else { $service.build.context }
            if (-not [IO.Path]::IsPathRooted($context)) { $context = Join-Path $PSScriptRoot $context }
            $context = [IO.Path]::GetFullPath($context)
            if (Test-Path -LiteralPath $context) {
                $source = Get-GitHead $context
                if (@(Invoke-Git $context @('status','--porcelain')).Count -gt 0) { throw "Dirty build context: $context" }
            } else { $source = 'MISSING' }
        }
        $dependencies = @()
        if ($service.depends_on) {
            $dependencies = @($service.depends_on.PSObject.Properties.Name)
        }
        # Only hashes are persisted; resolved Compose config may contain credentials.
        $configHash = Get-Hash ($service | ConvertTo-Json -Depth 100 -Compress)
        $buildHash = if ($service.build) { Get-Hash ($service.build | ConvertTo-Json -Depth 100 -Compress) } else { '' }
        $plans[$name] = [pscustomobject]@{
            Name=$name; Build=[bool]$service.build; Source=$source; Config=$configHash; BuildHash=$buildHash; Dependencies=$dependencies
        }
    }
    return $plans
}
function Get-RunningImage([string]$Service) {
    $ids = @(Invoke-Compose @('ps','--status','running','-q',$Service))
    if ($ids.Count -ne 1) { return '' }
    $info = (Invoke-Native docker @('inspect','--format','{{.Image}}|{{if .State.Health}}{{.State.Health.Status}}{{else}}{{.State.Status}}{{end}}',$ids[0]))
    $parts = ([string]$info).Split('|')
    if ($parts.Count -ne 2 -or $parts[1] -notin @('healthy','running')) { return '' }
    return $parts[0]
}
function Save-State {
    if ($PlanOnly) { return }
    $tmp = "$statePath.tmp"
    $json = [pscustomobject]@{schema=1;services=$state} | ConvertTo-Json -Depth 20
    [IO.File]::WriteAllText($tmp,$json,(New-Object Text.UTF8Encoding($false)))
    if (Test-Path -LiteralPath $statePath) {
        # PowerShell can coerce $null to an empty string for a .NET string parameter.
        # NullString passes a true null backup path in both Windows PowerShell and PowerShell 7.
        [IO.File]::Replace($tmp,$statePath,[System.Management.Automation.Language.NullString]::Value)
    }
    else { [IO.File]::Move($tmp,$statePath) }
}
function Set-Deployed($Plan,[string]$Image) {
    $state[$Plan.Name] = @{source=$Plan.Source;config=$Plan.Config;buildHash=$Plan.BuildHash;image=$Image}
    Save-State
}

if (-not (Test-Path -LiteralPath $envFile)) { throw "Missing $envFile" }
Invoke-Native docker @('version','--format','{{.Server.Version}}') | Out-Null
$gitDir = ([string](Invoke-Git $infra @('rev-parse','--absolute-git-dir'))).Trim()
$daemon = ([string](Invoke-Native docker @('info','--format','{{.ID}}'))).Trim()
$stateKey = (Get-Hash "$daemon|$PSScriptRoot").Substring(0,16)
$statePath = Join-Path $gitDir "alice-dev-deployment-$stateKey.json"
$lock = [IO.File]::Open("$statePath.lock",[IO.FileMode]::OpenOrCreate,[IO.FileAccess]::ReadWrite,[IO.FileShare]::None)
$previousParallelLimit = [Environment]::GetEnvironmentVariable('COMPOSE_PARALLEL_LIMIT','Process')
$previousDockerBuildKit = [Environment]::GetEnvironmentVariable('DOCKER_BUILDKIT','Process')
$state = @{}
try {
    $env:COMPOSE_PARALLEL_LIMIT = '1'
    $env:DOCKER_BUILDKIT = '1'
    $hasState = Test-Path -LiteralPath $statePath
    if ($hasState) {
        $saved = Get-Content -LiteralPath $statePath -Raw | ConvertFrom-Json
        if ($saved.schema -ne 1) { throw 'Unsupported deployment state schema.' }
        foreach ($prop in $saved.services.PSObject.Properties) { $state[$prop.Name] = $prop.Value }
        if ($AssumeCurrentDeployed) { Write-Warning 'Existing state found; ignoring AssumeCurrentDeployed.' }
    } elseif ($AssumeCurrentDeployed) {
        if ($PlanOnly) { throw 'Do not combine PlanOnly and AssumeCurrentDeployed on the first run.' }
        # Explicit opt-in: trust a previously successful deployment BEFORE pulling.
        Write-Warning 'Trusting clean current checkouts as the version of healthy running containers.'
        foreach ($plan in (Get-ComposeModel).Values) {
            $image = Get-RunningImage $plan.Name
            if ($image -and $plan.Source -ne 'MISSING') { Set-Deployed $plan $image }
        }
    } else {
        Write-Host 'First run: no deployment history. Buildable services will be built once to establish a verified baseline.' -ForegroundColor Yellow
    }

    $failed = @()
    $summary = @()
    # Update Infra first, then read the current registry (including new projects).
    $infraProject = @(Get-Projects | Where-Object { $_.Name -eq 'alice-infra' })[0]
    if (-not $infraProject) { throw 'Missing alice-infra in project registry.' }
    try { $summary += [pscustomobject]@{Repository=$infraProject.Name;Result=(Sync-Project $infraProject)} }
    catch { $failed += $infraProject.Name; Write-Warning $_.Exception.Message }
    foreach ($project in @(Get-Projects | Where-Object { $_.Name -ne 'alice-infra' })) {
        try { $summary += [pscustomobject]@{Repository=$project.Name;Result=(Sync-Project $project)} }
        catch { $failed += $project.Name; Write-Warning $_.Exception.Message }
    }
    $summary | Format-Table -AutoSize | Out-Host
    if ($failed.Count) { throw "Git sync incomplete; no containers changed: $($failed -join ', ')" }

    $plans = Get-ComposeModel
    $actions = @{}
    foreach ($plan in $plans.Values) {
        if ($plan.Source -eq 'MISSING') { throw "Missing build context: $($plan.Name)" }
        $old = $state[$plan.Name]
        $image = Get-RunningImage $plan.Name
        if ($plan.Build -and ($ForceRebuild -or -not $old -or $old.source -ne $plan.Source -or $old.buildHash -ne $plan.BuildHash -or -not $image -or $old.image -ne $image)) {
            $actions[$plan.Name] = 'BUILD'
        } elseif (-not $old -and -not $plan.Build -and $image) {
            # Never restart an existing healthy database/broker just to seed history.
            Set-Deployed $plan $image
        } elseif (-not $old -or $old.config -ne $plan.Config -or -not $image -or $old.image -ne $image) {
            $actions[$plan.Name] = 'RECREATE'
        }
    }
    Write-Host '=== Deployment plan ===' -ForegroundColor Cyan
    foreach ($name in @($actions.Keys | Sort-Object)) { Write-Host "$($actions[$name]): $name" }
    if (-not $actions.Count) { Write-Host 'No services require deployment.' -ForegroundColor Green }
    if ($PlanOnly) { Write-Host 'PlanOnly: repositories updated; no containers built or recreated.'; return }

    # Dependencies first, but never recreate unaffected dependencies.
    $pending = @($actions.Keys | Sort-Object)
    while ($pending.Count) {
        $ready = @($pending | Where-Object {
            $dependencyNames = @($plans[$_].Dependencies)
            -not ($dependencyNames | Where-Object { $pending -contains $_ })
        })
        if (-not $ready.Count) { throw 'Cannot order affected Compose services (dependency cycle).' }
        foreach ($name in $ready) {
            $plan = $plans[$name]
            if ($actions[$name] -eq 'BUILD') {
                Write-Host "Building $name (cache enabled)..." -ForegroundColor Cyan
                Invoke-Compose @('build',$name) | Out-Host
            }
            if ($name -eq 'news-service') {
                # Preserve the idempotent News bootstrap from rebuild-all.ps1.
                Invoke-Compose @('exec','-T','postgres','bash','/docker-entrypoint-initdb.d/09-init-news-database.sh') | Out-Host
            }
            Write-Host "Recreating only $name..." -ForegroundColor Cyan
            Invoke-Compose @('up','--detach','--no-deps','--no-build','--force-recreate','--wait','--wait-timeout','300',$name) | Out-Host
            $image = Get-RunningImage $name
            if (-not $image) { throw "$name is not healthy/running; deployment state not advanced." }
            Set-Deployed $plan $image
            $pending = @($pending | Where-Object { $_ -ne $name })
        }
    }
    Invoke-Compose @('ps') | Out-Host
    Write-Host "Completed. Changed services: $($actions.Count)." -ForegroundColor Green
    if ($summary | Where-Object { $_.Repository -eq 'alice-infra' -and $_.Result -ne 'UP_TO_DATE' }) {
        Write-Warning 'Infra updated: existing PostgreSQL init scripts do not automatically rerun on existing volumes. Review any database/bootstrap changes separately.'
    }
} finally {
    [Environment]::SetEnvironmentVariable('COMPOSE_PARALLEL_LIMIT',$previousParallelLimit,'Process')
    [Environment]::SetEnvironmentVariable('DOCKER_BUILDKIT',$previousDockerBuildKit,'Process')
    $lock.Dispose()
}
