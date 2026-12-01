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

/// Six two-pass domain-warped procedural geological landscape biomes.
typedef enum KSGeologyBiome {
    KS_BIOME_VOLCANIC_BASALT    = 0, /* Sharp terraced obsidian ridges & caldera fissures  */
    KS_BIOME_AEOLIAN_DUNES      = 1, /* Asymmetric wind-sculpted desert crests & slopes    */
    KS_BIOME_KARST_TERRACES     = 2, /* Stepped travertine pools & smooth contour ledges   */
    KS_BIOME_GLACIAL_FJORD      = 3, /* Fractured Voronoi ice plates & abyssal channels    */
    KS_BIOME_SEDIMENTARY_STRATA = 4, /* Tectonically folded fault & canyon strata layers   */
    KS_BIOME_COASTAL_TIDE_FLATS = 5  /* Minimalist Karesansui tidal sandbars & Ma channels */
} KSGeologyBiome;

/// Curated ambient modal scales for generative tape-loop harmonies.
typedef enum KSThemeId {
    KS_THEME_MIXOLYDIAN = 0,
    KS_THEME_LYDIAN     = 1,
    KS_THEME_HIRAJOSHI  = 2,
    KS_THEME_DORIAN     = 3
} KSThemeId;

/// 176-byte (11 * 16, 16-byte-aligned) Optical Pattern, Geological Terrain, Pigment Harmony & Solar block.
typedef struct __attribute__((aligned(16))) KSSceneUniforms {
    simd_float4 color1;             /* 16B (0..16)   Dominant pigment atmospheric base (65-75%) */
    simd_float4 color2;             /* 16B (16..32)  Secondary pigment refracted wave (20-30%)  */
    simd_float4 color3;             /* 16B (32..48)  Restrained pigment specular glint (5-10%)  */
    simd_float4 color4;             /* 16B (48..64)  Abyssal pigment shadow undertone           */
    simd_float2 resolution;         /* 8B  (64..72)  Render target dimensions (px)              */
    simd_float2 terrain_offset;     /* 8B  (72..80)  Seed-derived geological vista offset       */
    float seed_phase;               /* 4B  (80..84)  Optical pattern seed phase                 */
    float geology_seed;             /* 4B  (84..88)  Independent geological seed phase          */
    float flute_frequency;          /* 4B  (88..92)  Optical rib spatial frequency              */
    float flute_depth;              /* 4B  (92..96)  Optical flute relief amplitude             */
    float refraction_strength;      /* 4B  (96..100) Snell chromatic refraction scale           */
    float specular_intensity;       /* 4B  (100..104) GGX ridge & terrace specular scale        */
    float rotation_radians;         /* 4B  (104..108) Optical flute orientation (radians)       */
    float terrain_scale;            /* 4B  (108..112) Geological spatial frequency              */
    float domain_warp;              /* 4B  (112..116) Two-pass tectonic warp turbulence         */
    float strata_terracing;         /* 4B  (116..120) Contour step terracing [0..1]             */
    float erosion_smoothness;       /* 4B  (120..124) Hydraulic/aeolian ridge smoothing         */
    float flute_terrain_blend;      /* 4B  (124..128) Flute-to-terrain deflection & mask        */
    float strata_angle_radians;     /* 4B  (128..132) Geological fault / wind orientation       */
    float elevation_contrast;       /* 4B  (132..136) Relief height & basin shadow contrast     */
    uint32_t optical_pattern;       /* 4B  (136..140) KSOpticalPattern (0..5)                   */
    uint32_t geology_biome;         /* 4B  (140..144) KSGeologyBiome (0..5)                     */
    uint32_t active_color_count;    /* 4B  (144..148) Clamped [1..4] pigment harmony channels   */
    uint32_t samples;               /* 4B  (148..152) 1, 2, or 4 RGSS samples                   */
    uint32_t solar_enabled;         /* 4B  (152..156) 0=static light, 1=24h solar trajectory    */
    float solar_altitude;           /* 4B  (156..160) Degrees [-30..+75]                        */
    float solar_azimuth;            /* 4B  (160..164) Degrees [0..360] clockwise from North     */
    float solar_warmth;             /* 4B  (164..168) [0..1] color-temperature warmth           */
    float note_pulse;               /* 4B  (168..172) [0..1] gentle melodic note shimmer        */
    float pattern_blend;            /* 4B  (172..176) [0..1] secondary optical weave blend      */
} KSSceneUniforms;

