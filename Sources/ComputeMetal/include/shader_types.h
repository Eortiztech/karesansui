#ifndef SHADER_TYPES_H
#define SHADER_TYPES_H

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

#endif /* SHADER_TYPES_H */
