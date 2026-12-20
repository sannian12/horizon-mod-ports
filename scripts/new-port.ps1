param(
    [Parameter(Mandatory = $true)]
    [ValidatePattern('^[a-z0-9_]{1,64}$')]
    [string]$Id,

    [string]$Name = $Id,

    [ValidateSet('wasm', 'native', 'content')]
    [string]$Template = 'wasm',

    [string]$Horizon
)

$ErrorActionPreference = 'Stop'

if (-not (Get-Command cargo -ErrorAction SilentlyContinue)) {
    throw 'No cargo found. Run scripts/setup.ps1 first.'
}

$root = Split-Path -Parent $PSScriptRoot
$modsDir = Join-Path $root 'mods'
$dest = Join-Path $modsDir $Id
if (Test-Path $dest) {
    throw "mods/$Id already exists. Choose another id."
}

New-Item -ItemType Directory -Force -Path $modsDir | Out-Null
$tmp = Join-Path ([System.IO.Path]::GetTempPath()) ('horizon-port-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Force -Path $tmp | Out-Null

Push-Location $tmp
try {
    $cargoArgs = @('horizon-mod', 'new', $Id, '--template', $Template, '--name', $Name)
    if ($Horizon) {
        $cargoArgs += @('--horizon', $Horizon)
    }
    & cargo @cargoArgs
    if ($LASTEXITCODE -ne 0) {
        throw 'cargo horizon-mod new failed.'
    }
    $generated = Join-Path $tmp $Id
    if (-not (Test-Path $generated)) {
        throw "Expected generated directory $generated but it was not created."
    }
    Move-Item -Path $generated -Destination $dest
} finally {
    Pop-Location
    Remove-Item -Recurse -Force $tmp -ErrorAction SilentlyContinue
}

$notes = @"
# $Name

- Mod id: ``$Id``
- Template: ``$Template``
- Pinned Horizon SDK: $(if ($Horizon) { ``$Horizon`` } else { 'current Nightly' })

## Source mod

- Name:
- Modrinth / CurseForge URL:
- Version ported from:
- License and author:

## Port status

- [ ] Data and assets inspected
- [ ] Content carried over
- [ ] Code behaviour ported to mod_api
- [ ] Built successfully with scripts/build-all.ps1
- [ ] Tested in game

## Notes

"@

Set-Content -Path (Join-Path $dest 'PORT-NOTES.md') -Value $notes -Encoding utf8
Write-Host "Created $dest"
if ($Template -eq 'wasm') {
    Write-Host 'Build it with: .\scripts\build-all.ps1'
} elseif ($Template -eq 'native') {
    Write-Host 'Native source is packaged by cargo horizon-mod build; players compile it in the launcher.'
}
