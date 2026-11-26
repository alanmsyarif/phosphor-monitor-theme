// Amber CRT - Windows Terminal pixel shader, pairs with Claude Code "Amber CRT" theme.
// Hooked up via "experimental.pixelShaderPath" in a Windows Terminal profile (install.ps1 does this).
// WT re-runs this every frame because it reads Time. Tune the knobs below; save = live reload.

Texture2D shaderTexture;
SamplerState samplerState;

cbuffer PixelShaderSettings {
    float  Time;        // seconds since shader load
    float  Scale;       // DPI scale (1.0 = 96 dpi)
    float2 Resolution;  // swap chain size, device pixels
    float4 Background;  // terminal background color
};

#define CURVE          0.0  // barrel bulge; 0 = flat (mouse selection drifts near edges if high)
#define SCAN_PERIOD    3.0    // scanline spacing in px at 100% scale
#define SCAN_DEPTH     0.30   // how dark the gap between scanlines gets
#define GLOW           0.45   // phosphor bloom amount
#define GLOW_RADIUS    1.6    // bloom spread in px at 100% scale
#define FLICKER        0.018  // brightness wobble, keep tiny
#define ROLL_SPEED     0.06   // rolling refresh band, screens per second
#define ROLL_STRENGTH  0.05
#define NOISE          0.02   // per-frame grain
#define VIGNETTE       0.25
#define TINT           float3(1.00, 0.72, 0.30)  // amber phosphor color for bloom/grain

static const float TAU = 6.2831853;

float hash(float2 p) {
    return frac(sin(dot(p, float2(12.9898, 78.233))) * 43758.5453);
}

float2 barrel(float2 uv) {
    uv = uv * 2.0 - 1.0;
    uv *= 1.0 + CURVE * uv.yx * uv.yx;
    return uv * 0.5 + 0.5;
}

float4 main(float4 pos : SV_POSITION, float2 tex : TEXCOORD) : SV_TARGET {
    float2 uv = barrel(tex);

    // Outside the bent glass: dark bezel.
    if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) {
        return float4(0.0, 0.0, 0.0, 1.0);
    }

    float3 col = shaderTexture.Sample(samplerState, uv).rgb;

    // Phosphor bloom: 8 taps around the pixel, tinted amber.
    float2 r = GLOW_RADIUS * Scale / Resolution;
    float3 bloom = 0;
    bloom += shaderTexture.Sample(samplerState, uv + float2( r.x, 0)).rgb;
    bloom += shaderTexture.Sample(samplerState, uv + float2(-r.x, 0)).rgb;
    bloom += shaderTexture.Sample(samplerState, uv + float2(0,  r.y)).rgb;
    bloom += shaderTexture.Sample(samplerState, uv + float2(0, -r.y)).rgb;
    bloom += shaderTexture.Sample(samplerState, uv + 2.0 * float2( r.x,  r.y)).rgb;
    bloom += shaderTexture.Sample(samplerState, uv + 2.0 * float2(-r.x,  r.y)).rgb;
    bloom += shaderTexture.Sample(samplerState, uv + 2.0 * float2( r.x, -r.y)).rgb;
    bloom += shaderTexture.Sample(samplerState, uv + 2.0 * float2(-r.x, -r.y)).rgb;
    bloom /= 8.0;
    col += GLOW * bloom * TINT;

    // Scanlines, in curved space so they bend with the glass.
    float row = uv.y * Resolution.y / (SCAN_PERIOD * Scale);
    float scan = 0.5 + 0.5 * cos(TAU * row);
    col *= 1.0 - SCAN_DEPTH * scan;

    // Slow rolling refresh band.
    float band = frac(uv.y - Time * ROLL_SPEED) - 0.5;
    col += ROLL_STRENGTH * exp(-band * band * 180.0) * TINT;

    // Low-amplitude flicker (two detuned sines, few Hz, no hard flashes).
    col *= 1.0 + FLICKER * sin(Time * 9.0) * sin(Time * 23.0);

    // Grain.
    col += NOISE * (hash(uv * Resolution + frac(Time) * 917.0) - 0.5) * TINT;

    // Vignette.
    float v = 16.0 * uv.x * uv.y * (1.0 - uv.x) * (1.0 - uv.y);
    col *= pow(saturate(v), VIGNETTE);

    return float4(saturate(col), 1.0);
}
