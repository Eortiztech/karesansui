#include "karesansui_core.h"

#include <math.h>
#include <string.h>

#define KS_PI 3.14159265358979323846f

static uint64_t ks_splitmix64_scene(uint64_t *state) {
    uint64_t next = (*state += 0x9E3779B97F4A7C15ULL);
    next = (next ^ (next >> 30U)) * 0xBF58476D1CE4E5B9ULL;
    next = (next ^ (next >> 27U)) * 0x94D049BB133111EBULL;
    return next ^ (next >> 31U);
}

static float ks_rand_unit_scene(uint64_t *state) {
    const uint32_t top24 = (uint32_t)(ks_splitmix64_scene(state) >> 40U);
    return (float)top24 * (1.0f / 16777216.0f);
}

static float ks_rand_range_scene(uint64_t *state, float lo, float hi) {
    return lo + (hi - lo) * ks_rand_unit_scene(state);
}

static float ks_clampf_scene(float val, float lo, float hi) {
    if (val < lo) {
        return lo;
    }
    if (val > hi) {
        return hi;
    }
    return val;
}

static float ks_srgb_to_linear(float ch) {
    const float cl = ks_clampf_scene(ch, 0.0f, 1.0f);
    if (cl <= 0.04045f) {
        return cl * (1.0f / 12.92f);
    }
    return powf((cl + 0.055f) * (1.0f / 1.055f), 2.4f);
}

void ks_compute_solar_angles(
    float latitude_deg,
    float solar_hour,
    float *out_altitude_deg,
    float *out_azimuth_deg
) {
    if (out_altitude_deg == NULL || out_azimuth_deg == NULL) {
        return;
    }

    const float lat_clamped = ks_clampf_scene(latitude_deg, -66.0f, 66.0f);
    float wrapped_hour = fmodf(solar_hour, 24.0f);
    if (wrapped_hour < 0.0f) {
        wrapped_hour += 24.0f;
    }

    const float deg_to_rad = KS_PI / 180.0f;
    const float rad_to_deg = 180.0f / KS_PI;
    const float phi   = lat_clamped * deg_to_rad;
    const float delta = 16.5f * deg_to_rad;
    const float hour_angle = (wrapped_hour - 12.0f) * 15.0f * deg_to_rad;

    const float sin_alt = ks_clampf_scene(
        sinf(phi) * sinf(delta) + cosf(phi) * cosf(delta) * cosf(hour_angle),
        -1.0f,
        1.0f
    );
    const float raw_alt_deg = asinf(sin_alt) * rad_to_deg;
    *out_altitude_deg = ks_clampf_scene(raw_alt_deg, -30.0f, 75.0f);

    const float y_az = -sinf(hour_angle) * cosf(delta);
    const float x_az = sinf(delta) * cosf(phi) - cosf(delta) * sinf(phi) * cosf(hour_angle);
    float az_deg = atan2f(y_az, x_az) * rad_to_deg;
    if (az_deg < 0.0f) {
        az_deg += 360.0f;
    }
    *out_azimuth_deg = ks_clampf_scene(az_deg, 0.0f, 360.0f);
}

