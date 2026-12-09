# Phosphor Monitor Themes

Phosphor-monitor themes for [Claude Code](https://claude.com/claude-code), plus a Windows Terminal pixel shader that makes the terminal look and move like an old CRT monitor.

- **Claude Code themes** (`<id>-crt.json`): text, accents and diffs in phosphor colors on a near-black background. Most variants are single-color; BBS mixes cyan, magenta and blue like an ANSI bulletin board.
- **CRT shader** (`amber-crt.hlsl`): scanlines, phosphor glow, a slow rolling refresh beam with phosphor trail, slight beam misconvergence, rare horizontal-sync slips, subtle flicker, film grain and a vignette. Animated, runs on the GPU. The installer writes one copy per variant with the glow tinted to match.

| Variant | Id | Look |
| --- | --- | --- |
| Amber CRT | `amber` | P3 amber, the original |
| Green CRT | `green` | P1 green phosphor |
| White CRT | `white` | Cool paper-white monochrome |
| Plasma CRT | `plasma` | Red-orange gas-plasma display |
| BBS CRT | `bbs` | Late-night ANSI BBS: cyan text, magenta accents, blue highlights |

The themes work in any terminal. The shader needs **Windows Terminal** (1.13 or newer, with hardware rendering on).

## Showcase

| Amber CRT | Green CRT |
| --- | --- |
| ![Amber CRT](docs/amber.png) | ![Green CRT](docs/green.png) |
| **White CRT** | **Plasma CRT** |
| ![White CRT](docs/white.png) | ![Plasma CRT](docs/plasma.png) |
| **BBS CRT** | **Control panel** |
| ![BBS CRT](docs/bbs.png) | ![CRT Control panel](docs/control-panel.png) |

## Install

```powershell
git clone https://github.com/alanmsyarif/phosphor-monitor-theme
cd phosphor-monitor-theme
powershell -ExecutionPolicy Bypass -File .\install.ps1
```

No git? Download the repo as a ZIP from GitHub (**Code > Download ZIP**), extract it, and run `install.ps1` from that folder. To build a zip with only the install files yourself, run `.\dist.ps1`; it writes `dist\amber-crt.zip`.

That installs all five. To install only some, list their ids:

```powershell
powershell -ExecutionPolicy Bypass -File .\install.ps1 -Theme green,white
```

Then:

1. Open a new tab and pick a **Claude (… CRT)** profile from the dropdown, for example **Claude (Green CRT)**. It starts `claude` with the shader and color scheme on. Restart Windows Terminal if the profiles don't show up.
2. In Claude Code, run `/theme` and choose the matching theme, for example **Green CRT**.

For each variant, the installer writes a theme and a shader to `%USERPROFILE%\.claude\themes` and adds a Windows Terminal [fragment](https://learn.microsoft.com/windows/terminal/json-fragment-extensions). It never edits your `settings.json`.

### CRT effect on every tab

To get the shader on all tabs instead of just the new profiles, open Windows Terminal settings (`Ctrl+Shift+,`) and add this to `profiles.defaults`, using the variant you want:

```json
"experimental.pixelShaderPath": "%USERPROFILE%\\.claude\\themes\\green-crt.hlsl"
```

If environment variables aren't expanded on your version, write the full path instead.

## Control panel

```powershell
powershell -ExecutionPolicy Bypass -File .\crt-control.ps1
```

A small window to manage everything without touching files: pick a variant, **Install / Reset** or **Uninstall** it, open its terminal tab, change the glow **Tint**, and drag sliders for every knob in the table below. Changes save as you drag and Windows Terminal reloads the shader, so keep a CRT tab open next to the panel to watch. **Install / Reset** restores the defaults.

![CRT Control panel](docs/control-panel.png)

## Tuning by hand

Or edit the numbers at the top of `%USERPROFILE%\.claude\themes\<id>-crt.hlsl`. Windows Terminal reloads the shader when you save. Re-running the installer overwrites those edits; to keep them, edit `amber-crt.hlsl` in the repo instead. Everything except `TINT` carries over to every variant.

| Knob | Default | What it does |
| --- | --- | --- |
| `CURVE` | `0.0` | Barrel bulge of the glass. Try `0.035`. Mouse selection drifts near the edges when this is high. |
| `SCAN_PERIOD` | `4.0` | Scanline spacing in pixels at 100% scale |
| `SCAN_DEPTH` | `0.45` | How dark the gaps between scanlines get |
| `SCAN_BOOST` | `0.25` | Brightening at the center of each scanline |
| `SCAN_BLEED` | `0.6` | How much bright text spills into the gaps, like a fatter beam |
| `GLOW` / `GLOW_RADIUS` | `1.2` / `7.0` | Phosphor halo amount and reach, px |
| `GLOW_CORE` | `0.5` | Dense strokes run hot toward white; `0` = off |
| `CONVERGENCE` | `0.6` | Red/blue beam misalignment, px; gives faint color fringes. `0` = off |
| `FLICKER` | `0.018` | Brightness wobble. Kept tiny so the screen never visibly flashes. |
| `ROLL_SPEED` / `ROLL_STRENGTH` | `0.06` / `0.07` | Rolling refresh beam speed (screens per second) and background glow |
| `ROLL_TRAIL` | `14.0` | Phosphor decay behind the beam; bigger = shorter trail |
| `ROLL_BOOST` | `0.12` | How much text brightens as the beam passes |
| `ROLL_WOBBLE` | `0.6` | Horizontal tracking jitter inside the beam, px; `0` = off |
| `HSYNC` / `HSYNC_CHANCE` | `3.0` / `0.015` | Occasional horizontal-sync slip: a brief sideways ripple, px, and its odds per quarter second (about every 17 s). `HSYNC 0` = off |
| `NOISE` | `0.02` | Grain |
| `VIGNETTE` | `0.25` | Darker corners |
| `REFLECT` | `0.25` | Screen glow mirrored on the bezel glass. Only visible with `CURVE` above 0 |
| `TINT` | per variant | Phosphor color of the glow, rolling band and grain |

If the shader fails to compile, Windows Terminal shows an error banner instead of the effect.

## Uninstall

```powershell
powershell -ExecutionPolicy Bypass -File .\uninstall.ps1
```

That removes every variant. To remove only some, pass their ids: `.\uninstall.ps1 -Theme plasma`. `install.ps1 -Uninstall` does the same thing.

If you added the shader line to `profiles.defaults`, remove it by hand too. If the removed theme was active in Claude Code, pick another one with `/theme`.

## License

Apache-2.0

Misconvergence, h-sync slips and the bezel reflection were inspired by [cool-retro-term](https://github.com/Swordfish90/cool-retro-term) (GPL-3.0). No code was copied from it.
