#ifndef KARESANSUI_CORE_H
#define KARESANSUI_CORE_H

#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
#include "shader_types.h"
#include "external_synth_player_abi.h"

#ifdef __cplusplus
extern "C" {
#endif

/// Fixed backing capacity (768 KB) for caller-owned zero-malloc 7-Loop Tape + 8-Voice Synth + Delay/Hall arena.
#define KS_AUDIO_ARENA_BYTES 786432U

/// Curated ambient modal scales for asynchronous tape-loop voice scheduling.
typedef enum KSSoundscapeMood {
    KS_MOOD_MIXOLYDIAN = 0,
    KS_MOOD_LYDIAN     = 1,
    KS_MOOD_HIRAJOSHI  = 2,
    KS_MOOD_DORIAN     = 3
} KSSoundscapeMood;

/// Complete deterministic Optical Pattern, Geological Landscape, Pigment Harmony, and Solar configuration.
typedef struct ks_garden_config {
    uint64_t seed;
    uint64_t geology_seed;
    uint32_t optical_pattern;      /* KSOpticalPattern (0..5) */
    uint32_t geology_biome;        /* KSGeologyBiome (0..5)   */
    uint32_t active_color_count;   /* Clamped to [1, 4] active pigment harmony channels */
    float    flute_density;        /* Normalized [0.35, 2.2], 1.0 = ~50 ribs */
    float    flute_depth;          /* Normalized [0.35, 2.0], 1.0 = standard relief */
    float    refraction_strength;  /* Normalized [0.0, 2.2], 1.0 = crown optical glass */
    float    specular_intensity;   /* Normalized [0.0, 2.2], 1.0 = crisp GGX glints */
    float    rotation_degrees;     /* [-180.0, +180.0] optical flute angle */
    float    pattern_blend;        /* [0.0, 1.0] secondary harmonic interference blend */
    float    terrain_scale;        /* [0.35, 2.50] geological macro spatial scale */
    float    domain_warp;          /* [0.0, 2.0] two-pass tectonic domain warp turbulence */
    float    strata_terracing;     /* [0.0, 1.0] contour step terracing */
    float    erosion_smoothness;   /* [0.0, 1.0] ridge smoothing */
    float    flute_terrain_blend;  /* [0.0, 1.0] flute-to-terrain deflection & channel mask */
    float    strata_angle_degrees; /* [-180.0, +180.0] fault / aeolian wind direction */
    float    elevation_contrast;   /* [0.40, 1.80] relief height & shadow trough contrast */
    float    color1_r;             /* sRGB [0, 1] dominant pigment base (65-75%) */
    float    color1_g;
    float    color1_b;
    float    color2_r;             /* sRGB [0, 1] secondary refracted wave (20-30%) */
    float    color2_g;
    float    color2_b;
    float    color3_r;             /* sRGB [0, 1] specular rim accent (5-10%) */
    float    color3_g;
    float    color3_b;
    float    color4_r;             /* sRGB [0, 1] abyssal shadow undertone */
    float    color4_g;
    float    color4_b;
    uint32_t theme_id;             /* KSSoundscapeMood (0..3) */
    uint32_t samples;              /* 1, 2, or 4 RGSS samples per pixel */
    uint32_t solar_enabled;        /* 0 = static studio key light, 1 = 24-hour dynamic solar arc */
    float    solar_altitude;       /* Degrees [-30.0, +75.0] */
    float    solar_azimuth;        /* Degrees [0.0, 360.0] clockwise from North */
    float    solar_warmth;         /* [0.0, 1.0] color-temperature warmth bias */
    float    note_pulse;           /* [0.0, 1.0] subtle specular flute pulse on melodic note bloom */
} ks_garden_config_t;

/// Caller-owned memory arena so CoreC performs zero heap allocations (malloc/free).
typedef struct __attribute__((aligned(16))) ks_audio_arena {
    uint8_t storage[KS_AUDIO_ARENA_BYTES];
} ks_audio_arena_t;

/// Opaque handle to the built-in 7-Track Asynchronous Tape-Loop + 8-Voice Felt-Piano/Pad engine.
typedef struct ks_audio_engine ks_audio_engine_t;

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

/// Initializes the zero-allocation 7-Track Tape-Loop + 8-Voice Felt-Piano/Pad engine inside `arena`.
ks_audio_engine_t *ks_audio_init(ks_audio_arena_t *arena, float sample_rate);

/// Lock-free update of the musical/palette seed and modal scale (`KSSoundscapeMood`).
void ks_audio_set_scene(ks_audio_engine_t *engine, uint64_t seed, uint32_t mood_id);

/// Lock-free update of 24-hour solar arc & active pigment harmony color count (`1..4` loop & voice density).
void ks_audio_set_solar_and_harmony(
    ks_audio_engine_t *engine,
    bool solar_enabled,
    float solar_hour,
    float solar_altitude_deg,
    uint32_t active_color_count
);

/// Lock-free update of Loop Density / Space (`[0.0, 1.0]`, sparse stillness to conversational weave).
void ks_audio_set_loop_density(ks_audio_engine_t *engine, float density);

/// Lock-free reseed of all 7 virtual tape-loop durations, phase offsets, and phrase archetypes.
void ks_audio_reseed_loops(ks_audio_engine_t *engine, uint64_t loop_seed);

/// Lock-free read of the smoothed `[0.0, 1.0]` melodic note bloom envelope for subtle flute glints.
float ks_audio_get_visual_pulse(const ks_audio_engine_t *engine);

/// Direct polyphonic MIDI note-on trigger (felt-piano / electric tine bell layer).
void ks_audio_note_on(ks_audio_engine_t *engine, int32_t midi_note, float velocity);

/// Direct polyphonic MIDI note-off trigger.
void ks_audio_note_off(ks_audio_engine_t *engine, int32_t midi_note);

/// Lock-free update of master gain ([0.0, 1.0]) and mute/play state.
void ks_audio_set_level(ks_audio_engine_t *engine, float master_gain, bool is_playing);

/// Real-time O(1) stereo audio callback (non-interleaved `out_left` / `out_right`).
void ks_audio_process(
    ks_audio_engine_t *engine,
    float *out_left,
    float *out_right,
    uint32_t frame_count
);

/// Exact byte size for a stereo 16-bit PCM RIFF/WAVE file.
size_t ks_audio_export_wav_size(uint32_t sample_rate, uint32_t duration_seconds);

/// Renders a seamless loopable 16-bit stereo RIFF/WAVE buffer into caller-owned `out_wav`.
size_t ks_audio_render_wav(
    ks_audio_arena_t *scratch_arena,
    uint64_t seed,
    uint32_t mood_id,
    uint32_t sample_rate,
    uint32_t duration_seconds,
    uint8_t *out_wav,
    size_t out_wav_capacity
);

#ifdef __cplusplus
}
#endif

#endif /* KARESANSUI_CORE_H */