ZEN_STATIC_ASSERT(sizeof(KSSceneUniforms) == 176, "KSSceneUniforms must be an exact 176 bytes");
ZEN_STATIC_ASSERT(__alignof__(KSSceneUniforms) == 16, "KSSceneUniforms must be 16-byte aligned");


using namespace metal;

struct VertexOut {
    float4 position [[position]];
    float2 uv;
};

struct HarmonyPalette {
    float3 dominantBase;   /* 65-75% atmospheric glass & plateau midtone */
    float3 refractedWave;  /* 20-30% secondary refracted stratum & caustic */
    float3 specularAccent; /* 5-10% restrained ridge & terrace glint */
    float3 shadowTint;     /* subtle abyssal trough & fissure undertone */
};

struct GeologySample {
    float elevation;       /* Normalized [0..1] sculpted topographic height */
    float basinMask;       /* 1.0 inside deep negative-space shadow channels (Ma) */
    float ridgeRim;        /* Contour ledge / crest rim accent mask */
    float strataTone;      /* Secondary geological band / crystalline facet tone */
};

struct GlassSample {
    float height;          /* Combined geological + bent optical flute height */
    float fluteArch;       /* Primary optical rib arch [0..1] */
    float flutePhase;      /* Continuous optical phase for caustic dispersion */
    float secondaryArch;   /* Secondary cross-reed / moire / bevel modulation */
    GeologySample geo;
};

struct SolarLightingState {
    float3 keyDir;
    float3 rimDir;
    float3 keyTint;
    float3 skyZenithTint;
    float  exposureScale;
    float  absorptionRelief;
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

/* Voronoi F2 - F1 polygonal plate fracture distance (straight crystalline channels, zero rings) */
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

/* Divergence-free 2D curl vector field from scalar stream potential psi */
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
    const float edge = mix(0.08f, 0.46f, clamp(softness, 0.0f, 1.0f));
    return (base + smoothstep(0.5f - edge, 0.5f + edge, fr)) / steps;
}

static inline float smoothFluteArch(float phase) {
    const float uVal = 0.5f + 0.5f * cos(phase);
    const float kVal = 0.036f;
    return (sqrt(uVal + kVal) - sqrt(kVal)) / (sqrt(1.0f + kVal) - sqrt(kVal));
}

/* -------------------------------------------------------------------------- */
/* Proportional Pigment Proportional Color Hierarchy & 24-Hour Solar Trajectory         */
/* -------------------------------------------------------------------------- */

static inline HarmonyPalette resolveHarmonyPalette(constant KSSceneUniforms &uniforms) {
    const float3 c1 = max(uniforms.color1.xyz, float3(0.002f));
    const float3 c2 = max(uniforms.color2.xyz, float3(0.002f));
    const float3 c3 = max(uniforms.color3.xyz, float3(0.002f));
    const float3 c4 = max(uniforms.color4.xyz, float3(0.001f));
    const uint count = clamp(uniforms.active_color_count, 1u, 4u);

    HarmonyPalette wp;
    if (count == 1u) {
        wp.dominantBase   = c1;
        wp.refractedWave  = mix(c1 * 1.26f, float3(0.84f), 0.12f);
        wp.specularAccent = mix(c1, float3(1.0f), 0.54f);
        wp.shadowTint     = c1 * 0.12f;
    } else if (count == 2u) {
        wp.dominantBase   = c1;
        wp.refractedWave  = c2;
        wp.specularAccent = mix(c2, float3(1.0f), 0.30f);
        wp.shadowTint     = mix(c1, c2, 0.20f) * 0.14f;
    } else if (count == 3u) {
        wp.dominantBase   = c1;
        wp.refractedWave  = c2;
        wp.specularAccent = c3;
        wp.shadowTint     = mix(c1, c2, 0.24f) * 0.16f;
    } else {
        wp.dominantBase   = c1;
        wp.refractedWave  = c2;
        wp.specularAccent = c3;
        wp.shadowTint     = c4 * 0.34f;
    }
    return wp;
}

