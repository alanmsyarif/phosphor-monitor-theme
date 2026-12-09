<#
.SYNOPSIS
  Installs the CRT themes for Claude Code and their CRT shaders for Windows Terminal.

.DESCRIPTION
  For each chosen variant (amber, green, white, plasma, bbs):
  - Copies <id>-crt.json (Claude Code theme) to ~/.claude/themes and writes <id>-crt.hlsl
    (the shader, tinted for that variant) next to it.
  - Adds a Windows Terminal fragment with a "Claude (<Name> CRT)" profile and a "<Name> CRT"
    color scheme. Your own settings.json is never edited.

.PARAMETER Theme
  Variants to install or remove. Default: all of them.

.PARAMETER Uninstall
  Removes the files and fragments again. Without -Theme, removes every variant.

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File .\install.ps1
.EXAMPLE
  powershell -ExecutionPolicy Bypass -File .\install.ps1 -Theme green,white
.EXAMPLE
  powershell -ExecutionPolicy Bypass -File .\install.ps1 -Uninstall
#>
param(
    [ValidateSet('amber', 'green', 'white', 'plasma', 'bbs')]
    [string[]]$Theme = @('amber', 'green', 'white', 'plasma', 'bbs'),
    [switch]$Uninstall
)
$ErrorActionPreference = 'Stop'

$themes  = Join-Path $env:USERPROFILE '.claude\themes'
$fragDir = Join-Path $env:LOCALAPPDATA 'Microsoft\Windows Terminal\Fragments\AmberCRT'

# One row per variant. Keep amber's guid: existing installs upgrade in place.
$variants = @{
    amber = @{
        name = 'Amber'; guid = '{a4b3e0c2-7c1d-4f5e-9a8b-0c2d1e3f4a5c}'; tint = '1.00, 0.72, 0.30'
        scheme = [ordered]@{
            background = '#120C02'; foreground = '#FFCC66'; cursorColor = '#FFB000'; selectionBackground = '#5C4210'
            black = '#120C02'; red = '#FF5F3A'; green = '#B5C95A'; yellow = '#FFD000'
            blue = '#C9A14A'; purple = '#D99A5B'; cyan = '#E8C170'; white = '#FFCC66'
            brightBlack = '#5C4618'; brightRed = '#FF8C66'; brightGreen = '#D2E07A'; brightYellow = '#FFE14D'
            brightBlue = '#E0BA66'; brightPurple = '#F0B57A'; brightCyan = '#FFD27F'; brightWhite = '#FFE6B3'
        }
    }
    green = @{
        name = 'Green'; guid = '{5e1c7a2b-3d4f-4b8e-9c6a-1f2e3d4c5b6a}'; tint = '0.35, 1.00, 0.45'
        scheme = [ordered]@{
            background = '#020F05'; foreground = '#66FF88'; cursorColor = '#33FF66'; selectionBackground = '#10522A'
            black = '#020F05'; red = '#FF5F3A'; green = '#33FF66'; yellow = '#E6FF4D'
            blue = '#4AC98A'; purple = '#5FD7AF'; cyan = '#99FFB0'; white = '#66FF88'
            brightBlack = '#1C4A26'; brightRed = '#FF8C66'; brightGreen = '#8CFF9E'; brightYellow = '#F4FF99'
            brightBlue = '#7FE0AE'; brightPurple = '#8FEFCB'; brightCyan = '#C2FFD0'; brightWhite = '#D6FFDF'
        }
    }
    white = @{
        name = 'White'; guid = '{8b2d4f6a-1c3e-4a5b-8d7c-2e4f6a8b0c1d}'; tint = '0.85, 0.92, 1.00'
        scheme = [ordered]@{
            background = '#0C0E12'; foreground = '#C8D0DC'; cursorColor = '#F0F4FF'; selectionBackground = '#3A4252'
            black = '#0C0E12'; red = '#FF6B6B'; green = '#9EE6A0'; yellow = '#FFE08A'
            blue = '#9FB4D8'; purple = '#C3A6FF'; cyan = '#7FC8C8'; white = '#C8D0DC'
            brightBlack = '#3A3F48'; brightRed = '#FF9A9A'; brightGreen = '#C2F2C4'; brightYellow = '#FFF2C4'
            brightBlue = '#C8D8F2'; brightPurple = '#DCCBFF'; brightCyan = '#AEE6E6'; brightWhite = '#F0F4FF'
        }
    }
    plasma = @{
        name = 'Plasma'; guid = '{c7e9a1b3-5d2f-4e6a-b8c0-3d5e7f9a1b2c}'; tint = '1.00, 0.38, 0.15'
        scheme = [ordered]@{
            background = '#120502'; foreground = '#FF8A5C'; cursorColor = '#FF5A1F'; selectionBackground = '#5C1E0A'
            black = '#120502'; red = '#FF2A4A'; green = '#B5C95A'; yellow = '#FFD000'
            blue = '#C96A4A'; purple = '#D97A9B'; cyan = '#E89A78'; white = '#FF8A5C'
            brightBlack = '#5C2212'; brightRed = '#FF6680'; brightGreen = '#D2E07A'; brightYellow = '#FFE14D'
            brightBlue = '#E0906A'; brightPurple = '#F0A0BC'; brightCyan = '#FFB89A'; brightWhite = '#FFD6C2'
        }
    }
    bbs = @{
        name = 'BBS'; guid = '{3f8a6c2e-9b1d-4c7a-a5e3-6d2b8f0c4e1a}'; tint = '0.35, 0.85, 0.90'
        scheme = [ordered]@{
            background = '#03060C'; foreground = '#5FD7D7'; cursorColor = '#E8FFFF'; selectionBackground = '#1C2FB0'
            black = '#03060C'; red = '#FF4F6F'; green = '#5FE35F'; yellow = '#FFD75F'
            blue = '#2A3FE0'; purple = '#E84FD8'; cyan = '#3FC8C8'; white = '#B8E8E8'
            brightBlack = '#2F5A60'; brightRed = '#FF8099'; brightGreen = '#8FF58F'; brightYellow = '#FFE899'
            brightBlue = '#5F75FF'; brightPurple = '#FF7FEA'; brightCyan = '#7FF0F0'; brightWhite = '#E8FFFF'
        }
    }
}