void ks_generate_scene(
    const ks_garden_config_t *config,
    float width,
    float height,
    KSSceneUniforms *out_uniforms
) {
    if (config == NULL || out_uniforms == NULL) {
        return;
    }

    memset(out_uniforms, 0, sizeof(*out_uniforms));

    const float safe_w = (width > 16.0f) ? width : 1920.0f;
    const float safe_h = (height > 16.0f) ? height : 1080.0f;
    const bool portrait = (safe_h > safe_w);

    uint32_t active_colors = config->active_color_count;
    if (active_colors < 1U) {
        active_colors = 1U;
    } else if (active_colors > 4U) {
        active_colors = 4U;
    }

    const uint32_t pattern = (config->optical_pattern <= 5U) ? config->optical_pattern : 0U;
    const uint32_t biome   = (config->geology_biome <= 8U) ? config->geology_biome : 6U;

    const float density_norm   = ks_clampf_scene(config->flute_density, 0.35f, 2.20f);
    const float depth_norm     = ks_clampf_scene(config->flute_depth, 0.35f, 2.00f);
    const float refract_norm   = ks_clampf_scene(config->refraction_strength, 0.0f, 2.20f);
    const float spec_norm      = ks_clampf_scene(config->specular_intensity, 0.0f, 2.20f);
    const float rot_deg        = ks_clampf_scene(config->rotation_degrees, -180.0f, 180.0f);
    const float pat_blend      = ks_clampf_scene(config->pattern_blend, 0.0f, 1.0f);
    const float terrain_sc     = ks_clampf_scene(config->terrain_scale, 0.35f, 2.50f);
    const float warp_amt       = ks_clampf_scene(config->domain_warp, 0.0f, 2.00f);
    const float terrace_amt    = ks_clampf_scene(config->strata_terracing, 0.0f, 1.0f);
    const float erosion_amt    = ks_clampf_scene(config->erosion_smoothness, 0.0f, 1.0f);
    const float blend_amt      = ks_clampf_scene(config->flute_terrain_blend, 0.0f, 1.0f);
    const float strata_deg     = ks_clampf_scene(config->strata_angle_degrees, -180.0f, 180.0f);
    const float elev_contrast  = ks_clampf_scene(config->elevation_contrast, 0.40f, 1.80f);
    const float col_separation = ks_clampf_scene(config->color_separation, 0.0f, 1.0f);
    const uint32_t samples     = (config->samples >= 4U) ? 4U : ((config->samples == 2U) ? 2U : 1U);

    uint64_t opt_rng = config->seed ^ 0x4B41524553414E53ULL;
    const float seed_phase = ks_rand_range_scene(&opt_rng, 0.5f, 97.5f);

    const uint64_t raw_geo_seed = (config->geology_seed != 0ULL) ? config->geology_seed : config->seed;
    uint64_t geo_rng = raw_geo_seed ^ 0x47454F4C4F475931ULL;
    const float geo_phase = ks_rand_range_scene(&geo_rng, 1.0f, 143.0f);
    const float vista_x   = ks_rand_range_scene(&geo_rng, -6.5f, 6.5f);
    const float vista_y   = ks_rand_range_scene(&geo_rng, -6.5f, 6.5f);

    out_uniforms->color1 = simd_make_float4(
        ks_srgb_to_linear(config->color1_r),
        ks_srgb_to_linear(config->color1_g),
        ks_srgb_to_linear(config->color1_b),
        1.0f
    );
    out_uniforms->color2 = simd_make_float4(
        ks_srgb_to_linear(config->color2_r),
        ks_srgb_to_linear(config->color2_g),
        ks_srgb_to_linear(config->color2_b),
        1.0f
    );
    out_uniforms->color3 = simd_make_float4(
        ks_srgb_to_linear(config->color3_r),
        ks_srgb_to_linear(config->color3_g),
        ks_srgb_to_linear(config->color3_b),
        1.0f
    );
    out_uniforms->color4 = simd_make_float4(
        ks_srgb_to_linear(config->color4_r),
        ks_srgb_to_linear(config->color4_g),
        ks_srgb_to_linear(config->color4_b),
        1.0f
    );
    out_uniforms->resolution           = simd_make_float2(safe_w, safe_h);
    out_uniforms->terrain_offset       = simd_make_float2(vista_x, vista_y);
    out_uniforms->seed_phase           = seed_phase;
    out_uniforms->geology_seed         = geo_phase;
    out_uniforms->flute_frequency      = (portrait ? 44.0f : 50.0f) * density_norm;
    out_uniforms->flute_depth          = 0.052f * depth_norm;
    out_uniforms->refraction_strength  = refract_norm;
    out_uniforms->specular_intensity   = spec_norm;
    out_uniforms->rotation_radians     = rot_deg * (KS_PI / 180.0f);
    out_uniforms->terrain_scale        = terrain_sc;
    out_uniforms->domain_warp          = warp_amt;
    out_uniforms->strata_terracing     = terrace_amt;
    out_uniforms->erosion_smoothness   = erosion_amt;
    out_uniforms->flute_terrain_blend  = blend_amt;
    out_uniforms->strata_angle_radians = strata_deg * (KS_PI / 180.0f);
    out_uniforms->elevation_contrast   = elev_contrast;
    out_uniforms->optical_pattern      = pattern;
    out_uniforms->geology_biome        = biome;
    out_uniforms->active_color_count   = active_colors;
    out_uniforms->samples              = samples;
    out_uniforms->solar_enabled        = (config->solar_enabled != 0U) ? 1U : 0U;
    out_uniforms->solar_altitude       = ks_clampf_scene(config->solar_altitude, -30.0f, 75.0f);
    out_uniforms->solar_azimuth        = ks_clampf_scene(config->solar_azimuth, 0.0f, 360.0f);
    out_uniforms->solar_warmth         = ks_clampf_scene(config->solar_warmth, 0.0f, 1.0f);
    out_uniforms->color_separation     = col_separation;
    out_uniforms->pattern_blend        = pat_blend;
}

uint64_t ks_hash_scene_uniforms(const KSSceneUniforms *uniforms) {
    if (uniforms == NULL) {
        return 0ULL;
    }
    const uint8_t *bytes = (const uint8_t *)uniforms;
    uint64_t hash = 14695981039346656037ULL;
    for (size_t idx = 0U; idx < sizeof(KSSceneUniforms); ++idx) {
        hash ^= (uint64_t)bytes[idx];
        hash *= 1099511628211ULL;
    }
    return hash;
}
