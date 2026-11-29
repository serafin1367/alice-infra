[CmdletBinding()]
param(
    [string]$Root = (Join-Path $PSScriptRoot "../../.."),
    [int]$MaxDepth = 5
)

$ErrorActionPreference = "Continue" # Git stderr is handled by exit code, including in Windows PowerShell 5.1.
$Root = (Resolve-Path -LiteralPath $Root).Path

# A new microservice is not discovered until it has been cloned.
# Bootstrap only the known IoT Workshop repository; never overwrite an existing directory.
$workshopPath = Join-Path $Root "microservices/iot-workshop"
if (-not (Test-Path -LiteralPath $workshopPath)) {
    $parent = Split-Path -Parent $workshopPath
    if (-not (Test-Path -LiteralPath $parent)) {
        New-Item -ItemType Directory -Path $parent -Force | Out-Null
    }
    Write-Host "Pobieranie brakujacego repozytorium iot-workshop..." -ForegroundColor Cyan
    & git clone https://github.com/serafin1367/iot-workshop.git $workshopPath
    if ($LASTEXITCODE -ne 0) {
        Write-Warning "Nie udalo sie sklonowac iot-workshop. Sprawdz dostep do prywatnego repozytorium."
        exit 1
    }
}

# Bootstrap the News checkout too; the generic repository scan cannot discover
# a repository before its directory exists.
$newsPath = Join-Path $Root "microservices/news"
if (-not (Test-Path -LiteralPath $newsPath)) {
    $parent = Split-Path -Parent $newsPath
    if (-not (Test-Path -LiteralPath $parent)) {
        New-Item -ItemType Directory -Path $parent -Force | Out-Null
    }
    Write-Host "Pobieranie brakujacego repozytorium alice-news-service..." -ForegroundColor Cyan
    & git clone https://github.com/serafin1367/alice-news-service.git $newsPath
    if ($LASTEXITCODE -ne 0) {
        Write-Warning "Nie udalo sie sklonowac alice-news-service. Sprawdz dostep do repozytorium."
        exit 1
    }
}

# Bootstrap standalone Diagnostics before scanning repositories.
$diagnosticsPath = Join-Path $Root "microservices/diagnostics"
if (-not (Test-Path -LiteralPath $diagnosticsPath)) {
    $parent = Split-Path -Parent $diagnosticsPath
    if (-not (Test-Path -LiteralPath $parent)) {
        New-Item -ItemType Directory -Path $parent -Force | Out-Null
    }
    & git clone --branch main https://github.com/serafin1367/alice-diagnostics-service.git $diagnosticsPath
    if ($LASTEXITCODE -ne 0) {
        Write-Warning "Nie udalo sie sklonowac alice-diagnostics-service."
        exit 1
    }
}
if (-not (Test-Path -LiteralPath (Join-Path $diagnosticsPath ".git"))) {
    Write-Warning "Katalog diagnostics nie jest repozytorium Git."
    exit 1
}

$excluded = @(".git", "node_modules", "target", "build", "dist", ".venv", "venv", ".next", ".idea")
$pending = New-Object System.Collections.Stack
$pending.Push(@($Root, 0))
$repositories = New-Object System.Collections.Generic.List[string]

while ($pending.Count -gt 0) {
    $entry = $pending.Pop()
    $dir = [string]$entry[0]
    $depth = [int]$entry[1]
    if (Test-Path -LiteralPath (Join-Path $dir ".git")) {
        $top = & git -C $dir rev-parse --show-toplevel 2>$null
        if ($LASTEXITCODE -eq 0 -and $top) {
            $resolvedTop = [System.IO.Path]::GetFullPath(([string](@($top)[-1])).Trim()).TrimEnd([char[]]@('/', '\'))
            $resolvedDir = [System.IO.Path]::GetFullPath($dir).TrimEnd([char[]]@('/', '\'))
            if ([string]::Equals($resolvedTop, $resolvedDir, [System.StringComparison]::OrdinalIgnoreCase)) {
                $repositories.Add($dir)
                continue
            }
        }
        Write-Warning "Nieprawidlowy katalog .git: $dir. Sprawdzam podkatalogi."
    }
    if ($depth -ge $MaxDepth) { continue }
    foreach ($child in (Get-ChildItem -LiteralPath $dir -Directory -Force -ErrorAction SilentlyContinue)) {
        if ($excluded -contains $child.Name) { continue }
        $pending.Push(@($child.FullName, ($depth + 1)))
    }
}

$updated = 0
$unchanged = 0
$skipped = 0
$failed = 0

foreach ($repoPath in ($repositories | Sort-Object)) {
    Write-Host "`n=== $repoPath ===" -ForegroundColor Cyan
    $status = & git -C $repoPath status --porcelain 2>&1
    if ($LASTEXITCODE -ne 0) {
        Write-Warning "Nie udalo sie odczytac stanu Git. Pomijam."
        $failed++
        continue
    }
    if ($status) {
        Write-Warning "Lokalne zmiany (w tym pliki nieśledzone). Pomijam, aby ich nie naruszyc."
        $skipped++
        continue
    }

    $branch = (& git -C $repoPath symbolic-ref --quiet --short HEAD 2>$null)
    if ($LASTEXITCODE -ne 0) {
        Write-Warning "Detached HEAD. Pomijam."
        $skipped++
        continue
    }

    $upstream = (& git -C $repoPath rev-parse --abbrev-ref --symbolic-full-name '@{upstream}' 2>$null)
    if ($LASTEXITCODE -ne 0 -or -not $upstream) {
        Write-Warning "Brak skonfigurowanego upstream dla $branch. Pomijam."
        $skipped++
        continue
    }

    $before = (& git -C $repoPath rev-parse HEAD).Trim()
    Write-Host "Galaz: $branch, upstream: $upstream"
    # Use the configured upstream rather than assuming every checkout has a 'github' remote.
    & git -C $repoPath pull --ff-only
    if ($LASTEXITCODE -ne 0) {
        Write-Warning "Pull nie powiodl sie. Sprawdz komunikat Git powyzej."
        $failed++
        continue
    }
    $after = (& git -C $repoPath rev-parse HEAD).Trim()
    if ($before -eq $after) { $unchanged++ } else { $updated++ }
}

Write-Host "`n=== Podsumowanie ===" -ForegroundColor Green
Write-Host "Znalezione: $($repositories.Count) | Zaktualizowane: $updated | Bez zmian: $unchanged | Pominiete: $skipped | Bledy: $failed"
if ($failed -gt 0) { exit 1 }