static inline SolarLightingState evaluateSolarState(
    HarmonyPalette harmony,
    constant KSSceneUniforms &uniforms
) {
    SolarLightingState st;
    const float3 accentGlint = mix(harmony.specularAccent, float3(1.0f), 0.26f);

    if (uniforms.solar_enabled == 0u) {
        st.keyDir           = normalize(float3(-0.62f, 0.58f, 0.53f));
        st.rimDir           = normalize(float3( 0.70f, -0.44f, 0.56f));
        st.keyTint          = accentGlint;
        st.skyZenithTint    = mix(float3(0.012f, 0.014f, 0.018f), harmony.dominantBase * 0.10f, 0.58f);
        st.exposureScale    = 1.28f;
        st.absorptionRelief = 1.0f;
        st.shadowSoftness   = 0.0f;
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

    const float3 nightMoon   = float3(0.32f, 0.42f, 0.66f);
    const float3 blueHour    = float3(0.38f, 0.52f, 0.88f);
    const float3 goldenAmber = mix(float3(0.88f, 0.56f, 0.24f), float3(1.00f, 0.62f, 0.20f), warmth);
    const float3 solarNoon   = mix(float3(0.94f, 0.97f, 0.95f), float3(1.00f, 0.92f, 0.78f), warmth * 0.35f);

    const float tBlue   = smoothstep(-16.0f, -3.0f, altDeg);
    const float tGolden = smoothstep(-2.0f, 8.0f, altDeg);
    const float tNoon   = smoothstep(18.0f, 52.0f, altDeg);

    float3 solarColor = mix(nightMoon, blueHour, tBlue);
    solarColor = mix(solarColor, goldenAmber, tGolden);
    solarColor = mix(solarColor, solarNoon, tNoon);
    st.keyTint = mix(accentGlint, solarColor, 0.62f);

    const float3 nightSky = float3(0.002f, 0.004f, 0.008f);
    const float3 duskSky  = float3(0.010f, 0.016f, 0.032f);
    const float3 warmSky  = float3(0.032f, 0.021f, 0.012f);
    const float3 noonSky  = mix(float3(0.022f, 0.030f, 0.030f), harmony.dominantBase * 0.14f, 0.52f);
    float3 zenith = mix(nightSky, duskSky, tBlue);
    zenith = mix(zenith, warmSky, tGolden);
    zenith = mix(zenith, noonSky, tNoon);
    st.skyZenithTint = zenith;

    st.exposureScale    = mix(0.48f, 1.48f, smoothstep(-18.0f, 48.0f, altDeg));
    st.absorptionRelief = mix(1.20f, 0.78f, smoothstep(5.0f, 62.0f, altDeg));
    st.shadowSoftness   = smoothstep(-4.0f, 4.0f, altDeg);
    return st;
}

/* -------------------------------------------------------------------------- */
/* Two-Pass Domain-Warped Geological Landscape Engine (6 Sculptural Biomes)   */
/* -------------------------------------------------------------------------- */

static inline GeologySample getGeologicalHeight(float2 pt, constant KSSceneUniforms &uniforms) {
    const float erosion = clamp(uniforms.erosion_smoothness, 0.0f, 1.0f);
    const float warpAmt = uniforms.domain_warp;
    const float terraceAmt = clamp(uniforms.strata_terracing, 0.0f, 1.0f);
    const float gSeed = uniforms.geology_seed;

    const float2 oriented = rot2(uniforms.strata_angle_radians) * pt;
    const float2 sp = oriented * uniforms.terrain_scale + uniforms.terrain_offset;

    /* Pass 1 & Pass 2 Tectonic Domain Warping: f(sp + warp * r(q(sp))) */
    const float2 qWarp = float2(
        fbm2(sp + float2(gSeed * 0.13f, gSeed * 0.29f), erosion * 0.6f),
        fbm2(sp + float2(5.2f + gSeed * 0.19f, 1.3f), erosion * 0.6f)
    ) - 0.5f;

    const float2 rWarp = float2(
        fbm2(sp + 2.35f * qWarp + float2(1.7f, 9.2f + gSeed * 0.11f), erosion),
        fbm2(sp + 2.35f * qWarp + float2(8.3f, 2.8f), erosion)
    ) - 0.5f;

    const float2 wp = sp + warpAmt * 0.72f * rWarp;
    const uint biome = uniforms.geology_biome;

    float rawElev = 0.5f;
    float strataTone = 0.5f;

    if (biome == (uint)KS_BIOME_VOLCANIC_BASALT) {
        /* 0: Sharp terraced obsidian ridges & deep caldera fissures */
        const float ridges = ridgedMultifractal2(wp * 1.18f, erosion * 0.45f);
        const float macroCaldera = fbm2(wp * 0.52f + float2(3.1f, 7.4f), 0.75f);
        rawElev = clamp(ridges * 0.76f + macroCaldera * 0.34f - 0.08f, 0.0f, 1.0f);
        rawElev = mix(rawElev, smoothTerrace(rawElev, 5.0f, erosion * 0.5f), 0.42f + 0.45f * terraceAmt);
        strataTone = smoothstep(0.35f, 0.85f, ridges);
    } else if (biome == (uint)KS_BIOME_AEOLIAN_DUNES) {
        /* 1: Asymmetric wind-sculpted desert crests with silky leeward shadow slopes */
        const float drift = (fbm2(wp * 0.58f, 0.80f) - 0.5f) * (1.2f + warpAmt * 0.8f);
        const float dunePhase = (sp.y * 1.85f + drift + 0.25f * sin(sp.x * 1.10f));
        const float cyc = fract(dunePhase);
        /* Asymmetric Barchan profile: slow windward climb (0..0.74), crisp slip-face drop (0.74..1) */
        const float windward = smoothstep(0.0f, 0.74f, cyc);
        const float slipFace = 1.0f - smoothstep(0.74f, 1.0f, cyc);
        const float duneCrest = windward * slipFace / 0.74f;
        const float macroSwell = fbm2(wp * 0.40f, 0.85f);
        rawElev = clamp(duneCrest * 0.72f + macroSwell * 0.32f, 0.0f, 1.0f);
        strataTone = smoothstep(0.55f, 0.96f, duneCrest);
    } else if (biome == (uint)KS_BIOME_KARST_TERRACES) {
        /* 2: Stepped travertine pools and smooth eroded contour ledges */
        const float baseKarst = fbm2(wp * 0.92f, 0.45f + 0.45f * erosion);
        const float poolSteps = 5.0f + floor(terraceAmt * 4.0f);
        const float terraced = smoothTerrace(baseKarst, poolSteps, 0.18f + 0.55f * erosion);
        rawElev = mix(baseKarst, terraced, 0.72f + 0.25f * terraceAmt);
        strataTone = fract(baseKarst * poolSteps);
    } else if (biome == (uint)KS_BIOME_GLACIAL_FJORD) {
        /* 3: Fractured Voronoi crystalline plates separated by dark abyssal channels */
        const float2 vor = voronoiPlates(wp * 1.45f);
        const float channelMask = smoothstep(0.03f, mix(0.16f, 0.34f, erosion), vor.x);
        const float plateTilt = fbm2(wp * 0.75f, 0.75f) * 0.28f + vor.y * 0.24f;
        rawElev = channelMask * (0.58f + plateTilt);
        strataTone = vor.y;
    } else if (biome == (uint)KS_BIOME_SEDIMENTARY_STRATA) {
        /* 4: Sweeping geological fault layers warped by tectonic folding */
        const float fold = fbm2(wp * 0.68f, 0.55f + 0.35f * erosion) * 1.65f;
        const float faultCoord = sp.y * 2.15f + fold * (0.85f + 0.75f * warpAmt);
        const float bandA = 0.5f + 0.5f * sin(faultCoord * 3.14159265f);
        const float bandB = 0.5f + 0.5f * cos(faultCoord * 6.2831853f + wp.x * 1.4f);
        rawElev = clamp(0.54f * bandA + 0.24f * bandB + 0.26f * (fold * 0.5f), 0.0f, 1.0f);
        strataTone = bandB;
    } else {
        /* 5: Coastal Tide Flats (Karesansui Drift) — ultra-minimalist sandbars & Ma channels */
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

    /* Apply sculptural elevation contrast & quiet #000000 negative-space basin threshold */
    const float contrasted = clamp((rawElev - 0.46f) * uniforms.elevation_contrast + 0.48f, 0.0f, 1.0f);
    const float basinMask = 1.0f - smoothstep(0.14f, 0.42f, contrasted);
    const float rimDiff = (contrasted - 0.36f) * 8.5f;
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

    /* Topographic refraction bends the glass flutes smoothly over geological contours */
    const float terrainBend = (geoSlope.x * 0.065f + geoSlope.y * 0.045f + (geo.elevation - 0.5f) * 0.22f)
                            * geoBlend;

    float primaryArch = 0.5f;
    float secondaryArch = 0.5f;
    float flutePhase = 0.0f;

    if (pat == (uint)KS_PATTERN_LINEAR_FLUTES) {
        /* 0: Architectural Linear Flutes */
        flutePhase = (rotPt.x + terrainBend) * freq;
        primaryArch = smoothFluteArch(flutePhase);
        secondaryArch = 0.5f + 0.5f * cos(flutePhase * 2.0f);
        if (patBlend > 0.01f) {
            const float subHarm = smoothFluteArch(flutePhase * 0.5f + uniforms.seed_phase * 0.2f);
            primaryArch = mix(primaryArch, 0.65f * primaryArch + 0.35f * subHarm, patBlend);
        }
    } else if (pat == (uint)KS_PATTERN_CROSS_REEDED) {
        /* 1: Cross-Reeded Prismatic Glass (orthogonal woven diamond flutes) */
        const float phaseX = (rotPt.x + terrainBend) * freq;
        const float phaseY = (rotPt.y - terrainBend * 0.75f) * (freq * (0.68f + 0.32f * patBlend));
        const float archX = smoothFluteArch(phaseX);
        const float archY = smoothFluteArch(phaseY);
        flutePhase = phaseX + phaseY * 0.5f;
        primaryArch = clamp(0.54f * archX + 0.46f * archY + 0.18f * archX * archY - 0.08f, 0.0f, 1.0f);
        secondaryArch = archY;
    } else if (pat == (uint)KS_PATTERN_WAVE_MOIRE) {
        /* 2: Wave-Interference Moiré (dual phase-shifted angled sine silk gratings) */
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
        /* 3: Herringbone / Chevron Architectural Pleats */
        const float panelPitch = 2.6f + 2.4f * patBlend;
        const float zigCoord = rotPt.y * panelPitch;
        const float zigTri = 1.0f - 4.0f * abs(fract(zigCoord) - 0.5f);
        /* Smooth chevron apex so glass fold normals stay crisp & anti-aliased */
        const float smoothZig = tanh(zigTri * 3.4f) / tanh(3.4f);
        flutePhase = (rotPt.x + smoothZig * 0.16f + terrainBend) * freq;
        primaryArch = smoothFluteArch(flutePhase);
        secondaryArch = 0.5f + 0.5f * smoothZig;
    } else if (pat == (uint)KS_PATTERN_CURL_STREAMLINES) {
        /* 4: Organic Streamlines (Divergence-Free 2D Curl — zero closed circles) */
        const float2 curlVec = curlField2(rotPt * (0.85f + 0.55f * patBlend), uniforms.seed_phase);
        const float laminarAdvect = rotPt.x + 0.24f * curlVec.x + 0.14f * curlVec.y + terrainBend * 1.15f;
        flutePhase = laminarAdvect * freq;
        primaryArch = smoothFluteArch(flutePhase);
        secondaryArch = clamp(0.5f + 0.5f * curlVec.y, 0.0f, 1.0f);
    } else {
        /* 5: Macro Lens Fresnel Bands (wide sweeping asymmetric cylindrical lenses) */
        const float macroFreq = max(freq * (0.16f + 0.10f * patBlend), 5.5f);
        const float sweep = (rotPt.x + 0.09f * sin(rotPt.y * 1.35f) + terrainBend * 1.25f) * macroFreq;
        const float bandCell = fract(sweep / 6.2831853f);
        /* Parabolic cylindrical lens profile with smooth Fresnel step return */
        const float paraLens = 1.0f - pow(bandCell * 2.0f - 1.0f, 2.0f);
        const float stepReturn = smoothstep(0.0f, 0.08f, bandCell) * (1.0f - smoothstep(0.92f, 1.0f, bandCell));
        flutePhase = sweep;
        primaryArch = paraLens * stepReturn;
        secondaryArch = smoothFluteArch(sweep * 3.0f);
    }

    /* Attenuate flute height gracefully inside deep negative-space shadow basins (Ma) */
    const float channelAtten = mix(1.0f, 1.0f - geo.basinMask * 0.86f, geoBlend);
    const float fluteRelief = (primaryArch + 0.055f * secondaryArch * primaryArch)
                            * uniforms.flute_depth * channelAtten;
    const float geoRelief = geo.elevation * (0.048f + 0.068f * geoBlend);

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
    const float stepDists[5] = { 0.026f, 0.064f, 0.118f, 0.190f, 0.285f };
    for (int idx = 0; idx < 5; ++idx) {
        const float dist = stepDists[idx];
        const GlassSample occ = evaluateSurface(pt + horizDir * dist, uniforms);
        const float rayH = baseHeight + dist * tanElev * 0.42f;
        const float excess = occ.height - rayH;
        if (excess > 0.0f) {
            const float penumbra = clamp(1.0f - (excess * 13.5f) / (0.20f + dist * 2.3f), 0.15f, 1.0f);
            shadow = min(shadow, penumbra);
        }
    }
    return mix(1.0f, shadow, solar.shadowSoftness * 0.88f);
}

static inline float ggxDistribution(float ndoth, float roughness) {
    const float alpha = roughness * roughness;
    const float a2 = alpha * alpha;
    const float denom = (ndoth * ndoth) * (a2 - 1.0f) + 1.0f;
    return a2 / (3.14159265f * denom * denom + 1e-6f);
}

static inline float3 acesToneMap(float3 col) {
    return clamp((col * (2.51f * col + 0.03f)) / (col * (2.43f * col + 0.59f) + 0.14f), 0.0f, 1.0f);
}

static inline float3 linearToSRGB(float3 col) {
    const float3 lo = col * 12.92f;
    const float3 hi = 1.055f * pow(max(col, 0.0f), float3(1.0f / 2.4f)) - 0.055f;
    return select(hi, lo, col <= 0.0031308f);
}

/* Proportional Pigment Proportional Geological & Optical Backdrop (70% Base : 24% Stratum : 6% Rim) */
static inline float3 evaluateRefractedBackdrop(
    GlassSample samp,
    HarmonyPalette harmony,
    constant KSSceneUniforms &uniforms
) {
    const float3 oledAbyss = float3(0.0005f, 0.0006f, 0.0007f);
    const float geoElev = samp.geo.elevation;
    const float archBody = smoothstep(0.08f, 0.88f, samp.fluteArch);
    const float geoBlend = uniforms.flute_terrain_blend;

    /* 68-72% Dominant atmospheric base across elevated plateaus & glass flutes */
    const float domWeight = mix(
        0.24f + 0.68f * archBody,
        (0.18f + 0.62f * archBody) * smoothstep(0.18f, 0.86f, geoElev),
        geoBlend
    );
    float3 bed = mix(oledAbyss + harmony.shadowTint * 0.18f, harmony.dominantBase * 0.64f, domWeight);

    /* 22-26% Secondary refracted wave along geological strata ledges & secondary optical crests */
    const float secSignal = pow(clamp(samp.fluteArch, 0.0f, 1.0f), 1.9f) * (0.35f + 0.65f * samp.secondaryArch)
                          + samp.geo.strataTone * 0.34f * geoBlend
                          + samp.geo.ridgeRim * 0.42f * geoBlend;
    bed = mix(bed, harmony.refractedWave * 0.66f, clamp(secSignal * 0.52f, 0.0f, 0.72f));

    /* Deep basins & fissures settle into calm negative-space OLED shadow (Ma) */
    return mix(bed, oledAbyss, samp.geo.basinMask * geoBlend * 0.92f);
}

static inline float3 sampleOpticalEnvironment(
    float3 dir,
    HarmonyPalette harmony,
    SolarLightingState solar
) {
    const float3 dn = normalize(dir);
    float3 col = float3(0.0008f, 0.0010f, 0.0012f);

    const float zenith = pow(clamp(dn.z * 0.5f + 0.5f, 0.0f, 1.0f), 3.6f);
    col += solar.skyZenithTint * zenith;

    const float keyAlign = clamp(dot(dn, solar.keyDir), 0.0f, 1.0f);
    col += solar.keyTint * 0.42f * pow(keyAlign, 9.0f);
    col += solar.keyTint * 0.88f * pow(keyAlign, 42.0f);

    const float rimAlign = clamp(dot(dn, solar.rimDir), 0.0f, 1.0f);
    col += mix(harmony.refractedWave, harmony.specularAccent, 0.50f) * 0.28f * pow(rimAlign, 12.0f);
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
    const float3 norm = normalize(float3(-grad.x * 1.18f, -grad.y * 1.18f, 1.0f));

    const float laplacian = ((cL.height + cR.height + cD.height + cU.height) * 0.25f - cur.height)
                          / (eps * eps);

    const float presence = 1.0f - cur.geo.basinMask * uniforms.flute_terrain_blend * 0.88f;
    const float troughFactor = smoothstep(0.02f, 0.54f, cur.fluteArch);
    const float grooveAO = mix(0.015f, 1.0f, troughFactor)
                         * exp(-max(laplacian, 0.0f) * 0.007f)
                         * exp(-steepness * 0.14f);
    const float creviceAO = mix(0.04f, grooveAO, presence) + cur.geo.ridgeRim * 0.30f * uniforms.flute_terrain_blend;

    const float solarShadow = computeSolarShadow(pt, cur.height, solar, uniforms);

    const float ridgeCrown = smoothstep(0.54f, 0.99f, cur.fluteArch) * smoothstep(-0.1f, 4.0f, -laplacian);
    const float terraceCrown = cur.geo.ridgeRim * uniforms.flute_terrain_blend;
    const float topEdgeMask = clamp(ridgeCrown * 1.08f + terraceCrown * 0.95f, 0.0f, 1.0f);

    const float2 screenOffset = (uv * 2.0f - 1.0f) * float2(res.x / minDim, res.y / minDim);
    const float3 viewDir = normalize(float3(-screenOffset * 0.13f, 1.0f));
    const float ndotv = clamp(dot(norm, viewDir), 0.0f, 1.0f);

    /* Chromatic Snell refraction across the 6 optical glass patterns */
    const float refScale = uniforms.refraction_strength;
    const float2 sunBias = (uniforms.solar_enabled != 0u) ? (solar.keyDir.xy * 0.018f * refScale) : float2(0.0f);
    const float3 trR = refract(-viewDir, norm, 1.0f / (1.0f + 0.45f * max(refScale, 0.05f)));
    const float3 trG = refract(-viewDir, norm, 1.0f / (1.0f + 0.51f * max(refScale, 0.05f)));
    const float3 trB = refract(-viewDir, norm, 1.0f / (1.0f + 0.57f * max(refScale, 0.05f)));

    const float glassDepth = (0.060f + cur.fluteArch * 0.045f + terraceCrown * 0.022f)
                           * refScale * (0.12f + 0.88f * presence);
    const float2 pR = pt + trR.xy * glassDepth * 1.10f - sunBias;
    const float2 pG = pt + trG.xy * glassDepth - sunBias * 0.85f;
    const float2 pB = pt + trB.xy * glassDepth * 0.90f - sunBias * 0.70f;

    const GlassSample subR = evaluateSurface(pR, uniforms);
    const GlassSample subG = evaluateSurface(pG, uniforms);
    const GlassSample subB = evaluateSurface(pB, uniforms);

    float3 refractedSub;
    refractedSub.r = evaluateRefractedBackdrop(subR, harmony, uniforms).r;
    refractedSub.g = evaluateRefractedBackdrop(subG, harmony, uniforms).g;
    refractedSub.b = evaluateRefractedBackdrop(subB, harmony, uniforms).b;

    float3 envRefract;
    envRefract.r = sampleOpticalEnvironment(float3(trR.xy, abs(trR.z)), harmony, solar).r;
    envRefract.g = sampleOpticalEnvironment(float3(trG.xy, abs(trG.z)), harmony, solar).g;
    envRefract.b = sampleOpticalEnvironment(float3(trB.xy, abs(trB.z)), harmony, solar).b;

    const float3 domTint = clamp(harmony.dominantBase, 0.02f, 1.0f);
    const float3 sigma = mix(float3(2.15f), float3(0.95f) + (1.0f - domTint) * 1.75f, 0.74f)
                       * solar.absorptionRelief;
    const float opticalDepth = 0.45f + (1.0f - cur.fluteArch) * 1.50f + steepness * 0.28f;
    const float3 absorption = exp(-opticalDepth * sigma);

    const float3 refractedGlass = (refractedSub * 1.42f + envRefract * 0.40f * presence)
                                * absorption
                                * mix(0.38f, 1.0f, solarShadow);

    const float sunPhaseShift = dot(solar.keyDir.xy, float2(1.4f, 0.8f));
    const float causticBand = pow(clamp(sin(cur.flutePhase - sunPhaseShift) * 0.5f + 0.5f, 0.0f, 1.0f), 4.2f)
                            * cur.fluteArch * presence;
    const float3 internalCaustic = mix(harmony.refractedWave * 0.24f, solar.keyTint * 0.18f, 0.38f)
                                 * (causticBand * 0.66f + terraceCrown * 0.36f)
                                 * solarShadow;

    /* Restrained 5-10% Specular Ridge & Geological Terrace Glints + Ambient Melodic Note Pulse */
    const float3 refl = reflect(-viewDir, norm);
    const float f0 = 0.050f * presence;
    const float fresnel = f0 + (1.0f - f0) * pow(1.0f - ndotv, 4.4f) * presence;
    const float3 envReflect = sampleOpticalEnvironment(refl, harmony, solar);

    const float3 lKey = solar.keyDir;
    const float3 hKey = normalize(lKey + viewDir);
    const float ndotlKey = clamp(dot(norm, lKey), 0.0f, 1.0f);
    const float ndothKey = clamp(dot(norm, hKey), 0.0f, 1.0f);

    const float specSharp = min(ggxDistribution(ndothKey, 0.068f) * 0.098f, 0.88f);
    const float specSatin = ggxDistribution(ndothKey, 0.22f) * 0.14f;
    const float noteGlow  = 1.0f + 0.16f * clamp(uniforms.note_pulse, 0.0f, 1.0f);
    const float specGate = (0.04f + 0.96f * topEdgeMask)
                         * uniforms.specular_intensity
                         * noteGlow
                         * solarShadow
                         * (presence * 0.86f + terraceCrown * 0.85f);

    const float3 accentTint = mix(harmony.specularAccent, solar.keyTint, (uniforms.solar_enabled != 0u) ? 0.55f : 0.25f);
    const float3 keyHighlight = (accentTint * specSharp + mix(harmony.refractedWave, accentTint, 0.65f) * specSatin)
                              * ndotlKey * specGate;

    const float3 lRim = solar.rimDir;
    const float3 hRim = normalize(lRim + viewDir);
    const float ndotlRim = clamp(dot(norm, lRim), 0.0f, 1.0f);
    const float ndothRim = clamp(dot(norm, hRim), 0.0f, 1.0f);
    const float specRim = min(ggxDistribution(ndothRim, 0.16f) * 0.082f, 0.48f);
    const float3 counterRim = mix(harmony.shadowTint * 2.2f, harmony.specularAccent, 0.45f)
                            * specRim * ndotlRim * presence * uniforms.specular_intensity;
    const float3 melodicPulseSheen = harmony.specularAccent
                                   * (0.040f * clamp(uniforms.note_pulse, 0.0f, 1.0f))
                                   * topEdgeMask * presence;

    float3 color = mix(refractedGlass, envReflect * (0.50f + 0.62f * topEdgeMask), fresnel * 0.86f)
                 * clamp(creviceAO + terraceCrown * 0.35f, 0.0f, 1.15f)
                 + internalCaustic
                 + keyHighlight
                 + counterRim
                 + melodicPulseSheen;

    color *= (1.0f - cur.geo.basinMask * uniforms.flute_terrain_blend * 0.84f);

    const float2 vigCoord = uv * 2.0f - 1.0f;
    const float vigRaw = 1.0f - dot(vigCoord * float2(0.50f, 0.56f), vigCoord * float2(0.50f, 0.56f));
    const float vig = smoothstep(0.0f, 1.0f, clamp(vigRaw, 0.0f, 1.0f));
    color *= (0.20f + 0.80f * vig);

    if (res.y > res.x) {
        const float topCalm = smoothstep(0.60f, 0.97f, uv.y);
        color *= mix(1.0f, 0.38f, topCalm);
    }

    const float lum = dot(color, float3(0.2126f, 0.7152f, 0.0722f));
    const float oledToe = smoothstep(0.0014f, 0.011f, lum);
    color *= oledToe;

    color *= solar.exposureScale;
    color = acesToneMap(color);
    color = max(color - 0.0008f, 0.0f) / (1.0f - 0.0008f);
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
