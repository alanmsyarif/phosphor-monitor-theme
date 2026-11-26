<#
.SYNOPSIS
  Installs the Amber CRT theme for Claude Code and its CRT shader for Windows Terminal.

.DESCRIPTION
  - Copies amber-crt.json (Claude Code theme) and amber-crt.hlsl (shader) to ~/.claude/themes.
  - Adds a Windows Terminal fragment with a "Claude (Amber CRT)" profile and an "Amber CRT"
    color scheme. Your own settings.json is never edited.

.PARAMETER Uninstall
  Removes the files and the fragment again.

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File .\install.ps1
#>
param([switch]$Uninstall)
$ErrorActionPreference = 'Stop'

$themes   = Join-Path $env:USERPROFILE '.claude\themes'
$fragDir  = Join-Path $env:LOCALAPPDATA 'Microsoft\Windows Terminal\Fragments\AmberCRT'
$fragFile = Join-Path $fragDir 'amber-crt.json'
$shader   = Join-Path $themes 'amber-crt.hlsl'

if ($Uninstall) {
    Remove-Item (Join-Path $themes 'amber-crt.json'), $shader -ErrorAction SilentlyContinue
    Remove-Item $fragDir -Recurse -ErrorAction SilentlyContinue
    Write-Host 'Amber CRT removed. Restart Windows Terminal.'
    return
}

New-Item -ItemType Directory -Force $themes, $fragDir | Out-Null
Copy-Item (Join-Path $PSScriptRoot 'amber-crt.json'), (Join-Path $PSScriptRoot 'amber-crt.hlsl') $themes -Force

$fragment = [ordered]@{
    profiles = @(
        [ordered]@{
            guid                            = '{a4b3e0c2-7c1d-4f5e-9a8b-0c2d1e3f4a5c}'
            name                            = 'Claude (Amber CRT)'
            commandline                     = 'powershell.exe -NoExit -Command claude'
            startingDirectory               = '%USERPROFILE%'
            colorScheme                     = 'Amber CRT'
            cursorShape                     = 'filledBox'
            padding                         = '24'
            'experimental.pixelShaderPath'  = $shader
        }
    )
    schemes = @(
        [ordered]@{
            name = 'Amber CRT'; background = '#120C02'; foreground = '#FFCC66'
            cursorColor = '#FFB000'; selectionBackground = '#5C4210'
            black = '#120C02'; red = '#FF5F3A'; green = '#B5C95A'; yellow = '#FFD000'
            blue = '#C9A14A'; purple = '#D99A5B'; cyan = '#E8C170'; white = '#FFCC66'
            brightBlack = '#5C4618'; brightRed = '#FF8C66'; brightGreen = '#D2E07A'; brightYellow = '#FFE14D'
            brightBlue = '#E0BA66'; brightPurple = '#F0B57A'; brightCyan = '#FFD27F'; brightWhite = '#FFE6B3'
        }
    )
}
# UTF-8 without BOM: Windows PowerShell 5.1's Set-Content would add one.
[IO.File]::WriteAllText($fragFile, ($fragment | ConvertTo-Json -Depth 5), (New-Object Text.UTF8Encoding $false))

Write-Host "Installed:"
Write-Host "  Claude Code theme  -> $themes\amber-crt.json  (pick it with /theme)"
Write-Host "  CRT shader         -> $shader"
Write-Host "  Terminal profile   -> 'Claude (Amber CRT)' in the new-tab dropdown"
Write-Host 'Restart Windows Terminal if the profile does not show up.'
