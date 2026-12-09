// CRT - Windows Terminal pixel shader, pairs with the Claude Code "<Name> CRT" themes.
// This is the amber source; install.ps1 writes a copy per variant with only TINT changed.
// Hooked up via "experimental.pixelShaderPath" in a Windows Terminal profile (install.ps1 does this).
// WT re-runs this every frame because it reads Time. Tune the knobs below; save = live reload.
// Misconvergence, h-sync slips and bezel reflection are ideas from cool-retro-term; this code is independent.

Texture2D shaderTexture;
SamplerState samplerState;

cbuffer PixelShaderSettings {
    float  Time;        // seconds since shader load
    float  Scale;       // DPI scale (1.0 = 96 dpi)
    float2 Resolution;  // swap chain size, device pixels
    float4 Background;  // terminal background color
};

#define CURVE          0.0  // barrel bulge; 0 = flat (mouse selection drifts near edges if high)
#define SCAN_PERIOD    4.0    // scanline spacing in px at 100% scale; bigger = chunkier lines
#define SCAN_DEPTH     0.45   // how dark the gap between scanlines gets
#define SCAN_BOOST     0.25   // brightening at the center of each scanline
#define SCAN_BLEED     0.6    // bright text spills into the gaps (a fatter beam); 0 = gaps as dark everywhere
#define GLOW           1.2    // phosphor halo amount
#define GLOW_RADIUS    7.0    // halo reach in px at 100% scale
#define GLOW_CORE      0.5    // overdriven stroke centers run hot toward white; 0 = off
#define CONVERGENCE    0.6    // red/blue beams miss by this many px at 100% scale -> color fringes; 0 = off
#define FLICKER        0.018  // brightness wobble, keep tiny
#define ROLL_SPEED     0.06   // rolling refresh beam, screens per second (moves down)
#define ROLL_STRENGTH  0.07   // glow the beam paints on the background
#define ROLL_TRAIL     14.0   // phosphor decay behind the beam; bigger = shorter trail
#define ROLL_BOOST     0.12   // how much text brightens as the beam passes
#define ROLL_WOBBLE    0.6    // horizontal tracking jitter in the beam, px at 100% scale; 0 = off
#define HSYNC          3.0    // h-sync slip: sideways ripple, px at 100% scale; 0 = off
#define HSYNC_CHANCE   0.015  // odds of a slip per quarter second (0.015 = about every 17 s)
#define NOISE          0.02   // per-frame grain
#define VIGNETTE       0.25
#define REFLECT        0.25   // screen glow reflected on the bezel glass; shows only when CURVE > 0
#define TINT           float3(1.00, 0.72, 0.30)  // phosphor color for bloom/grain

static const float TAU = 6.2831853;

float hash(float2 p) {
    return frac(sin(dot(p, float2(12.9898, 78.233))) * 43758.5453);
}

float2 barrel(float2 uv) {
    uv = uv * 2.0 - 1.0;
    uv *= 1.0 + CURVE * uv.yx * uv.yx;
    return uv * 0.5 + 0.5;
}

// Average of 8 taps on a ring of radius r (uv units): a cheap blur.
float3 ring(float2 uv, float2 r) {
    float3 sum = 0;
    [unroll] for (int i = 0; i < 8; i++) {
        float a = i * (TAU / 8.0);
        sum += shaderTexture.Sample(samplerState, uv + r * float2(cos(a), sin(a))).rgb;
    }
    return sum / 8.0;
}

// Soft wide blur: 16 taps on a golden-angle spiral out to radius r, center-weighted.
// The spiral scatters the taps so the halo has no ghost copies of the text.
float3 halo(float2 uv, float2 r) {
    float3 sum = 0;
    float wsum = 0;
    [unroll] for (int i = 0; i < 16; i++) {
        float t = sqrt((i + 0.5) / 16.0);
        float w = exp(-2.0 * t * t);
        float a = i * 2.3999632;
        sum += w * shaderTexture.Sample(samplerState, uv + r * t * float2(cos(a), sin(a))).rgb;
        wsum += w;
    }
    return sum / wsum;
}

