#ifndef EXTERNAL_SYNTH_PLAYER_ABI_H
#define EXTERNAL_SYNTH_PLAYER_ABI_H

#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

/* ==========================================================================
 * Minimal IP-Isolated C ABI for `ExternalSynthPlayer.xcframework`
 * --------------------------------------------------------------------------
 * Allows a precompiled, symbol-stripped `.xcframework` binary to be dropped
 * into `Frameworks/ExternalSynthPlayer.xcframework` (or `Contents/Frameworks/`)
 * without exposing proprietary C++ DSP circuit headers or source files.
 * ========================================================================== */

typedef struct external_synth_handle external_synth_handle_t;

typedef external_synth_handle_t *(*synth_player_init_fn)(float sample_rate);
typedef void (*synth_player_destroy_fn)(external_synth_handle_t *player);
typedef void (*synth_player_note_on_fn)(external_synth_handle_t *player, int32_t midi_note, float velocity);
typedef void (*synth_player_note_off_fn)(external_synth_handle_t *player, int32_t midi_note);
typedef void (*synth_player_set_solar_params_fn)(
    external_synth_handle_t *player,
    float solar_hour,
    float solar_altitude_deg,
    int32_t active_color_count,
    int32_t scale_mood
);
typedef void (*synth_player_render_stereo_fn)(
    external_synth_handle_t *player,
    float *out_left,
    float *out_right,
    uint32_t frame_count
);

#ifdef __cplusplus
}
#endif

#endif /* EXTERNAL_SYNTH_PLAYER_ABI_H */
