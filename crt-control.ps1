<#
.SYNOPSIS
  Control panel for the CRT themes: install/remove variants and tune the shader with sliders.

.DESCRIPTION
  Edits %USERPROFILE%\.claude\themes\<id>-crt.hlsl as you drag. Windows Terminal reloads the
  shader on save, so open a "Claude (<Name> CRT)" tab next to this window to watch changes live.
  "Install / Reset" reinstalls the variant, which restores every knob to its default.

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File .\crt-control.ps1
#>
param([switch]$SelfTest)
$ErrorActionPreference = 'Stop'

$themes = Join-Path $env:USERPROFILE '.claude\themes'
$inv    = [Globalization.CultureInfo]::InvariantCulture   # HLSL needs "0.5", never "0,5"
$utf8   = New-Object Text.UTF8Encoding $false

# name, min, max, label. Ranges are what looks sane; the file accepts anything.
$knobs = @(
    @('CURVE',         0,    0.1,  'Screen curve'),
    @('SCAN_PERIOD',   2,    8,    'Scanline spacing (px)'),
    @('SCAN_DEPTH',    0,    1,    'Scanline darkness'),
    @('SCAN_BOOST',    0,    1,    'Scanline brightening'),
    @('SCAN_BLEED',    0,    1,    'Scanline bleed'),
    @('GLOW',          0,    3,    'Glow'),
    @('GLOW_RADIUS',   1,    15,   'Glow radius (px)'),
    @('GLOW_CORE',     0,    1,    'Hot stroke cores'),
    @('CONVERGENCE',   0,    2,    'Color fringing (px)'),
    @('FLICKER',       0,    0.06, 'Flicker'),
    @('ROLL_SPEED',    0,    0.3,  'Rolling beam speed'),
    @('ROLL_STRENGTH', 0,    0.3,  'Rolling beam glow'),
    @('ROLL_TRAIL',    2,    40,   'Beam trail (bigger = shorter)'),
    @('ROLL_BOOST',    0,    0.5,  'Beam text boost'),
    @('ROLL_WOBBLE',   0,    3,    'Beam wobble (px)'),
    @('HSYNC',         0,    10,   'H-sync slip (px)'),
    @('HSYNC_CHANCE',  0,    0.1,  'H-sync slip odds'),
    @('NOISE',         0,    0.1,  'Grain'),
    @('VIGNETTE',      0,    1,    'Vignette'),
    @('REFLECT',       0,    1,    'Bezel reflection')
)

function Get-Knob([string]$src, [string]$name) {
    if ($src -match "(?m)^#define $name\s+([-0-9.]+)") { return [double]::Parse($Matches[1], $inv) }
    return $null
}
function Set-Knob([string]$src, [string]$name, [double]$value) {
    $v = $value.ToString('0.####', $inv)
    if ($v -notmatch '\.') { $v += '.0' }   # keep it a float literal
    return [regex]::Replace($src, "(?m)^(#define $name\s+)[-0-9.]+", "`${1}$v")
}
function Get-Tint([string]$src) {
    if ($src -match '(?m)^#define TINT\s+float3\(([^)]*)\)') {
        return ($Matches[1] -split ',' | ForEach-Object { [double]::Parse($_.Trim(), $inv) })
    }
    return @(1, 1, 1)
}
function Set-Tint([string]$src, [Drawing.Color]$c) {
    $t = ($c.R, $c.G, $c.B | ForEach-Object { ($_ / 255).ToString('0.00', $inv) }) -join ', '
    return [regex]::Replace($src, '(?m)^(#define TINT\s+float3\()[^)]*', "`${1}$t")
}

if ($SelfTest) {
    Add-Type -AssemblyName System.Drawing
    $s = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'amber-crt.hlsl'))
    if ((Get-Knob $s 'GLOW') -ne 1.2) { throw 'read GLOW' }
    $s2 = Set-Knob $s 'GLOW' 2
    if ((Get-Knob $s2 'GLOW') -ne 2 -or $s2 -notmatch '#define GLOW\s+2\.0 ') { throw 'write GLOW' }
    if ((Get-Knob $s2 'GLOW_RADIUS') -ne 7) { throw 'GLOW write leaked into GLOW_RADIUS' }
    $s3 = Set-Tint $s2 ([Drawing.Color]::FromArgb(255, 0, 128))
    if (((Get-Tint $s3) -join ',') -ne '1,0,0.5') { throw 'tint' }
    if ($s3.Length -lt $s.Length - 10) { throw 'file mangled' }
    Write-Host 'Self-test passed.'
    return
}

Add-Type -AssemblyName System.Windows.Forms, System.Drawing
[Windows.Forms.Application]::EnableVisualStyles()

$bg = [Drawing.Color]::FromArgb(12, 14, 20); $fg = [Drawing.Color]::FromArgb(95, 215, 215)
$font = New-Object Drawing.Font('Consolas', 10)

$form = New-Object Windows.Forms.Form -Property @{
    Text = 'CRT Control'; Width = 640; Height = 780; BackColor = $bg; ForeColor = $fg; Font = $font
    StartPosition = 'CenterScreen'
}

