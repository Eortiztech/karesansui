#ifndef KARESANSUI_CORE_H
#define KARESANSUI_CORE_H

#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
#include "shader_types.h"

#ifdef __cplusplus
extern "C" {
#endif

/// Complete deterministic Optical Pattern, Modern/Nature Surface, Pigment Separation & Solar config.
typedef struct ks_garden_config {
    uint64_t seed;
    uint64_t geology_seed;
    uint32_t optical_pattern;      /* KSOpticalPattern (0..5) */
    uint32_t geology_biome;        /* KSGeologyBiome (0..8: 0..5 Nature, 6..8 Modern Original) */
    uint32_t active_color_count;   /* Clamped to [1, 4] active pigment harmony channels */
    float    flute_density;        /* Normalized [0.35, 2.2], 1.0 = ~50 ribs */
    float    flute_depth;          /* Normalized [0.35, 2.0], 1.0 = standard relief */
    float    refraction_strength;  /* Normalized [0.0, 2.2], 1.0 = crown optical glass */
    float    specular_intensity;   /* Normalized [0.0, 2.2], 1.0 = crisp GGX glints */
    float    rotation_degrees;     /* [-180.0, +180.0] optical flute angle */
    float    pattern_blend;        /* [0.0, 1.0] secondary harmonic interference blend */
    float    terrain_scale;        /* [0.35, 2.50] macro surface / geological spatial scale */
    float    domain_warp;          /* [0.0, 2.0] two-pass tectonic domain warp turbulence */
    float    strata_terracing;     /* [0.0, 1.0] contour step terracing */
    float    erosion_smoothness;   /* [0.0, 1.0] ridge smoothing */
    float    flute_terrain_blend;  /* [0.0, 1.0] flute-to-surface deflection & channel mask */
    float    strata_angle_degrees; /* [-180.0, +180.0] architectural plane / fault direction */
    float    elevation_contrast;   /* [0.40, 1.80] relief height & zone contrast */
    float    color_separation;     /* [0.0, 1.0] crispness between distinct pigment zones */
    float    color1_r;             /* sRGB [0, 1] primary pigment zone */
    float    color1_g;
    float    color1_b;
    float    color2_r;             /* sRGB [0, 1] secondary pigment zone */
    float    color2_g;
    float    color2_b;
    float    color3_r;             /* sRGB [0, 1] crest / accent pigment zone */
    float    color3_g;
    float    color3_b;
    float    color4_r;             /* sRGB [0, 1] recessed shelf pigment zone */
    float    color4_g;
    float    color4_b;
    uint32_t samples;              /* 1, 2, or 4 RGSS samples per pixel */
    uint32_t solar_enabled;        /* 0 = static studio key light, 1 = 24-hour dynamic solar arc */
    float    solar_altitude;       /* Degrees [-30.0, +75.0] */
    float    solar_azimuth;        /* Degrees [0.0, 360.0] clockwise from North */
    float    solar_warmth;         /* [0.0, 1.0] color-temperature warmth bias */
} ks_garden_config_t;

/// Computes spherical-astronomy solar altitude ([-30..+75] deg) and azimuth ([0..360] deg).
void ks_compute_solar_angles(
    float latitude_deg,
    float solar_hour,
    float *out_altitude_deg,
    float *out_azimuth_deg
);

/// Deterministically populates a 176-byte 16-byte-aligned KSSceneUniforms block.
void ks_generate_scene(
    const ks_garden_config_t *config,
    float width,
    float height,
    KSSceneUniforms *out_uniforms
);

/// Computes a deterministic 64-bit FNV-1a digest over a KSSceneUniforms block.
uint64_t ks_hash_scene_uniforms(const KSSceneUniforms *uniforms);

#ifdef __cplusplus
}
#endif

#endif /* KARESANSUI_CORE_H */
