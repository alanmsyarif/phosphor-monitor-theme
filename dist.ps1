# Builds dist\amber-crt.zip: everything install.ps1 needs, in one amber-crt\ folder.
$ErrorActionPreference = 'Stop'
$out   = Join-Path $PSScriptRoot 'dist'
$stage = Join-Path $out 'amber-crt'
Remove-Item $out -Recurse -Force -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force $stage | Out-Null
Copy-Item (Join-Path $PSScriptRoot '*') $stage -Include *-crt.json, amber-crt.hlsl, install.ps1, uninstall.ps1, crt-control.ps1, README.md, LICENSE
Compress-Archive $stage (Join-Path $out 'amber-crt.zip')
Remove-Item $stage -Recurse -Force
Write-Host "Built $out\amber-crt.zip"
