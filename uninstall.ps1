# Removes CRT variants. Same as: install.ps1 -Uninstall [-Theme green,white]
& (Join-Path $PSScriptRoot 'install.ps1') -Uninstall @args
