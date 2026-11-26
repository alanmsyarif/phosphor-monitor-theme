# Amber CRT

An amber-phosphor theme for [Claude Code](https://claude.com/claude-code), plus a Windows Terminal pixel shader that makes the terminal look and move like an old CRT monitor.

- **Claude Code theme** (`amber-crt.json`): amber text, accents and diffs on a near-black background.
- **CRT shader** (`amber-crt.hlsl`): scanlines, phosphor glow, a slow rolling refresh band, subtle flicker, film grain and a vignette. Animated, runs on the GPU.

The theme works in any terminal. The shader needs **Windows Terminal** (1.13 or newer, with hardware rendering on).

## Install

```powershell
git clone <this repo's URL> amber-crt
cd amber-crt
powershell -ExecutionPolicy Bypass -File .\install.ps1
```

Then:

1. Open a new tab and pick **Claude (Amber CRT)** from the dropdown. It starts `claude` with the shader and color scheme on. Restart Windows Terminal if the profile doesn't show up.
2. In Claude Code, run `/theme` and choose **Amber CRT**.

The installer copies two files to `%USERPROFILE%\.claude\themes` and adds a Windows Terminal [fragment](https://learn.microsoft.com/windows/terminal/json-fragment-extensions). It never edits your `settings.json`.

### CRT effect on every tab

To get the shader on all tabs instead of just the new profile, open Windows Terminal settings (`Ctrl+Shift+,`) and add this to `profiles.defaults`:

```json
"experimental.pixelShaderPath": "%USERPROFILE%\\.claude\\themes\\amber-crt.hlsl"
```

If environment variables aren't expanded on your version, write the full path instead.

## Tuning

Edit the numbers at the top of `%USERPROFILE%\.claude\themes\amber-crt.hlsl`. Windows Terminal reloads the shader when you save.

| Knob | Default | What it does |
| --- | --- | --- |
| `CURVE` | `0.0` | Barrel bulge of the glass. Try `0.035`. Mouse selection drifts near the edges when this is high. |
| `SCAN_PERIOD` | `3.0` | Scanline spacing in pixels at 100% scale |
| `SCAN_DEPTH` | `0.30` | How dark the gaps between scanlines get |
| `GLOW` / `GLOW_RADIUS` | `0.45` / `1.6` | Phosphor bloom amount and spread |
| `FLICKER` | `0.018` | Brightness wobble. Kept tiny so the screen never visibly flashes. |
| `ROLL_SPEED` / `ROLL_STRENGTH` | `0.06` / `0.05` | Rolling refresh band speed (screens per second) and brightness |
| `NOISE` | `0.02` | Grain |
| `VIGNETTE` | `0.25` | Darker corners |

If the shader fails to compile, Windows Terminal shows an error banner instead of the effect.

## Uninstall

```powershell
powershell -ExecutionPolicy Bypass -File .\install.ps1 -Uninstall
```

If you added the line to `profiles.defaults`, remove it by hand too.

## License

MIT
