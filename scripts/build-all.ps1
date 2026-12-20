param(
    [ValidateSet('wasm', 'native')]
    [string]$Target = 'wasm',

    [string]$Dist = 'dist'
)

$ErrorActionPreference = 'Stop'

if (-not (Get-Command cargo -ErrorAction SilentlyContinue)) {
    throw 'No cargo found. Run scripts/setup.ps1 first.'
}

$root = Split-Path -Parent $PSScriptRoot
$modsDir = Join-Path $root 'mods'
if ([System.IO.Path]::IsPathRooted($Dist)) {
    $distDir = $Dist
} else {
    $distDir = Join-Path $root $Dist
}
New-Item -ItemType Directory -Force -Path $distDir | Out-Null

$projects = Get-ChildItem -Path $modsDir -Directory | Where-Object {
    Test-Path (Join-Path $_.FullName 'horizon-mod.toml')
}
if (-not $projects) {
    Write-Warning 'No mod projects found under mods/. Run scripts/new-port.ps1 first.'
    exit 0
}

foreach ($project in $projects) {
    $manifestPath = Join-Path $project.FullName 'horizon-mod.toml'
    $manifest = Get-Content -Path $manifestPath -Raw
    $match = [regex]::Match($manifest, '(?m)^\s*id\s*=\s*"([a-z0-9_]+)"')
    $id = if ($match.Success) { $match.Groups[1].Value } else { $project.Name }
    $hasCode = Test-Path (Join-Path $project.FullName 'src/lib.rs')

    Write-Host "Building $id from $($project.Name) [$Target]"

    Push-Location $project.FullName
    try {
        if ($hasCode -and $Target -eq 'wasm') {
            & cargo horizon-mod build --wasm
        } else {
            & cargo horizon-mod build
        }
        if ($LASTEXITCODE -ne 0) {
            throw "Build failed for $id"
        }
    } finally {
        Pop-Location
    }

    $hmod = Join-Path $project.FullName ('target/horizon-mod/' + $id + '.hmod')
    if (-not (Test-Path $hmod)) {
        throw "Expected output $hmod was not produced"
    }
    Copy-Item -Path $hmod -Destination (Join-Path $distDir ($id + '.hmod')) -Force
}

Write-Host "Done. Finished mods are in $distDir"
