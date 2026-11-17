<#
.SYNOPSIS
  Compila CADCraft (ramo forgiarini) e crea l'installer MSI con la nostra revisione.

.DESCRIPTION
  L'MSI ha la versione <maggiore>.<minore>.<1000 + revisione>, per esempio 0.12.1001. E' piu' alta di
  qualsiasi 0.12.x ufficiale (le loro hanno numeri piccoli), quindi Windows lo installa sopra la versione
  ufficiale senza disinstallare niente. Usa lo stesso codice di aggiornamento dell'MSI ufficiale.
  La 0.13.0 ufficiale, quando uscira', sostituira' la nostra: in quel caso ricompilare con la nuova base.

  Produce in dist\msi: cadcraft-<versione>-windows-x64.msi e cadcraft-<versione>-windows-x64-portable.zip.
  Non firmati. Prerequisiti (Rust, Build Tools C++, .NET 8 SDK e WiX 5.0.2): docs\forgiarini\BUILD.md.

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File docs\forgiarini\build-msi.ps1 -Revisione 1
  powershell -ExecutionPolicy Bypass -File docs\forgiarini\build-msi.ps1 -Revisione 2 -DotnetRoot D:\tools\dotnet -WixDir D:\tools\wix
#>
param(
  [Parameter(Mandatory = $true)] [ValidateRange(1, 64000)] [int] $Revisione,
  [string] $DotnetRoot = (Join-Path $env:USERPROFILE 'tools\dotnet'),
  [string] $WixDir = (Join-Path $env:USERPROFILE 'tools\wix')
)
$ErrorActionPreference = 'Stop'
$Root = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
Set-Location $Root

if (-not (Test-Path (Join-Path $WixDir 'wix.exe'))) { throw "wix.exe non trovato in $WixDir (vedi BUILD.md)" }
$env:DOTNET_ROOT = $DotnetRoot
$env:Path = "$DotnetRoot;$WixDir;$env:USERPROFILE\.cargo\bin;$env:Path"
$env:DOTNET_CLI_TELEMETRY_OPTOUT = '1'
$env:DOTNET_NOLOGO = '1'

# <maggiore>.<minore> dalla versione di Cargo.toml; la terza cifra e' 1000 + la nostra revisione.
$cargo = (Select-String -Path 'Cargo.toml' -Pattern '^\s*version\s*=\s*"(\d+)\.(\d+)\.' | Select-Object -First 1).Matches[0]
if (-not $cargo) { throw 'versione non trovata in Cargo.toml' }
$env:CADCRAFT_VERSION = '{0}.{1}.{2}' -f $cargo.Groups[1].Value, $cargo.Groups[2].Value, (1000 + $Revisione)
$env:DIST = Join-Path $Root 'dist\msi'
Write-Output "MSI versione $env:CADCRAFT_VERSION"

& (Join-Path $Root 'packaging\windows\package.ps1') -Arch x64
if ($LASTEXITCODE -ne 0) { throw "package.ps1 fallito ($LASTEXITCODE)" }

Get-ChildItem $env:DIST -File | Where-Object { $_.Extension -in '.msi', '.zip' } | ForEach-Object {
  $hash = (Get-FileHash $_.FullName -Algorithm SHA256).Hash
  "$hash  $($_.Name)" | Set-Content -Encoding ascii "$($_.FullName).sha256"
  "{0}  {1}" -f $hash, $_.Name
}
