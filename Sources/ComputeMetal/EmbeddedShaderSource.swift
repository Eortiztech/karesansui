// Auto-generated embedded Metal shader source for zero-unwrap runtime compilation.
enum EmbeddedShaderSource {
    static let metalSource: String = #"""
#include <metal_stdlib>

#ifdef __METAL_VERSION__
#include <metal_stdlib>
#else
#include <stdint.h>
#endif

#include <simd/simd.h>

#ifdef __cplusplus
#define ZEN_STATIC_ASSERT(cond, msg) static_assert(cond, msg)
#else
#define ZEN_STATIC_ASSERT(cond, msg) _Static_assert(cond, msg)
#endif

/// Buffer binding indices shared across C17, Swift 6, and Metal shaders.
typedef enum KSBufferIndex {
    KS_BUFFER_INDEX_UNIFORMS = 0
} KSBufferIndex;

/// Six mathematically crisp, zero-ring optical fluted-glass & interference patterns.
typedef enum KSOpticalPattern {
    KS_PATTERN_LINEAR_FLUTES    = 0, /* Clean parallel cylindrical architectural ribs      */
    KS_PATTERN_CROSS_REEDED     = 1, /* Orthogonal intersecting prismatic diamond flutes   */
    KS_PATTERN_WAVE_MOIRE       = 2, /* Dual phase-shifted sine interference silk gratings */
    KS_PATTERN_HERRINGBONE      = 3, /* Precision angled architectural chevron pleats      */
    KS_PATTERN_CURL_STREAMLINES = 4, /* Divergence-free 2D curl laminar streamlines        */
    KS_PATTERN_MACRO_FRESNEL    = 5  /* Wide sweeping asymmetric macro cylindrical bands   */
} KSOpticalPattern;

/// Nine surface models: 6 Nature Geological Biomes (0..5) + 3 Modern Original Studio Styles (6..8).
typedef enum KSGeologyBiome {
    KS_BIOME_VOLCANIC_BASALT     = 0, /* Sharp terraced obsidian ridges & caldera fissures  */
    KS_BIOME_AEOLIAN_DUNES       = 1, /* Asymmetric wind-sculpted desert crests & slopes    */
    KS_BIOME_KARST_TERRACES      = 2, /* Stepped travertine pools & smooth contour ledges   */
    KS_BIOME_GLACIAL_FJORD       = 3, /* Fractured Voronoi ice plates & abyssal channels    */
    KS_BIOME_SEDIMENTARY_STRATA  = 4, /* Tectonically folded fault & canyon strata layers   */
    KS_BIOME_COASTAL_TIDE_FLATS  = 5, /* Minimalist Karesansui tidal sandbars & Ma channels */
    KS_BIOME_MODERN_SPLIT_PRISM  = 6, /* Modern Original: crisp angled color-block prism    */
    KS_BIOME_MODERN_MONOLITH     = 7, /* Modern Original: sleek architectural glass panels  */
    KS_BIOME_MODERN_MA_SANCTUARY = 8  /* Modern Original: smooth laminar glass & Ma basins  */
} KSGeologyBiome;

/// 176-byte (11 * 16, 16-byte-aligned) Optical, Surface/Geology, Pigment Separation & Solar block.
typedef struct __attribute__((aligned(16))) KSSceneUniforms {
    simd_float4 color1;             /* 16B (0..16)   Primary pigment zone                   */
    simd_float4 color2;             /* 16B (16..32)  Secondary pigment zone                 */
    simd_float4 color3;             /* 16B (32..48)  Crest / accent pigment zone            */
    simd_float4 color4;             /* 16B (48..64)  Deep recessed shelf pigment zone       */
    simd_float2 resolution;         /* 8B  (64..72)  Render target dimensions (px)          */
    simd_float2 terrain_offset;     /* 8B  (72..80)  Seed-derived vista offset              */
    float seed_phase;               /* 4B  (80..84)  Optical pattern seed phase             */
    float geology_seed;             /* 4B  (84..88)  Independent surface/terrain seed phase */
    float flute_frequency;          /* 4B  (88..92)  Optical rib spatial frequency          */
    float flute_depth;              /* 4B  (92..96)  Optical flute relief amplitude         */
    float refraction_strength;      /* 4B  (96..100) Snell chromatic refraction scale       */
    float specular_intensity;       /* 4B  (100..104) GGX ridge & terrace specular scale    */
    float rotation_radians;         /* 4B  (104..108) Optical flute orientation (radians)   */
    float terrain_scale;            /* 4B  (108..112) Surface / geological spatial scale    */
    float domain_warp;              /* 4B  (112..116) Two-pass tectonic warp turbulence     */
    float strata_terracing;         /* 4B  (116..120) Contour step terracing [0..1]         */
    float erosion_smoothness;       /* 4B  (120..124) Ridge / transition smoothing [0..1]   */
    float flute_terrain_blend;      /* 4B  (124..128) Flute-to-surface deflection & mask    */
    float strata_angle_radians;     /* 4B  (128..132) Architectural plane / fault angle     */
    float elevation_contrast;       /* 4B  (132..136) Zone & relief contrast                */
    uint32_t optical_pattern;       /* 4B  (136..140) KSOpticalPattern (0..5)               */
    uint32_t geology_biome;         /* 4B  (140..144) KSGeologyBiome (0..8)                 */
    uint32_t active_color_count;    /* 4B  (144..148) Clamped [1..4] pigment channels       */
    uint32_t samples;               /* 4B  (148..152) 1, 2, or 4 RGSS samples               */
    uint32_t solar_enabled;         /* 4B  (152..156) 0=studio key light, 1=24h solar arc   */
    float solar_altitude;           /* 4B  (156..160) Degrees [-30..+75]                    */
    float solar_azimuth;            /* 4B  (160..164) Degrees [0..360] clockwise from North */
    float solar_warmth;             /* 4B  (164..168) [0..1] color-temperature warmth       */
    float color_separation;         /* 4B  (168..172) [0..1] crisp pigment zone separation  */
    float pattern_blend;            /* 4B  (172..176) [0..1] secondary optical weave blend  */
} KSSceneUniforms;

ZEN_STATIC_ASSERT(sizeof(KSSceneUniforms) == 176, "KSSceneUniforms must be an exact 176 bytes");
ZEN_STATIC_ASSERT(__alignof__(KSSceneUniforms) == 16, "KSSceneUniforms must be 16-byte aligned");


using namespace metal;

struct VertexOut {
    float4 position [[position]];
    float2 uv;
};

struct HarmonyPalette {
    float3 zonePrimary;    /* Primary pigment zone (color1)            */
    float3 zoneSecondary;  /* Secondary pigment zone (color2)          */
    float3 zoneAccent;     /* Crest / highlight pigment zone (color3)  */
    float3 zoneShelf;      /* Deep recessed shelf pigment zone (color4)*/
};

struct GeologySample {
    float elevation;       /* Normalized [0..1] sculpted or architectural height */
    float basinMask;       /* 1.0 inside deep negative-space shadow channels (Ma)*/
    float ridgeRim;        /* Contour ledge / prism seam accent mask             */
    float strataTone;      /* Secondary band / facet coordinate [0..1]           */
};

struct GlassSample {
    float height;          /* Combined surface + bent optical flute height       */
    float fluteArch;       /* Primary optical rib arch [0..1]                    */
    float flutePhase;      /* Continuous optical phase for dispersion            */
    float secondaryArch;   /* Secondary cross-reed / moire / bevel modulation    */
    GeologySample geo;
};

struct SolarLightingState {
    float3 keyDir;
    float3 rimDir;
    float3 keyTint;
    float3 skyZenithTint;
    float  exposureScale;
    float  shadowSoftness;
};

vertex VertexOut zenVertex(uint vid [[vertex_id]]) {
    const float2 pos[3] = {
        float2(-1.0f, -1.0f),
        float2( 3.0f, -1.0f),
        float2(-1.0f,  3.0f)
    };
    VertexOut out;
    out.position = float4(pos[vid], 0.0f, 1.0f);
    out.uv = pos[vid] * 0.5f + 0.5f;
    return out;
}

static inline float2x2 rot2(float angle) {
    const float cs = cos(angle);
    const float sn = sin(angle);
    return float2x2(cs, -sn, sn, cs);
}

static inline float2 toSceneCoords(float2 uv, float2 res) {
    const float2 centered = uv * 2.0f - 1.0f;
    const float aspect = res.x / max(res.y, 1.0f);
    if (aspect >= 1.0f) {
        return float2(centered.x * aspect, centered.y);
    }
    return float2(centered.x, centered.y / aspect);
}

/* -------------------------------------------------------------------------- */
/* Deterministic Gradient, Multifractal, Curl & Voronoi Primitives (Zero Rings)*/
/* -------------------------------------------------------------------------- */

static inline float hash21(float2 pt) {
    float3 p3 = fract(float3(pt.xyx) * 0.1031f);
    p3 += dot(p3, p3.yzx + 33.33f);
    return fract((p3.x + p3.y) * p3.z);
}

static inline float2 hash22(float2 pt) {
    float3 p3 = fract(float3(pt.xyx) * float3(0.1031f, 0.1030f, 0.0973f));
    p3 += dot(p3, p3.yzx + 33.33f);
    return fract((p3.xx + p3.yz) * p3.zy);
}

static inline float valueNoise2(float2 pt) {
    const float2 ip = floor(pt);
    const float2 fp = fract(pt);
    const float2 sm = fp * fp * fp * (fp * (fp * 6.0f - 15.0f) + 10.0f);

    const float n00 = hash21(ip + float2(0.0f, 0.0f));
    const float n10 = hash21(ip + float2(1.0f, 0.0f));
    const float n01 = hash21(ip + float2(0.0f, 1.0f));
    const float n11 = hash21(ip + float2(1.0f, 1.0f));

    return mix(mix(n00, n10, sm.x), mix(n01, n11, sm.x), sm.y);
}

static inline float fbm2(float2 pt, float smoothness) {
    float sum = 0.0f;
    float amp = 0.52f;
    float norm = 0.0f;
    const float gain = mix(0.52f, 0.30f, clamp(smoothness, 0.0f, 1.0f));
    const float2x2 octRot = float2x2(0.80f, -0.60f, 0.60f, 0.80f);
    float2 cur = pt;

    for (int i = 0; i < 5; ++i) {
        sum += amp * valueNoise2(cur);
        norm += amp;
        cur = octRot * cur * 2.03f + float2(17.1f, 31.7f);
        amp *= gain;
    }
    return sum / max(norm, 1e-4f);
}

static inline float ridgedMultifractal2(float2 pt, float smoothness) {
    float sum = 0.0f;
    float amp = 0.55f;
    float weight = 1.0f;
    float norm = 0.0f;
    const float gain = mix(0.50f, 0.28f, clamp(smoothness, 0.0f, 1.0f));
    const float2x2 octRot = float2x2(0.80f, 0.60f, -0.60f, 0.80f);
    float2 cur = pt;

    for (int i = 0; i < 5; ++i) {
        float sig = 1.0f - abs(valueNoise2(cur) * 2.0f - 1.0f);
        sig = mix(sig * sig, smoothstep(0.0f, 1.0f, sig), smoothness * 0.65f);
        sig *= weight;
        weight = clamp(sig * 1.65f, 0.15f, 1.0f);
        sum += sig * amp;
        norm += amp;
        cur = octRot * cur * 2.07f + float2(11.3f, 23.9f);
        amp *= gain;
    }
    return sum / max(norm, 1e-4f);
}

static inline float2 voronoiPlates(float2 pt) {
    const float2 baseCell = floor(pt);
    const float2 local = fract(pt);
    float d1 = 8.0f;
    float d2 = 8.0f;
    float cellTone = 0.5f;

    for (int dy = -1; dy <= 1; ++dy) {
        for (int dx = -1; dx <= 1; ++dx) {
            const float2 offset = float2(float(dx), float(dy));
            const float2 rnd = hash22(baseCell + offset);
            const float2 site = offset + 0.15f + 0.70f * rnd - local;
            const float distSq = dot(site, site);
            if (distSq < d1) {
                d2 = d1;
                d1 = distSq;
                cellTone = rnd.x;
            } else if (distSq < d2) {
                d2 = distSq;
            }
        }
    }
    const float edgeGap = sqrt(max(d2, 0.0f)) - sqrt(max(d1, 0.0f));
    return float2(edgeGap, cellTone);
}

static inline float2 curlField2(float2 pt, float seed) {
    const float eps = 0.045f;
    const float2 base = pt + float2(seed * 0.37f, seed * 0.61f);
    const float pU = fbm2(base + float2(0.0f, eps), 0.55f);
    const float pD = fbm2(base - float2(0.0f, eps), 0.55f);
    const float pR = fbm2(base + float2(eps, 0.0f), 0.55f);
    const float pL = fbm2(base - float2(eps, 0.0f), 0.55f);
    return float2(pU - pD, -(pR - pL)) / (2.0f * eps);
}

static inline float smoothTerrace(float hVal, float steps, float softness) {
    const float scaled = hVal * steps;
    const float base = floor(scaled);
    const float fr = fract(scaled);
    const float edge = mix(0.06f, 0.44f, clamp(softness, 0.0f, 1.0f));
    return (base + smoothstep(0.5f - edge, 0.5f + edge, fr)) / steps;
}

static inline float smoothFluteArch(float phase) {
    const float uVal = 0.5f + 0.5f * cos(phase);
    const float kVal = 0.036f;
    return (sqrt(uVal + kVal) - sqrt(kVal)) / (sqrt(1.0f + kVal) - sqrt(kVal));
}

/* -------------------------------------------------------------------------- */
/* Pure Unmuddied Pigment Harmony & 24-Hour Solar Trajectory                  */
/* -------------------------------------------------------------------------- */

static inline HarmonyPalette resolveHarmonyPalette(constant KSSceneUniforms &uniforms) {
    const float3 c1 = max(uniforms.color1.xyz, float3(0.002f));
    const float3 c2 = max(uniforms.color2.xyz, float3(0.002f));
    const float3 c3 = max(uniforms.color3.xyz, float3(0.002f));
    const float3 c4 = max(uniforms.color4.xyz, float3(0.001f));
    const uint count = clamp(uniforms.active_color_count, 1u, 4u);

    HarmonyPalette hp;
    if (count == 1u) {
        hp.zonePrimary   = c1;
        hp.zoneSecondary = c1 * 1.18f;
        hp.zoneAccent    = mix(c1, float3(1.0f), 0.45f);
        hp.zoneShelf     = c1 * 0.35f;
    } else if (count == 2u) {
        hp.zonePrimary   = c1;
        hp.zoneSecondary = c2;
        hp.zoneAccent    = mix(c2, float3(1.0f), 0.25f);
        hp.zoneShelf     = c1 * 0.42f;
    } else if (count == 3u) {
        hp.zonePrimary   = c1;
        hp.zoneSecondary = c2;
        hp.zoneAccent    = c3;
        hp.zoneShelf     = c1 * 0.45f;
    } else {
        hp.zonePrimary   = c1;
        hp.zoneSecondary = c2;
        hp.zoneAccent    = c3;
        hp.zoneShelf     = c4;
    }
    return hp;
}

static inline SolarLightingState evaluateSolarState(
    HarmonyPalette harmony,
    constant KSSceneUniforms &uniforms
) {
    SolarLightingState st;
    const float3 accentGlint = mix(harmony.zoneAccent, float3(1.0f), 0.32f);

    if (uniforms.solar_enabled == 0u) {
        st.keyDir         = normalize(float3(-0.62f, 0.58f, 0.53f));
        st.rimDir         = normalize(float3( 0.70f, -0.44f, 0.56f));
        st.keyTint        = accentGlint;
        st.skyZenithTint  = float3(0.018f, 0.020f, 0.024f);
        st.exposureScale  = 1.12f;
        st.shadowSoftness = 0.0f;
        return st;
    }

    const float altDeg = clamp(uniforms.solar_altitude, -30.0f, 75.0f);
    const float azRad  = uniforms.solar_azimuth * (3.14159265f / 180.0f);
    const float warmth = clamp(uniforms.solar_warmth, 0.0f, 1.0f);

    const float dayWeight = smoothstep(-6.0f, 4.0f, altDeg);
    const float sunElevDeg = clamp(max(altDeg, 5.5f), 5.5f, 75.0f);
    const float sunElevRad = sunElevDeg * (3.14159265f / 180.0f);
    const float horizLen   = cos(sunElevRad);
    const float3 sunVec = normalize(float3(
        sin(azRad) * horizLen,
        cos(azRad) * horizLen * 0.72f + 0.22f,
        sin(sunElevRad)
    ));
    const float3 moonVec = normalize(float3(-sin(azRad) * 0.78f, 0.52f, 0.38f));
    st.keyDir = normalize(mix(moonVec, sunVec, dayWeight));
    st.rimDir = normalize(float3(-st.keyDir.x * 0.85f, -st.keyDir.y * 0.55f + 0.25f, 0.48f));

    const float3 nightMoon   = float3(0.42f, 0.52f, 0.76f);
    const float3 blueHour    = float3(0.48f, 0.62f, 0.94f);
    const float3 goldenAmber = mix(float3(0.92f, 0.64f, 0.32f), float3(1.00f, 0.68f, 0.28f), warmth);
    const float3 solarNoon   = mix(float3(0.96f, 0.98f, 0.98f), float3(1.00f, 0.94f, 0.84f), warmth * 0.30f);

    const float tBlue   = smoothstep(-16.0f, -3.0f, altDeg);
    const float tGolden = smoothstep(-2.0f, 8.0f, altDeg);
    const float tNoon   = smoothstep(18.0f, 52.0f, altDeg);

    float3 solarColor = mix(nightMoon, blueHour, tBlue);
    solarColor = mix(solarColor, goldenAmber, tGolden);
    solarColor = mix(solarColor, solarNoon, tNoon);
    st.keyTint = mix(accentGlint, solarColor, 0.55f);

    const float3 nightSky = float3(0.003f, 0.005f, 0.010f);
    const float3 duskSky  = float3(0.012f, 0.018f, 0.036f);
    const float3 warmSky  = float3(0.032f, 0.022f, 0.014f);
    const float3 noonSky  = float3(0.026f, 0.030f, 0.034f);
    float3 zenith = mix(nightSky, duskSky, tBlue);
    zenith = mix(zenith, warmSky, tGolden);
    zenith = mix(zenith, noonSky, tNoon);
    st.skyZenithTint = zenith;

    st.exposureScale  = mix(0.42f, 1.24f, smoothstep(-18.0f, 48.0f, altDeg));
    st.shadowSoftness = smoothstep(-4.0f, 4.0f, altDeg);
    return st;
}

/* -------------------------------------------------------------------------- */
/* 9 Surface Models: 6 Nature Landscapes (0..5) + 3 Modern Original (6..8)    */
/* -------------------------------------------------------------------------- */

static inline GeologySample getGeologicalHeight(float2 pt, constant KSSceneUniforms &uniforms) {
    const uint biome = uniforms.geology_biome;
    const float erosion = clamp(uniforms.erosion_smoothness, 0.0f, 1.0f);
    const float warpAmt = uniforms.domain_warp;
    const float terraceAmt = clamp(uniforms.strata_terracing, 0.0f, 1.0f);
    const float gSeed = uniforms.geology_seed;
    const float2 oriented = rot2(uniforms.strata_angle_radians) * pt;

    /* --- Modern Original Architectural Studio Modes (6..8): Zero Rock Noise --- */
    if (biome >= (uint)KS_BIOME_MODERN_SPLIT_PRISM) {
        GeologySample ms;
        const float phaseShift = sin(gSeed * 0.17f) * 0.22f;

        if (biome == (uint)KS_BIOME_MODERN_SPLIT_PRISM) {
            /* 6: Modern Split Prism — crisp angled geometric color-block planes */
            const float wave = warpAmt * 0.14f * sin(oriented.y * 1.85f * uniforms.terrain_scale + gSeed * 0.13f);
            float sweep = clamp(oriented.x * 0.44f * uniforms.terrain_scale + oriented.y * 0.16f + 0.52f + phaseShift + wave, 0.0f, 1.0f);
            if (terraceAmt > 0.02f) {
                sweep = mix(sweep, smoothTerrace(sweep, 4.0f, 0.14f + 0.45f * erosion), terraceAmt * 0.85f);
            }
            const float seamA = exp(-pow((sweep - 0.36f) * 18.0f, 2.0f));
            const float seamB = exp(-pow((sweep - 0.70f) * 18.0f, 2.0f));
            ms.elevation  = sweep;
            ms.basinMask  = 0.0f;
            ms.ridgeRim   = clamp(seamA + seamB, 0.0f, 1.0f) * 0.75f;
            ms.strataTone = clamp(0.5f + 0.5f * cos(oriented.y * 2.4f + phaseShift), 0.0f, 1.0f);
            return ms;
        }

        if (biome == (uint)KS_BIOME_MODERN_MONOLITH) {
            /* 7: Modern Monolith Glass — sleek architectural vertical/angled glass panels */
            const float panelCoord = (oriented.x * 0.62f + phaseShift) * uniforms.terrain_scale;
            const float archSweep = clamp(0.50f + 0.46f * tanh(panelCoord * (0.95f + 0.45f * uniforms.elevation_contrast)), 0.0f, 1.0f);
            const float subtleBand = 0.5f + 0.5f * sin(panelCoord * 3.14159265f + warpAmt * 0.35f * sin(oriented.y * 1.4f));
            ms.elevation  = mix(archSweep, subtleBand, 0.28f * terraceAmt);
            ms.basinMask  = 0.0f;
            ms.ridgeRim   = exp(-pow((archSweep - 0.50f) * 12.0f, 2.0f)) * 0.55f;
            ms.strataTone = subtleBand;
            return ms;
        }

        /* 8: Modern Ma Sanctuary — smooth minimalist sanctuary curves & calm #000000 Ma channels */
        const float ribbonFlow = oriented.y * 1.15f * uniforms.terrain_scale
                               + (0.28f + 0.34f * warpAmt) * sin(oriented.x * 1.25f + gSeed * 0.19f)
                               + 0.14f * cos(oriented.x * 2.35f - gSeed * 0.11f);
        const float ribbonVal = 0.5f + 0.5f * cos(ribbonFlow * 2.35f);
        const float contrasted = clamp((ribbonVal - 0.42f) * uniforms.elevation_contrast + 0.48f, 0.0f, 1.0f);
        const float maBasin = 1.0f - smoothstep(0.14f, 0.34f, contrasted);
        const float meniscus = exp(-pow((contrasted - 0.33f) * 11.0f, 2.0f));
        ms.elevation  = contrasted;
        ms.basinMask  = maBasin;
        ms.ridgeRim   = meniscus;
        ms.strataTone = clamp(0.5f + 0.5f * sin(oriented.x * 1.6f + phaseShift), 0.0f, 1.0f);
        return ms;
    }

    /* --- Two-Pass Domain-Warped Nature Landscape Biomes (0..5) --- */
    const float2 sp = oriented * uniforms.terrain_scale + uniforms.terrain_offset;

    const float2 qWarp = float2(
        fbm2(sp + float2(gSeed * 0.13f, gSeed * 0.29f), erosion * 0.6f),
        fbm2(sp + float2(5.2f + gSeed * 0.19f, 1.3f), erosion * 0.6f)
    ) - 0.5f;

    const float2 rWarp = float2(
        fbm2(sp + 2.35f * qWarp + float2(1.7f, 9.2f + gSeed * 0.11f), erosion),
        fbm2(sp + 2.35f * qWarp + float2(8.3f, 2.8f), erosion)
    ) - 0.5f;

    const float2 wp = sp + warpAmt * 0.72f * rWarp;

    float rawElev = 0.5f;
    float strataTone = 0.5f;

    if (biome == (uint)KS_BIOME_VOLCANIC_BASALT) {
        const float ridges = ridgedMultifractal2(wp * 1.18f, erosion * 0.45f);
        const float macroCaldera = fbm2(wp * 0.52f + float2(3.1f, 7.4f), 0.75f);
        rawElev = clamp(ridges * 0.76f + macroCaldera * 0.34f - 0.08f, 0.0f, 1.0f);
        rawElev = mix(rawElev, smoothTerrace(rawElev, 5.0f, erosion * 0.5f), 0.42f + 0.45f * terraceAmt);
        strataTone = smoothstep(0.35f, 0.85f, ridges);
    } else if (biome == (uint)KS_BIOME_AEOLIAN_DUNES) {
        const float drift = (fbm2(wp * 0.58f, 0.80f) - 0.5f) * (1.2f + warpAmt * 0.8f);
        const float dunePhase = (sp.y * 1.85f + drift + 0.25f * sin(sp.x * 1.10f));
        const float cyc = fract(dunePhase);
        const float windward = smoothstep(0.0f, 0.74f, cyc);
        const float slipFace = 1.0f - smoothstep(0.74f, 1.0f, cyc);
        const float duneCrest = windward * slipFace / 0.74f;
        const float macroSwell = fbm2(wp * 0.40f, 0.85f);
        rawElev = clamp(duneCrest * 0.72f + macroSwell * 0.32f, 0.0f, 1.0f);
        strataTone = smoothstep(0.55f, 0.96f, duneCrest);
    } else if (biome == (uint)KS_BIOME_KARST_TERRACES) {
        const float baseKarst = fbm2(wp * 0.92f, 0.45f + 0.45f * erosion);
        const float poolSteps = 5.0f + floor(terraceAmt * 4.0f);
        const float terraced = smoothTerrace(baseKarst, poolSteps, 0.18f + 0.55f * erosion);
        rawElev = mix(baseKarst, terraced, 0.72f + 0.25f * terraceAmt);
        strataTone = fract(baseKarst * poolSteps);
    } else if (biome == (uint)KS_BIOME_GLACIAL_FJORD) {
        const float2 vor = voronoiPlates(wp * 1.45f);
        const float channelMask = smoothstep(0.03f, mix(0.16f, 0.34f, erosion), vor.x);
        const float plateTilt = fbm2(wp * 0.75f, 0.75f) * 0.28f + vor.y * 0.24f;
        rawElev = channelMask * (0.58f + plateTilt);
        strataTone = vor.y;
    } else if (biome == (uint)KS_BIOME_SEDIMENTARY_STRATA) {
        const float fold = fbm2(wp * 0.68f, 0.55f + 0.35f * erosion) * 1.65f;
        const float faultCoord = sp.y * 2.15f + fold * (0.85f + 0.75f * warpAmt);
        const float bandA = 0.5f + 0.5f * sin(faultCoord * 3.14159265f);
        const float bandB = 0.5f + 0.5f * cos(faultCoord * 6.2831853f + wp.x * 1.4f);
        rawElev = clamp(0.54f * bandA + 0.24f * bandB + 0.26f * (fold * 0.5f), 0.0f, 1.0f);
        strataTone = bandB;
    } else {
        const float tideFlow = fbm2(float2(wp.x * 0.55f, wp.y * 1.05f), 0.72f + 0.24f * erosion);
        const float sandbar = smoothstep(0.28f, 0.74f, tideFlow);
        const float microRipple = 0.5f + 0.5f * sin((wp.y * 5.2f + tideFlow * 3.4f));
        rawElev = clamp(sandbar * 0.82f + microRipple * 0.10f * sandbar, 0.0f, 1.0f);
        strataTone = sandbar;
    }

    if (terraceAmt > 0.02f && biome != (uint)KS_BIOME_KARST_TERRACES) {
        const float stepped = smoothTerrace(rawElev, 6.0f, 0.24f + 0.50f * erosion);
        rawElev = mix(rawElev, stepped, terraceAmt * 0.78f);
    }

    const float contrasted = clamp((rawElev - 0.46f) * uniforms.elevation_contrast + 0.48f, 0.0f, 1.0f);
    const float basinMask = 1.0f - smoothstep(0.12f, 0.34f, contrasted);
    const float rimDiff = (contrasted - 0.34f) * 9.0f;
    const float ridgeRim = exp(-(rimDiff * rimDiff));

    GeologySample gs;
    gs.elevation  = contrasted;
    gs.basinMask  = basinMask;
    gs.ridgeRim   = ridgeRim;
    gs.strataTone = clamp(strataTone, 0.0f, 1.0f);
    return gs;
}

/* -------------------------------------------------------------------------- */
/* 6-Pattern Zero-Ring Optical Glass Refraction Engine                        */
/* -------------------------------------------------------------------------- */

static inline GlassSample evaluateSurface(float2 pt, constant KSSceneUniforms &uniforms) {
    const GeologySample geo = getGeologicalHeight(pt, uniforms);
    const float geoEps = 0.018f;
    const float geoR = getGeologicalHeight(pt + float2(geoEps, 0.0f), uniforms).elevation;
    const float geoU = getGeologicalHeight(pt + float2(0.0f, geoEps), uniforms).elevation;
    const float2 geoSlope = float2(geoR - geo.elevation, geoU - geo.elevation) / geoEps;

    const float2 rotPt = rot2(uniforms.rotation_radians) * pt;
    const float freq = uniforms.flute_frequency;
    const float patBlend = uniforms.pattern_blend;
    const float geoBlend = uniforms.flute_terrain_blend;
    const uint pat = uniforms.optical_pattern;
    const bool isModern = (uniforms.geology_biome >= (uint)KS_BIOME_MODERN_SPLIT_PRISM);

    const float bendScale = isModern ? 0.28f : 1.0f;
    const float terrainBend = (geoSlope.x * 0.065f + geoSlope.y * 0.045f + (geo.elevation - 0.5f) * 0.22f)
                            * geoBlend * bendScale;

    float primaryArch = 0.5f;
    float secondaryArch = 0.5f;
    float flutePhase = 0.0f;

    if (pat == (uint)KS_PATTERN_LINEAR_FLUTES) {
        flutePhase = (rotPt.x + terrainBend) * freq;
        primaryArch = smoothFluteArch(flutePhase);
        secondaryArch = 0.5f + 0.5f * cos(flutePhase * 2.0f);
        if (patBlend > 0.01f) {
            const float subHarm = smoothFluteArch(flutePhase * 0.5f + uniforms.seed_phase * 0.2f);
            primaryArch = mix(primaryArch, 0.65f * primaryArch + 0.35f * subHarm, patBlend);
        }
    } else if (pat == (uint)KS_PATTERN_CROSS_REEDED) {
        const float phaseX = (rotPt.x + terrainBend) * freq;
        const float phaseY = (rotPt.y - terrainBend * 0.75f) * (freq * (0.68f + 0.32f * patBlend));
        const float archX = smoothFluteArch(phaseX);
        const float archY = smoothFluteArch(phaseY);
        flutePhase = phaseX + phaseY * 0.5f;
        primaryArch = clamp(0.54f * archX + 0.46f * archY + 0.18f * archX * archY - 0.08f, 0.0f, 1.0f);
        secondaryArch = archY;
    } else if (pat == (uint)KS_PATTERN_WAVE_MOIRE) {
        const float2 dirA = rot2(0.18f + 0.14f * patBlend) * rotPt;
        const float2 dirB = rot2(-0.18f - 0.14f * patBlend) * rotPt;
        const float phA = (dirA.x + terrainBend * 0.9f) * freq;
        const float phB = (dirB.x - terrainBend * 0.7f) * (freq * 0.94f) + uniforms.seed_phase * 0.35f;
        const float gA = smoothFluteArch(phA);
        const float gB = smoothFluteArch(phB);
        const float moireEnv = 0.5f + 0.5f * cos(phA - phB);
        flutePhase = (phA + phB) * 0.5f;
        primaryArch = clamp(mix(0.52f * gA + 0.48f * gB, gA * gB * 1.28f, 0.45f + 0.35f * patBlend), 0.0f, 1.0f);
        secondaryArch = moireEnv;
    } else if (pat == (uint)KS_PATTERN_HERRINGBONE) {
        const float panelPitch = 2.6f + 2.4f * patBlend;
        const float zigCoord = rotPt.y * panelPitch;
        const float zigTri = 1.0f - 4.0f * abs(fract(zigCoord) - 0.5f);
        const float smoothZig = tanh(zigTri * 3.4f) / tanh(3.4f);
        flutePhase = (rotPt.x + smoothZig * 0.16f + terrainBend) * freq;
        primaryArch = smoothFluteArch(flutePhase);
        secondaryArch = 0.5f + 0.5f * smoothZig;
    } else if (pat == (uint)KS_PATTERN_CURL_STREAMLINES) {
        const float2 curlVec = curlField2(rotPt * (0.85f + 0.55f * patBlend), uniforms.seed_phase);
        const float laminarAdvect = rotPt.x + 0.24f * curlVec.x + 0.14f * curlVec.y + terrainBend * 1.15f;
        flutePhase = laminarAdvect * freq;
        primaryArch = smoothFluteArch(flutePhase);
        secondaryArch = clamp(0.5f + 0.5f * curlVec.y, 0.0f, 1.0f);
    } else {
        const float macroFreq = max(freq * (0.16f + 0.10f * patBlend), 5.5f);
        const float sweep = (rotPt.x + 0.09f * sin(rotPt.y * 1.35f) + terrainBend * 1.25f) * macroFreq;
        const float bandCell = fract(sweep / 6.2831853f);
        const float paraLens = 1.0f - pow(bandCell * 2.0f - 1.0f, 2.0f);
        const float stepReturn = smoothstep(0.0f, 0.08f, bandCell) * (1.0f - smoothstep(0.92f, 1.0f, bandCell));
        flutePhase = sweep;
        primaryArch = paraLens * stepReturn;
        secondaryArch = smoothFluteArch(sweep * 3.0f);
    }

    const float channelAtten = mix(1.0f, 1.0f - geo.basinMask * 0.86f, geoBlend);
    const float fluteRelief = (primaryArch + 0.055f * secondaryArch * primaryArch)
                            * uniforms.flute_depth * channelAtten;
    const float geoRelief = geo.elevation * (isModern ? 0.018f : (0.048f + 0.068f * geoBlend));

    GlassSample gs;
    gs.height        = geoRelief + fluteRelief;
    gs.fluteArch     = primaryArch * channelAtten;
    gs.flutePhase    = flutePhase;
    gs.secondaryArch = secondaryArch;
    gs.geo           = geo;
    return gs;
}

static inline float computeSolarShadow(
    float2 pt,
    float baseHeight,
    SolarLightingState solar,
    constant KSSceneUniforms &uniforms
) {
    if (uniforms.solar_enabled == 0u || solar.shadowSoftness <= 0.001f) {
        return 1.0f;
    }
    const float2 horizDir = normalize(solar.keyDir.xy + float2(1e-5f));
    const float tanElev = max(solar.keyDir.z / max(length(solar.keyDir.xy), 0.08f), 0.14f);

    float shadow = 1.0f;
    const float stepDists[4] = { 0.030f, 0.080f, 0.155f, 0.250f };
    for (int idx = 0; idx < 4; ++idx) {
        const float dist = stepDists[idx];
        const GlassSample occ = evaluateSurface(pt + horizDir * dist, uniforms);
        const float rayH = baseHeight + dist * tanElev * 0.44f;
        const float excess = occ.height - rayH;
        if (excess > 0.0f) {
            const float penumbra = clamp(1.0f - (excess * 12.0f) / (0.22f + dist * 2.4f), 0.22f, 1.0f);
            shadow = min(shadow, penumbra);
        }
    }
    return mix(1.0f, shadow, solar.shadowSoftness * 0.84f);
}

static inline float ggxDistribution(float ndoth, float roughness) {
    const float alpha = roughness * roughness;
    const float a2 = alpha * alpha;
    const float denom = (ndoth * ndoth) * (a2 - 1.0f) + 1.0f;
    return a2 / (3.14159265f * denom * denom + 1e-6f);
}

static inline float3 softShoulderToneMap(float3 col) {
    /* Hue-preserving Reinhard-shoulder curve so separated pigment zones never desaturate or muddy */
    const float peak = max(col.r, max(col.g, col.b));
    if (peak <= 1e-5f) {
        return float3(0.0f);
    }
    const float mappedPeak = (peak * (1.0f + peak * 0.18f)) / (1.0f + peak);
    return col * (mappedPeak / peak);
}

static inline float3 linearToSRGB(float3 col) {
    const float3 lo = col * 12.92f;
    const float3 hi = 1.055f * pow(max(col, 0.0f), float3(1.0f / 2.4f)) - 0.055f;
    return select(hi, lo, col <= 0.0031308f);
}

/* -------------------------------------------------------------------------- */
/* Crisp Pigment Zone Separation Backdrop (Zero Cross-Channel Muddying)       */
/* -------------------------------------------------------------------------- */

static inline float3 evaluateRefractedBackdrop(
    GlassSample samp,
    HarmonyPalette harmony,
    constant KSSceneUniforms &uniforms
) {
    const float3 oledAbyss = float3(0.0004f, 0.0005f, 0.0006f);
    const uint count = clamp(uniforms.active_color_count, 1u, 4u);
    const float sep = clamp(uniforms.color_separation, 0.0f, 1.0f);
    const float edgeSoft = mix(0.22f, 0.014f, sep);

    /* Combine macro architectural/geological elevation with subtle facet offset */
    const float facetShift = (samp.fluteArch - 0.5f) * mix(0.18f, 0.06f, sep)
                           + (samp.secondaryArch - 0.5f) * 0.05f;
    const float zCoord = clamp(
        samp.geo.elevation * 0.86f + samp.geo.strataTone * 0.14f + facetShift,
        0.0f,
        1.0f
    );

    float3 pigment;
    if (count == 1u) {
        pigment = mix(harmony.zonePrimary * 0.45f, harmony.zonePrimary, smoothstep(0.15f, 0.85f, zCoord));
    } else if (count == 2u) {
        const float t12 = smoothstep(0.56f - edgeSoft, 0.56f + edgeSoft, zCoord);
        pigment = mix(harmony.zonePrimary, harmony.zoneSecondary, t12);
    } else if (count == 3u) {
        const float t12 = smoothstep(0.50f - edgeSoft, 0.50f + edgeSoft, zCoord);
        const float t23 = smoothstep(0.78f - edgeSoft, 0.78f + edgeSoft, zCoord);
        pigment = mix(harmony.zonePrimary, harmony.zoneSecondary, t12);
        pigment = mix(pigment, harmony.zoneAccent, t23);
    } else {
        const float t01 = smoothstep(0.28f - edgeSoft, 0.28f + edgeSoft, zCoord);
        const float t12 = smoothstep(0.56f - edgeSoft, 0.56f + edgeSoft, zCoord);
        const float t23 = smoothstep(0.80f - edgeSoft, 0.80f + edgeSoft, zCoord);
        pigment = mix(harmony.zoneShelf, harmony.zonePrimary, t01);
        pigment = mix(pigment, harmony.zoneSecondary, t12);
        pigment = mix(pigment, harmony.zoneAccent, t23);
    }

    /* Deep negative-space Ma basins settle cleanly to obsidian without tinting surrounding pigments */
    return mix(pigment, oledAbyss, samp.geo.basinMask * uniforms.flute_terrain_blend * 0.94f);
}

static inline float3 sampleOpticalEnvironment(
    float3 dir,
    HarmonyPalette harmony,
    SolarLightingState solar
) {
    const float3 dn = normalize(dir);
    float3 col = float3(0.001f, 0.0012f, 0.0015f);

    const float zenith = pow(clamp(dn.z * 0.5f + 0.5f, 0.0f, 1.0f), 3.4f);
    col += solar.skyZenithTint * zenith;

    const float keyAlign = clamp(dot(dn, solar.keyDir), 0.0f, 1.0f);
    col += solar.keyTint * 0.36f * pow(keyAlign, 10.0f);
    col += solar.keyTint * 0.78f * pow(keyAlign, 44.0f);

    const float rimAlign = clamp(dot(dn, solar.rimDir), 0.0f, 1.0f);
    col += harmony.zoneAccent * 0.22f * pow(rimAlign, 14.0f);
    return col;
}

static inline float3 renderOpticalSample(
    float2 uv,
    HarmonyPalette harmony,
    SolarLightingState solar,
    constant KSSceneUniforms &uniforms
) {
    const float2 res = uniforms.resolution;
    const float2 pt = toSceneCoords(uv, res);
    const float minDim = max(min(res.x, res.y), 64.0f);
    const float eps = 1.30f / minDim;

    const GlassSample cur = evaluateSurface(pt, uniforms);
    const GlassSample cL  = evaluateSurface(pt - float2(eps, 0.0f), uniforms);
    const GlassSample cR  = evaluateSurface(pt + float2(eps, 0.0f), uniforms);
    const GlassSample cD  = evaluateSurface(pt - float2(0.0f, eps), uniforms);
    const GlassSample cU  = evaluateSurface(pt + float2(0.0f, eps), uniforms);

    const float2 grad = float2(cR.height - cL.height, cU.height - cD.height) / (2.0f * eps);
    const float steepness = length(grad);
    const float3 norm = normalize(float3(-grad.x * 1.16f, -grad.y * 1.16f, 1.0f));

    const float laplacian = ((cL.height + cR.height + cD.height + cU.height) * 0.25f - cur.height)
                          / (eps * eps);

    const float presence = 1.0f - cur.geo.basinMask * uniforms.flute_terrain_blend * 0.90f;
    const float troughFactor = smoothstep(0.02f, 0.52f, cur.fluteArch);
    const float grooveShade = mix(0.20f, 1.04f, troughFactor)
                            * exp(-max(laplacian, 0.0f) * 0.005f)
                            * exp(-steepness * 0.10f);
    const float crystalRelief = mix(0.05f, grooveShade, presence);

    const float solarShadow = computeSolarShadow(pt, cur.height, solar, uniforms);

    const float ridgeCrown = smoothstep(0.56f, 0.99f, cur.fluteArch) * smoothstep(-0.1f, 4.0f, -laplacian);
    const float terraceCrown = cur.geo.ridgeRim * uniforms.flute_terrain_blend;
    const float topEdgeMask = clamp(ridgeCrown * 1.05f + terraceCrown * 0.85f, 0.0f, 1.0f);

    const float2 screenOffset = (uv * 2.0f - 1.0f) * float2(res.x / minDim, res.y / minDim);
    const float3 viewDir = normalize(float3(-screenOffset * 0.12f, 1.0f));
    const float ndotv = clamp(dot(norm, viewDir), 0.0f, 1.0f);

    /* Low-iron clear optical glass refraction slicing cleanly across separated pigment zones */
    const float refScale = uniforms.refraction_strength;
    const float2 sunBias = (uniforms.solar_enabled != 0u) ? (solar.keyDir.xy * 0.016f * refScale) : float2(0.0f);
    const float3 trR = refract(-viewDir, norm, 1.0f / (1.0f + 0.48f * max(refScale, 0.05f)));
    const float3 trG = refract(-viewDir, norm, 1.0f / (1.0f + 0.51f * max(refScale, 0.05f)));
    const float3 trB = refract(-viewDir, norm, 1.0f / (1.0f + 0.54f * max(refScale, 0.05f)));

    const float glassDepth = (0.075f + cur.fluteArch * 0.055f + terraceCrown * 0.020f)
                           * refScale * (0.15f + 0.85f * presence);
    const float2 pR = pt + trR.xy * glassDepth * 1.05f - sunBias;
    const float2 pG = pt + trG.xy * glassDepth - sunBias * 0.92f;
    const float2 pB = pt + trB.xy * glassDepth * 0.95f - sunBias * 0.84f;

    const GlassSample subR = evaluateSurface(pR, uniforms);
    const GlassSample subG = evaluateSurface(pG, uniforms);
    const GlassSample subB = evaluateSurface(pB, uniforms);

    float3 refractedSub;
    refractedSub.r = evaluateRefractedBackdrop(subR, harmony, uniforms).r;
    refractedSub.g = evaluateRefractedBackdrop(subG, harmony, uniforms).g;
    refractedSub.b = evaluateRefractedBackdrop(subB, harmony, uniforms).b;

    /* Neutral water-clear crystal transmission preserves 100% pure pigment separation */
    const float3 clearGlass = refractedSub * crystalRelief * mix(0.42f, 1.0f, solarShadow);

    const float3 refl = reflect(-viewDir, norm);
    const float f0 = 0.042f * presence;
    const float fresnel = f0 + (1.0f - f0) * pow(1.0f - ndotv, 4.6f) * presence;
    const float3 envReflect = sampleOpticalEnvironment(refl, harmony, solar);

    const float3 lKey = solar.keyDir;
    const float3 hKey = normalize(lKey + viewDir);
    const float ndotlKey = clamp(dot(norm, lKey), 0.0f, 1.0f);
    const float ndothKey = clamp(dot(norm, hKey), 0.0f, 1.0f);

    const float specSharp = min(ggxDistribution(ndothKey, 0.068f) * 0.095f, 0.85f);
    const float specSatin = ggxDistribution(ndothKey, 0.20f) * 0.11f;
    const float specGate = (0.03f + 0.97f * topEdgeMask)
                         * uniforms.specular_intensity
                         * solarShadow
                         * (presence * 0.88f + terraceCrown * 0.80f);

    const float3 keyHighlight = (solar.keyTint * specSharp + harmony.zoneAccent * specSatin)
                              * ndotlKey * specGate;

    const float3 lRim = solar.rimDir;
    const float3 hRim = normalize(lRim + viewDir);
    const float ndotlRim = clamp(dot(norm, lRim), 0.0f, 1.0f);
    const float ndothRim = clamp(dot(norm, hRim), 0.0f, 1.0f);
    const float specRim = min(ggxDistribution(ndothRim, 0.16f) * 0.070f, 0.42f);
    const float3 counterRim = harmony.zoneAccent * specRim * ndotlRim * presence * uniforms.specular_intensity;

    float3 color = mix(clearGlass, envReflect * (0.45f + 0.55f * topEdgeMask), fresnel * 0.65f)
                 + keyHighlight
                 + counterRim;

    color *= (1.0f - cur.geo.basinMask * uniforms.flute_terrain_blend * 0.88f);

    const float2 vigCoord = uv * 2.0f - 1.0f;
    const float vigRaw = 1.0f - dot(vigCoord * float2(0.42f, 0.46f), vigCoord * float2(0.42f, 0.46f));
    const float vig = smoothstep(0.0f, 1.0f, clamp(vigRaw, 0.0f, 1.0f));
    color *= (0.42f + 0.58f * vig);

    const float lum = dot(color, float3(0.2126f, 0.7152f, 0.0722f));
    const float oledToe = smoothstep(0.0008f, 0.006f, lum);
    color *= oledToe;

    color *= solar.exposureScale;
    color = softShoulderToneMap(color);
    return linearToSRGB(clamp(color, 0.0f, 1.0f));
}

fragment float4 zenFragment(
    VertexOut inFrag [[stage_in]],
    constant KSSceneUniforms &uniforms [[buffer(KS_BUFFER_INDEX_UNIFORMS)]]
) {
    const float2 invRes = 1.0f / max(uniforms.resolution, float2(1.0f));
    const HarmonyPalette harmony = resolveHarmonyPalette(uniforms);
    const SolarLightingState solar = evaluateSolarState(harmony, uniforms);
    float3 accum = float3(0.0f);

    if (uniforms.samples <= 1u) {
        accum = renderOpticalSample(inFrag.uv, harmony, solar, uniforms);
    } else if (uniforms.samples == 2u) {
        const float2 offsets[2] = {
            float2(-0.25f, -0.25f),
            float2( 0.25f,  0.25f)
        };
        for (uint idx = 0u; idx < 2u; ++idx) {
            accum += renderOpticalSample(inFrag.uv + offsets[idx] * invRes, harmony, solar, uniforms);
        }
        accum *= 0.5f;
    } else {
        const float2 offsets[4] = {
            float2(-0.125f, -0.375f),
            float2( 0.375f, -0.125f),
            float2(-0.375f,  0.125f),
            float2( 0.125f,  0.375f)
        };
        for (uint idx = 0u; idx < 4u; ++idx) {
            accum += renderOpticalSample(inFrag.uv + offsets[idx] * invRes, harmony, solar, uniforms);
        }
        accum *= 0.25f;
    }

    return float4(accum, 1.0f);
}
"""#
}