$top = New-Object Windows.Forms.FlowLayoutPanel -Property @{ Dock = 'Top'; Height = 76; Padding = 8 }
$combo = New-Object Windows.Forms.ComboBox -Property @{ DropDownStyle = 'DropDownList'; Width = 120 }
Get-ChildItem $PSScriptRoot -Filter '*-crt.json' | ForEach-Object { [void]$combo.Items.Add($_.BaseName -replace '-crt$') }
function New-Button($text) {
    $b = New-Object Windows.Forms.Button -Property @{ Text = $text; AutoSize = $true; FlatStyle = 'Flat'; BackColor = $bg }
    $top.Controls.Add($b); $b
}
$top.Controls.Add($combo)
$btnInstall = New-Button 'Install / Reset'
$btnRemove  = New-Button 'Uninstall'
$btnOpen    = New-Button 'Open tab'
$btnTint    = New-Button 'Tint'
$status = New-Object Windows.Forms.Label -Property @{ AutoSize = $true; Padding = '0,6,0,0' }
$top.Controls.Add($status)

$grid = New-Object Windows.Forms.TableLayoutPanel -Property @{ Dock = 'Fill'; ColumnCount = 3; AutoScroll = $true; Padding = 8 }
[void]$grid.ColumnStyles.Add((New-Object Windows.Forms.ColumnStyle('Absolute', 230)))
[void]$grid.ColumnStyles.Add((New-Object Windows.Forms.ColumnStyle('Percent', 100)))
[void]$grid.ColumnStyles.Add((New-Object Windows.Forms.ColumnStyle('Absolute', 70)))

$script:src = $null; $script:loading = $false
$rows = @{}
foreach ($k in $knobs) {
    $name, $min, $max, $label = $k
    $l = New-Object Windows.Forms.Label -Property @{ Text = $label; AutoSize = $true; Anchor = 'Left'; Padding = '0,6,0,0' }
    $tb = New-Object Windows.Forms.TrackBar -Property @{ Minimum = 0; Maximum = 1000; TickStyle = 'None'; Dock = 'Fill'; Tag = $name; AutoSize = $false; Height = 28 }
    $val = New-Object Windows.Forms.Label -Property @{ AutoSize = $true; Anchor = 'Left'; Padding = '0,6,0,0' }
    $rows[$name] = @{ tb = $tb; val = $val; min = [double]$min; max = [double]$max }
    $tb.Add_ValueChanged({
        param($sender)
        $r = $rows[$sender.Tag]
        $v = $r.min + ($r.max - $r.min) * $sender.Value / 1000
        $r.val.Text = $v.ToString('0.###', $inv)
        if (-not $script:loading -and $script:src) {
            $script:src = Set-Knob $script:src $sender.Tag $v
            $saveTimer.Stop(); $saveTimer.Start()
        }
    })
    [void]$grid.RowStyles.Add((New-Object Windows.Forms.RowStyle('Absolute', 32)))
    $grid.Controls.AddRange(@($l, $tb, $val))
}

$form.Controls.Add($grid); $form.Controls.Add($top)

function Get-ShaderPath { Join-Path $themes "$($combo.SelectedItem)-crt.hlsl" }

# Debounced save: dragging writes at most every 150 ms, so WT is not recompiling on every pixel.
$saveTimer = New-Object Windows.Forms.Timer -Property @{ Interval = 150 }
$saveTimer.Add_Tick({
    $saveTimer.Stop()
    [IO.File]::WriteAllText((Get-ShaderPath), $script:src, $utf8)
    $status.Text = 'saved'
})

function Import-Variant {
    $path = Get-ShaderPath
    $installed = Test-Path $path
    $grid.Enabled = $installed; $btnTint.Enabled = $installed;
    $btnRemove.Enabled = $installed; $btnOpen.Enabled = $installed
    if (-not $installed) { $script:src = $null; $status.Text = 'not installed'; return }
    $script:src = [IO.File]::ReadAllText($path)
    $script:loading = $true
    foreach ($name in $rows.Keys) {
        $r = $rows[$name]; $v = Get-Knob $script:src $name
        if ($null -eq $v) { $r.tb.Enabled = $false; continue }
        $pos = [int][math]::Round(1000 * ($v - $r.min) / ($r.max - $r.min))
        $r.tb.Value = [math]::Max(0, [math]::Min(1000, $pos))
        $r.val.Text = $v.ToString('0.###', $inv)   # real value, even if outside the slider range
    }
    $script:loading = $false
    $t = Get-Tint $script:src
    $btnTint.BackColor = [Drawing.Color]::FromArgb([int](255 * $t[0]), [int](255 * $t[1]), [int](255 * $t[2]))
    $btnTint.ForeColor = $bg
    $status.Text = 'installed'
}

function Invoke-Installer([string[]]$extra) {
    $form.Cursor = 'WaitCursor'
    & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot 'install.ps1') -Theme $combo.SelectedItem @extra | Out-Null
    $form.Cursor = 'Default'
    Import-Variant
}

$combo.Add_SelectedIndexChanged({ Import-Variant })
$btnInstall.Add_Click({ Invoke-Installer @() })
$btnRemove.Add_Click({ Invoke-Installer @('-Uninstall') })
$btnOpen.Add_Click({
    $name = (Get-Content -Raw (Join-Path $PSScriptRoot "$($combo.SelectedItem)-crt.json") | ConvertFrom-Json).name
    Start-Process wt.exe -ArgumentList @('-p', "`"Claude ($name)`"")
})
$btnTint.Add_Click({
    $dlg = New-Object Windows.Forms.ColorDialog -Property @{ Color = $btnTint.BackColor; FullOpen = $true }
    if ($dlg.ShowDialog() -eq 'OK') {
        $btnTint.BackColor = $dlg.Color
        $script:src = Set-Tint $script:src $dlg.Color
        $saveTimer.Stop(); $saveTimer.Start()
    }
})

$combo.SelectedIndex = [math]::Max(0, $combo.Items.IndexOf('amber'))
[void]$form.ShowDialog()