float4 main(float4 pos : SV_POSITION, float2 tex : TEXCOORD) : SV_TARGET {
    float2 uv = barrel(tex);
    float2 px = Scale / Resolution;  // one 100%-scale pixel in uv units

    // Outside the bent glass: dark bezel, faintly mirroring the screen's glow back.
    float2 over = max(-uv, uv - 1.0);
    if (max(over.x, over.y) > 0.0) {
        float2 mirrored = 1.0 - abs(1.0 - abs(uv));
        float3 refl = max(ring(mirrored, 6.0 * px) - Background.rgb, 0.0);
        return float4(REFLECT * refl * exp(-60.0 * max(over.x, over.y)), 1.0);
    }

    // Rolling refresh beam: sharp leading edge, phosphor trail decaying above it.
    // d = distance behind the beam head (0 at head, wraps to 1 just ahead of it).
    float d = frac(Time * ROLL_SPEED - uv.y);
    float beam = exp(-d * ROLL_TRAIL) * smoothstep(0.0, 0.004, d);
    uv.x += ROLL_WOBBLE * px.x * beam * sin(pos.y * 0.7 + Time * 37.0);

    // H-sync slip: now and then the picture ripples sideways for a quarter second, easing in and out.
    float slot = floor(Time * 4.0);
    float slip = step(hash(float2(slot, 7.0)), HSYNC_CHANCE) * sin(3.1415927 * frac(Time * 4.0));
    uv.x += HSYNC * px.x * slip * sin(uv.y * lerp(4.0, 40.0, hash(float2(slot, 3.0))) + Time * 3.0);

    // Misconvergence: red and blue land a hair left and right of green.
    float2 cv = float2(CONVERGENCE * px.x, 0.0);
    float3 col = float3(shaderTexture.Sample(samplerState, uv - cv).r,
                        shaderTexture.Sample(samplerState, uv).g,
                        shaderTexture.Sample(samplerState, uv + cv).b);

    // Phosphor halo. Background subtracted so only text glows;
    // each color glows as itself, leaning partly toward the phosphor tint.
    float3 bloom = max(halo(uv, GLOW_RADIUS * px) - Background.rgb, 0.0);
    col += GLOW * lerp(bloom, bloom * TINT, 0.4);

    // Hot core: where strokes are dense the phosphor saturates and whitens (squared, so thin edges stay put).
    float3 core = max(ring(uv, px) - Background.rgb, 0.0);
    col += GLOW_CORE * core * core;

    // Beam lights the background and lifts the text; added before scanlines so it shows their structure.
    col = col * (1.0 + ROLL_BOOST * beam) + ROLL_STRENGTH * beam * TINT;

    // Scanlines, snapped to whole device pixels (no moire at 125%/150%).
    // Line centers brighten; gaps darken, less so under bright text, so text keeps its punch.
    float row = pos.y / max(1.0, round(SCAN_PERIOD * Scale));
    float scan = 0.5 + 0.5 * cos(TAU * row);  // 1 = gap center
    float lum = saturate(max(col.r, max(col.g, col.b)));
    col *= lerp(1.0 + SCAN_BOOST, 1.0 - SCAN_DEPTH * (1.0 - SCAN_BLEED * lum), scan);

    // Low-amplitude flicker (two detuned sines, few Hz, no hard flashes).
    col *= 1.0 + FLICKER * sin(Time * 9.0) * sin(Time * 23.0);

    // Grain.
    col += NOISE * (hash(uv * Resolution + frac(Time) * 917.0) - 0.5) * TINT;

    // Vignette.
    float v = 16.0 * uv.x * uv.y * (1.0 - uv.x) * (1.0 - uv.y);
    col *= pow(saturate(v), VIGNETTE);

    return float4(saturate(col), 1.0);
}
