<#
.SYNOPSIS
  Compila CADCraft (ramo forgiarini) e crea lo zip portatile per Windows x64.

.DESCRIPTION
  Produce dist\release\cadcraft-<versione>-attributi-windows-x64-portable.zip con cadcraft.exe e
  cadcraft-cli.exe. Il runtime C e' incluso (+crt-static): sui PC di destinazione non serve nulla.
  Non serve WiX: lo zip non e' un MSI. Prerequisiti: docs\forgiarini\BUILD.md.

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File docs\forgiarini\build-portable.ps1
#>
param([switch] $SkipBuild)
$ErrorActionPreference = 'Stop'
$Root = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
Set-Location $Root
$env:Path = "$env:USERPROFILE\.cargo\bin;$env:Path"
$Target = 'x86_64-pc-windows-msvc'

# La versione sta in [workspace.package] di Cargo.toml.
$Version = (Select-String -Path 'Cargo.toml' -Pattern '^\s*version\s*=\s*"([^"]+)"' | Select-Object -First 1).Matches[0].Groups[1].Value
if (-not $Version) { throw 'versione non trovata in Cargo.toml' }

if (-not $SkipBuild) {
  $env:CARGO_TARGET_X86_64_PC_WINDOWS_MSVC_RUSTFLAGS = '-C target-feature=+crt-static'
  $env:CADCRAFT_BUILD_SHA = (git rev-parse HEAD)
  $env:CADCRAFT_BUILD_DATE = (Get-Date).ToUniversalTime().ToString('yyyy-MM-dd')
  cargo build --release --locked -p cadcraft -p cadcraft-cli --target $Target
  if ($LASTEXITCODE -ne 0) { throw "cargo build fallito ($LASTEXITCODE)" }
}

$Bin = "target\$Target\release"
$Name = "cadcraft-$Version-attributi-windows-x64-portable"
$Stage = "target\windows-package\$Name"
Remove-Item -Recurse -Force $Stage -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force $Stage | Out-Null
Copy-Item "$Bin\cadcraft.exe", "$Bin\cadcraft-cli.exe" $Stage
foreach ($f in 'README.md', 'LICENSE-MIT', 'LICENSE-APACHE', 'NOTICE') { if (Test-Path $f) { Copy-Item $f $Stage } }

New-Item -ItemType Directory -Force 'dist\release' | Out-Null
$Zip = "dist\release\$Name.zip"
Remove-Item -Force $Zip -ErrorAction SilentlyContinue
Compress-Archive -Path $Stage -DestinationPath $Zip

& "$Stage\cadcraft-cli.exe" --version
if ($LASTEXITCODE -ne 0) { throw 'cadcraft-cli --version fallito' }
Get-Item $Zip | Format-Table Name, @{ n = 'MB'; e = { [math]::Round($_.Length / 1MB, 1) } }
(Get-FileHash $Zip -Algorithm SHA256).Hash + "  $Name.zip" | Tee-Object "$Zip.sha256"
