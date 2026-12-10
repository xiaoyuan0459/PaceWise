[CmdletBinding()]
param([switch]$SkipRust)

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)

function Invoke-Check([string]$Name, [scriptblock]$Run) {
    Write-Host "==> $Name"
    & $Run
    if ($LASTEXITCODE -ne 0) { throw "$Name failed with exit code $LASTEXITCODE." }
}

Push-Location $repoRoot
try {
    Invoke-Check 'Staged privacy check' { node scripts/privacy/check.mjs --staged }
    Invoke-Check 'Relay and privacy tests' { npm run test:functions }
    Invoke-Check 'Documentation links' { npm run docs:check }
    Invoke-Check 'Version consistency' { npm run version:check }
    Invoke-Check 'Storage write paths' { npm run storage:check }

    Push-Location app
    try {
        Invoke-Check 'Dart dependencies' { flutter pub get --enforce-lockfile }
        Invoke-Check 'Generate Flutter localizations' { flutter gen-l10n }
        Invoke-Check 'Dart formatting' { dart format --output=none --set-exit-if-changed lib test }
        Invoke-Check 'Flutter analysis' { flutter analyze --no-pub }
        Invoke-Check 'Flutter tests' { flutter test --no-pub }
    } finally {
        Pop-Location
    }

    if (!$SkipRust) {
        Invoke-Check 'Rust formatting' { cargo fmt --manifest-path src-tauri/Cargo.toml --all -- --check }
        Invoke-Check 'Rust lint' { cargo clippy --manifest-path src-tauri/Cargo.toml --workspace --all-targets --locked -- -D warnings }
        Invoke-Check 'Rust workspace tests' { cargo test --manifest-path src-tauri/Cargo.toml --workspace --locked }
    }
} finally {
    Pop-Location
}