if ($Uninstall) {
    foreach ($id in $Theme) {
        Remove-Item (Join-Path $themes "$id-crt.json"), (Join-Path $themes "$id-crt.hlsl"), (Join-Path $fragDir "$id-crt.json") -ErrorAction SilentlyContinue
        Write-Host "Removed $($variants[$id].name) CRT."
    }
    if (-not (Get-ChildItem $fragDir -ErrorAction SilentlyContinue)) { Remove-Item $fragDir -ErrorAction SilentlyContinue }
    Write-Host 'Restart Windows Terminal. If a removed theme was active in Claude Code, pick another with /theme.'
    return
}

New-Item -ItemType Directory -Force $themes, $fragDir | Out-Null
$utf8 = New-Object Text.UTF8Encoding $false   # no BOM: Windows PowerShell 5.1's Set-Content would add one
$shaderSrc = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'amber-crt.hlsl'))
$tintLine = '(?m)^(#define TINT\s+float3\()[^)]*'
if ($shaderSrc -notmatch $tintLine) { throw 'amber-crt.hlsl has no "#define TINT" line to recolor.' }

Write-Host 'Installed:'
foreach ($id in $Theme) {
    $v = $variants[$id]
    $name = "$($v.name) CRT"
    $shader = Join-Path $themes "$id-crt.hlsl"

    Copy-Item (Join-Path $PSScriptRoot "$id-crt.json") $themes -Force
    $tinted = $shaderSrc -replace $tintLine, ('${1}' + $v.tint)
    [IO.File]::WriteAllText($shader, $tinted, $utf8)

    $scheme = [ordered]@{ name = $name }
    $v.scheme.GetEnumerator() | ForEach-Object { $scheme[$_.Key] = $_.Value }
    $fragment = [ordered]@{
        profiles = @(
            [ordered]@{
                guid                           = $v.guid
                name                           = "Claude ($name)"
                commandline                    = 'powershell.exe -NoExit -Command claude'
                startingDirectory              = '%USERPROFILE%'
                colorScheme                    = $name
                cursorShape                    = 'filledBox'
                padding                        = '24'
                'experimental.pixelShaderPath' = $shader
            }
        )
        schemes = @($scheme)
    }
    [IO.File]::WriteAllText((Join-Path $fragDir "$id-crt.json"), ($fragment | ConvertTo-Json -Depth 5), $utf8)
    Write-Host "  $name  -> theme $themes\$id-crt.json (/theme), shader $shader, profile 'Claude ($name)'"
}
Write-Host 'Restart Windows Terminal if the profiles do not show up.'
