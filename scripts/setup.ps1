$ErrorActionPreference = 'Stop'

$cargo = Get-Command cargo -ErrorAction SilentlyContinue
if (-not $cargo) {
    throw 'No cargo found. Install Rust 1.95+ from https://rustup.rs and reopen the terminal.'
}

$versionText = (& rustc --version) -replace '^rustc\s+', ''
$numbers = $versionText.Split('.')
$major = [int]$numbers[0]
$minor = 0
if ($numbers.Count -gt 1) {
    $minor = [int]($numbers[1] -replace '\D.*$', '')
}
if ($major -lt 1 -or ($major -eq 1 -and $minor -lt 95)) {
    throw "Rust 1.95+ is required, found $versionText. Run: rustup update"
}

if (-not (Get-Command cargo-horizon-mod -ErrorAction SilentlyContinue)) {
    Write-Host 'Installing cargo-horizon-mod ...'
    & cargo install --locked --git https://github.com/horizon-rust/horizon cargo-horizon-mod
    if ($LASTEXITCODE -ne 0) {
        throw 'Failed to install cargo-horizon-mod.'
    }
} else {
    Write-Host 'cargo-horizon-mod is already installed.'
}

Write-Host 'Setup complete.'
