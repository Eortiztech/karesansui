#include "karesansui_core.h"

#include <math.h>
#include <stdatomic.h>
#include <string.h>

/* ==========================================================================
 * Asynchronous Incommensurable 7-Track Tape-Loop & 8-Voice Ambient Engine (MIT)
 * --------------------------------------------------------------------------
 * - Zero heap allocations (`malloc`/`free`), zero locks, C11 `<stdatomic.h>`.
 * - `TapeLoopEngine`: 7 virtual tape loops with prime/fractional cycle lengths
 *   (`17.8s`, `20.1s`, `23.5s`, `25.9s`, `29.9s`, `31.8s`, `37.3s`), each
 *   triggering 1-note, 2-note interval, or 3-note sparse felt-piano/bell
 *   phrases with 70-85% stochastic probability & 0.82x night capstan speed.
 * - 8-Voice Split Polyphony:
 *     * 5 Warm Felt-Piano / Electric Tine Bell voices (sine-triangle +
 *       decaying tine harmonics, ±3 cents tape wow/flutter, soft-felt 24dB SVF)
 *     * 3 Tape-Saturated Stereo-Unison Pad Bed voices (±7 cents wavetable fifths)
 * - Spatial Chain: 375ms / 530ms asynchronous dual-tap tape delay + stereo
 *   modulated chorus + ~6.5s damped 4x4 Hadamard hall/shimmer reverb.
 * ========================================================================== */

#define KS_TWO_PI 6.28318530717958647692f
#define KS_PI     3.14159265358979323846f

#define KS_WT_FRAMES      1024U
#define KS_WT_TABLES      4U
#define KS_MELODY_VOICES  5U
#define KS_PAD_VOICES     3U
#define KS_TAPE_LOOPS      7U
#define KS_MAX_PHRASE_EV  3U

#define KS_CHORUS_LEN     4096U
#define KS_CHORUS_MASK    4095U
#define KS_DELAY_LEN      32768U
#define KS_DELAY_MASK     32767U
#define KS_AP_LEN         1024U
#define KS_AP_MASK        1023U
#define KS_FDN_CHANS      4U
#define KS_FDN_LEN        4096U
#define KS_FDN_MASK       4095U

/* ±7.0 cents pad unison detune; ±3.0 cents melodic tape wow/flutter */
#define KS_DETUNE_DOWN    0.9959646f
#define KS_DETUNE_UP      1.0040518f
#define KS_WOW_THREE_CENT 0.0017340f

typedef enum ks_env_stage {
    KS_ENV_IDLE    = 0,
    KS_ENV_ATTACK  = 1,
    KS_ENV_DECAY   = 2,
    KS_ENV_SUSTAIN = 3,
    KS_ENV_RELEASE = 4
} ks_env_stage_t;

typedef struct ks_melody_voice {
    ks_env_stage_t stage;
    int32_t        midi_note;
    float          freq_hz;
    float          velocity;
    float          timbre_bright;
    float          pan;

    float phase;
    float wow_phase;
    float flutter_phase;

    float env_level;
    float tine_env;
    float attack_inc;
    float decay_mul;
    float tine_mul;

    /* Per-voice 24 dB/oct Zero-Delay Trapezoidal SVF warm felt low-pass */
    float svf1_ic1;
    float svf1_ic2;
    float svf2_ic1;
    float svf2_ic2;
    float svf_g;
} ks_melody_voice_t;

typedef struct ks_pad_voice {
    ks_env_stage_t stage;
    int32_t        midi_note;
    float          freq_hz;
    float          velocity;
    float          phase_a;
    float          phase_b;
    float          drift_phase;
    float          drift_inc;
    float          base_pan;
    float          env_level;
    float          attack_inc;
    float          release_dec;
    float          svf1_ic1;
    float          svf1_ic2;
    float          svf2_ic1;
    float          svf2_ic2;
} ks_pad_voice_t;

typedef struct ks_tape_loop {
    float    cycle_sec;
    float    playhead_sec;
    uint32_t phrase_len;                       /* 1, 2, or 3 notes in phrase */
    float    event_offsets[KS_MAX_PHRASE_EV];  /* Trigger offsets within cycle */
    uint32_t degree_slots[KS_MAX_PHRASE_EV];   /* Modal degree indices */
    bool     fired_this_cycle[KS_MAX_PHRASE_EV];
    float    pan_bias;
} ks_tape_loop_t;

typedef struct ks_diffuser {
    float    buf[KS_AP_LEN];
    uint32_t write_idx;
    uint32_t delay_samples;
} ks_diffuser_t;

struct ks_audio_engine {
    float    sample_rate;
    float    inv_sample_rate;
    uint64_t rng_state;

    /* Lock-free C11 atomic cross-thread control slots */
    _Atomic uint64_t pending_seed;
    _Atomic uint32_t pending_mood;
    _Atomic uint32_t scene_epoch;
    _Atomic uint64_t pending_loop_seed;
    _Atomic uint32_t reseed_epoch;
    _Atomic uint32_t gain_milli;
    _Atomic uint32_t density_milli;     /* [0..1000] Loop Density / Space */
    _Atomic bool     playing_flag;
    _Atomic bool     solar_enabled_flag;
    _Atomic int32_t  solar_alt_deci;
    _Atomic uint32_t solar_hour_centi;
    _Atomic uint32_t harmony_colors_slot;  /* Clamped [1..4] */
    _Atomic uint32_t visual_pulse_milli;/* [0..1000] lock-free UI/Metal pulse */

    uint32_t applied_scene_epoch;
    uint32_t applied_reseed_epoch;
    uint64_t active_seed;
    uint32_t active_mood;
    uint32_t active_harmony_colors;
    int32_t  root_midi;

    float smoothed_gain;
    float play_env;
    float smoothed_pad_cutoff;
    float smoothed_morph;
    float smoothed_width;
    float pad_svf_g;
    uint32_t coeff_counter;

    float pulse_env;
    float pulse_peak;
    float shimmer_lp;
    float shimmer_hp;

    /* 7 Incommensurable Virtual Tape Loops (`TapeLoopEngine`) */
    ks_tape_loop_t loops[KS_TAPE_LOOPS];

    /* 5 Felt-Piano / Electric Tine Bell melodic voices + 3 Stereo-Unison Pad Bed voices */
    ks_melody_voice_t melody_voices[KS_MELODY_VOICES];
    ks_pad_voice_t    pad_voices[KS_PAD_VOICES];
    float             wavetables[KS_WT_TABLES][KS_WT_FRAMES];

    /* Asynchronous Dual-Tap Tape Delay (375ms L / 530ms R) */
    float    delay_l[KS_DELAY_LEN];
    float    delay_r[KS_DELAY_LEN];
    uint32_t delay_write;
    float    delay_lp_l;
    float    delay_lp_r;
    float    delay_wow_phase;

    /* Stereo Modulated Chorus */
    float    chorus_l[KS_CHORUS_LEN];
    float    chorus_r[KS_CHORUS_LEN];
    uint32_t chorus_write;
    float    chorus_lfo_phase;

    /* ~6.5s Damped 4x4 Hadamard Hall / Shimmer Reverb */
    ks_diffuser_t diff_l[2];
    ks_diffuser_t diff_r[2];
    float         fdn_buf[KS_FDN_CHANS][KS_FDN_LEN];
    uint32_t      fdn_write;
    uint32_t      fdn_delays[KS_FDN_CHANS];
    float         fdn_damp_state[KS_FDN_CHANS];
    float         fdn_mod_phase;
};

ZEN_STATIC_ASSERT(
    sizeof(struct ks_audio_engine) <= KS_AUDIO_ARENA_BYTES,
    "TapeLoopEngine + 8-voice synth + tape delay + hall FDN must fit inside 768 KB arena"
);

/* Canonical prime/fractional incommensurable loop cycle durations (seconds) */
static const float KS_TAPE_BASE_CYCLES[KS_TAPE_LOOPS] = {
    17.8f, 20.1f, 23.5f, 25.9f, 29.9f, 31.8f, 37.3f
};

/* Curated Ambient modal scale intervals (10 consonant degrees across 2 octaves):
 *   0: Db / Ab Mixolydian (Incommensurable Drift: 0, 2, 4, 5, 7, 9, 10, 12, 14, 16)
 *   1: F Lydian Suspended (Floating modern:    0, 2, 4, 6, 7, 9, 11, 12, 14, 19)
 *   2: Hirajōshi Japanese Pentatonic (         0, 2, 3, 7, 8, 12, 14, 15, 19, 20)
 *   3: Dorian Nocturne (Evening minor-sixth:   0, 2, 3, 5, 7, 9, 10, 12, 14, 17)
 */
static const int32_t KS_MODAL_SCALES[4][10] = {
    { 0, 2, 4, 5, 7, 9, 10, 12, 14, 16 },
    { 0, 2, 4, 6, 7, 9, 11, 12, 14, 19 },
    { 0, 2, 3, 7, 8, 12, 14, 15, 19, 20 },
    { 0, 2, 3, 5, 7, 9, 10, 12, 14, 17 }
};

/* Grounded Ambient modal pitch centers (Db3, Eb3, F3, Gb3, Ab3, Bb2) */
static const int32_t KS_MODAL_ROOTS[6] = {
    49, /* Db3 */
    51, /* Eb3 */
    53, /* F3  */
    54, /* Gb3 */
    56, /* Ab3 */
    46  /* Bb2 */
};

static uint64_t ks_rng_next(uint64_t *state) {
    uint64_t next = (*state += 0x9E3779B97F4A7C15ULL);
    next = (next ^ (next >> 30U)) * 0xBF58476D1CE4E5B9ULL;
    next = (next ^ (next >> 27U)) * 0x94D049BB133111EBULL;
    return next ^ (next >> 31U);
}

static float ks_rng_unit(uint64_t *state) {
    const uint32_t top24 = (uint32_t)(ks_rng_next(state) >> 40U);
    return (float)top24 * (1.0f / 16777216.0f);
}

static float ks_rng_range(uint64_t *state, float lo, float hi) {
    return lo + (hi - lo) * ks_rng_unit(state);
}

static float ks_clamp(float val, float lo, float hi) {
    if (val < lo) {
        return lo;
    }
    if (val > hi) {
        return hi;
    }
    return val;
}

static float ks_midi_to_hz(int32_t midi_note) {
    const int32_t clamped = (midi_note < 24) ? 24 : ((midi_note > 96) ? 96 : midi_note);
    return 440.0f * powf(2.0f, ((float)clamped - 69.0f) * (1.0f / 12.0f));
}

static inline float ks_soft_saturate(float x_in) {
    const float x = ks_clamp(x_in, -3.0f, 3.0f);
    const float x2 = x * x;
    return x * (27.0f + x2) / (27.0f + 9.0f * x2);
}

static inline float ks_triangle_wave(float norm_phase) {
    const float p = norm_phase - floorf(norm_phase);
    return 1.0f - 4.0f * fabsf(p - 0.5f);
}

static void ks_build_wavetables(struct ks_audio_engine *eng) {
    for (uint32_t i = 0U; i < KS_WT_FRAMES; ++i) {
        const float ph = ((float)i / (float)KS_WT_FRAMES) * KS_TWO_PI;
        eng->wavetables[0][i] = 0.78f * sinf(ph) + 0.18f * sinf(2.0f * ph) + 0.04f * sinf(3.0f * ph);

        float glass = 0.0f;
        for (uint32_t h = 1U; h <= 8U; ++h) {
            const float w = (h & 1U) ? (0.66f / powf((float)h, 1.48f)) : (0.26f / powf((float)h, 1.78f));
            glass += w * sinf((float)h * ph);
        }
        eng->wavetables[1][i] = glass * 0.80f;

        float warm_pad = 0.0f;
        for (uint32_t h = 1U; h <= 12U; ++h) {
            const float gibbs = cosf(((float)(h - 1U) / 12.0f) * (KS_PI * 0.5f));
            warm_pad += (gibbs * gibbs / powf((float)h, 1.34f)) * sinf((float)h * ph);
        }
        eng->wavetables[2][i] = warm_pad * 0.62f;

        eng->wavetables[3][i] = 0.46f * sinf(ph)
                              + 0.28f * sinf(2.0f * ph)
                              + 0.18f * sinf(3.0f * ph)
                              + 0.14f * sinf(4.0f * ph)
                              + 0.09f * sinf(6.0f * ph)
                              + 0.06f * sinf(8.0f * ph);
    }
}

static inline float ks_sample_table_lerp(const float *tbl, float norm_phase) {
    const float wrapped = norm_phase - floorf(norm_phase);
    const float scaled = wrapped * (float)KS_WT_FRAMES;
    const uint32_t idx0 = ((uint32_t)scaled) & (KS_WT_FRAMES - 1U);
    const uint32_t idx1 = (idx0 + 1U) & (KS_WT_FRAMES - 1U);
    const float frac = scaled - floorf(scaled);
    return tbl[idx0] + (tbl[idx1] - tbl[idx0]) * frac;
}

static inline float ks_read_wavetable_morph(
    const struct ks_audio_engine *eng,
    float norm_phase,
    float morph_pos
) {
    const float clamped = ks_clamp(morph_pos, 0.0f, (float)(KS_WT_TABLES - 1U) - 0.0001f);
    const uint32_t t0 = (uint32_t)clamped;
    const uint32_t t1 = (t0 + 1U < KS_WT_TABLES) ? (t0 + 1U) : t0;
    const float mix_t = clamped - (float)t0;
    const float s0 = ks_sample_table_lerp(eng->wavetables[t0], norm_phase);
    const float s1 = ks_sample_table_lerp(eng->wavetables[t1], norm_phase);
    return s0 + (s1 - s0) * mix_t;
}

static inline float ks_svf_lp2(float input, float g, float k, float *ic1eq, float *ic2eq) {
    const float a1 = 1.0f / (1.0f + g * (g + k));
    const float a2 = g * a1;
    const float a3 = g * a2;
    const float v3 = input - *ic2eq;
    const float v1 = a1 * (*ic1eq) + a2 * v3;
    const float v2 = *ic2eq + a2 * (*ic1eq) + a3 * v3;
    *ic1eq = 2.0f * v1 - *ic1eq;
    *ic2eq = 2.0f * v2 - *ic2eq;
    return v2;
}

static inline float ks_process_diffuser(ks_diffuser_t *ap, float input) {
    const uint32_t read_idx = (ap->write_idx + KS_AP_LEN - ap->delay_samples) & KS_AP_MASK;
    const float delayed = ap->buf[read_idx];
    const float g = 0.60f;
    const float v = input - g * delayed;
    ap->buf[ap->write_idx] = v;
    ap->write_idx = (ap->write_idx + 1U) & KS_AP_MASK;
    return delayed + g * v;
}

static inline float ks_read_ring_frac(const float *buf, uint32_t mask, uint32_t write_idx, float delay_samp) {
    const float d_clamped = ks_clamp(delay_samp, 2.0f, (float)(mask - 4U));
    const uint32_t d_int = (uint32_t)d_clamped;
    const float frac = d_clamped - (float)d_int;
    const uint32_t r0 = (write_idx + mask + 1U - d_int) & mask;
    const uint32_t r1 = (r0 + mask) & mask;
    return buf[r0] + (buf[r1] - buf[r0]) * frac;
}

/* -------------------------------------------------------------------------- */
/* Warm Felt-Piano / Electric Tine Bell Voice Allocator + Visual Specular Pulse      */
/* -------------------------------------------------------------------------- */

static void ks_trigger_melody_voice(
    struct ks_audio_engine *eng,
    int32_t midi_note,
    float velocity,
    float pan_hint,
    float solar_alt_deg
) {
    uint32_t chosen = 0U;
    float quietest = 999.0f;
    for (uint32_t v = 0U; v < KS_MELODY_VOICES; ++v) {
        const ks_melody_voice_t *mv = &eng->melody_voices[v];
        float score = mv->env_level;
        if (mv->stage == KS_ENV_IDLE) {
            score = -1.0f;
        }
        if (score < quietest) {
            quietest = score;
            chosen = v;
        }
    }

    ks_melody_voice_t *mv = &eng->melody_voices[chosen];
    const float vel_jit = ks_clamp(velocity * ks_rng_range(&eng->rng_state, 0.86f, 1.12f), 0.12f, 0.95f);
    const float att_sec = ks_rng_range(&eng->rng_state, 0.024f, 0.058f); /* Soft felt hammer kiss */
    const float dec_sec = ks_rng_range(&eng->rng_state, 4.40f, 7.20f);
    const float tine_sec = ks_rng_range(&eng->rng_state, 0.85f, 1.45f);

    const float sun_norm = ks_clamp((solar_alt_deg + 22.0f) / 90.0f, 0.0f, 1.0f);
    const float cutoff_hz = ks_clamp(
        (560.0f + 1650.0f * sun_norm) * (0.68f + 0.62f * vel_jit),
        260.0f,
        eng->sample_rate * 0.36f
    );

    mv->stage         = KS_ENV_ATTACK;
    mv->midi_note     = midi_note;
    mv->freq_hz       = ks_midi_to_hz(midi_note);
    mv->velocity      = vel_jit;
    mv->timbre_bright = 0.25f + 0.65f * sun_norm;
    mv->pan           = ks_clamp(pan_hint + ks_rng_range(&eng->rng_state, -0.15f, 0.15f), -0.78f, 0.78f);
    mv->attack_inc    = 1.0f / fmaxf(att_sec * eng->sample_rate, 16.0f);
    mv->decay_mul     = expf(-4.6f / fmaxf(dec_sec * eng->sample_rate, 256.0f));
    mv->tine_mul      = expf(-4.6f / fmaxf(tine_sec * eng->sample_rate, 256.0f));
    mv->tine_env      = 1.0f;
    mv->svf_g         = tanf(KS_PI * cutoff_hz * eng->inv_sample_rate);

    if (mv->env_level <= 0.002f) {
        mv->phase         = 0.0f;
        mv->wow_phase     = ks_rng_unit(&eng->rng_state);
        mv->flutter_phase = ks_rng_unit(&eng->rng_state);
        mv->svf1_ic1      = 0.0f;
        mv->svf1_ic2      = 0.0f;
        mv->svf2_ic1      = 0.0f;
        mv->svf2_ic2      = 0.0f;
    }

    /* Trigger ultra-gentle visual specular breath on Metal glass flutes */
    const float bump = ks_clamp(0.45f + 0.50f * vel_jit, 0.0f, 1.0f);
    if (bump > eng->pulse_peak) {
        eng->pulse_peak = bump;
    }
}

/* -------------------------------------------------------------------------- */
/* 7-Track Incommensurable Tape-Loop Scheduler (`TapeLoopEngine`)              */
/* -------------------------------------------------------------------------- */

static void ks_configure_tape_loops(struct ks_audio_engine *eng, uint64_t loop_seed, bool immediate_bloom) {
    uint64_t rng = loop_seed ^ 0x454E4F4149525054ULL;

    for (uint32_t i = 0U; i < KS_TAPE_LOOPS; ++i) {
        ks_tape_loop_t *lp = &eng->loops[i];
        const float jitter = ks_rng_range(&rng, 0.96f, 1.04f);
        lp->cycle_sec = KS_TAPE_BASE_CYCLES[i] * jitter;

        /* Phrase archetypes:
         *   Loops 0, 2, 5 -> single sustained felt-piano/bell tone
         *   Loops 1, 4    -> gentle 2-note consonant interval
         *   Loops 3, 6    -> sparse 3-note contemplative phrase
         */
        if (i == 3U || i == 6U) {
            lp->phrase_len = 3U;
        } else if (i == 1U || i == 4U) {
            lp->phrase_len = 2U;
        } else {
            lp->phrase_len = 1U;
        }

        const float anchor = ks_rng_range(&rng, 1.1f, lp->cycle_sec * 0.45f);
        lp->event_offsets[0] = anchor;
        lp->event_offsets[1] = anchor + ks_rng_range(&rng, 0.78f, 1.42f);
        lp->event_offsets[2] = lp->event_offsets[1] + ks_rng_range(&rng, 0.92f, 1.75f);

        for (uint32_t e = 0U; e < KS_MAX_PHRASE_EV; ++e) {
            lp->degree_slots[e] = (uint32_t)(ks_rng_next(&rng) % 10ULL);
            lp->fired_this_cycle[e] = false;
        }

        const float norm_slot = ((float)i / (float)(KS_TAPE_LOOPS - 1U)) * 2.0f - 1.0f;
        lp->pan_bias = norm_slot * 0.62f;

        if (immediate_bloom && i < 3U) {
            /* Stagger first 3 loops so phrases bloom naturally across 0.8s..3.8s after init/reseed */
            const float lead_in = 0.85f + (float)i * 1.45f;
            lp->playhead_sec = fmaxf(0.0f, anchor - lead_in);
        } else {
            lp->playhead_sec = ks_rng_range(&rng, 0.0f, lp->cycle_sec * 0.85f);
            for (uint32_t e = 0U; e < lp->phrase_len; ++e) {
                if (lp->playhead_sec > lp->event_offsets[e]) {
                    lp->fired_this_cycle[e] = true;
                }
            }
        }
    }

    if (immediate_bloom) {
        /* Sound an immediate soft felt-piano anchor tone when loops are initialized or reseeded */
        const uint32_t mood = eng->active_mood & 3U;
        const uint32_t deg = eng->loops[0].degree_slots[0] % 10U;
        ks_trigger_melody_voice(eng, eng->root_midi + KS_MODAL_SCALES[mood][deg], 0.58f, -0.18f, 22.0f);
    }
}

/* Maps active pigment harmony channel count (1..4) -> active loop count (3, 4, 6, or 7) */
static uint32_t ks_active_loop_count(uint32_t wada_colors) {
    if (wada_colors <= 1U) {
        return 3U; /* Minimalist 3-loop sparse felt piano */
    }
    if (wada_colors == 2U) {
        return 4U;
    }
    if (wada_colors == 3U) {
        return 6U;
    }
    return 7U;     /* Full 7-loop lush harmonic weave */
}

static void ks_revoice_pad_bed(struct ks_audio_engine *eng, float solar_alt_deg) {
    const uint32_t mood = eng->active_mood & 3U;
    const uint32_t pad_layers = (eng->active_harmony_colors <= 1U)
        ? 1U
        : ((eng->active_harmony_colors == 2U) ? 2U : 3U);

    const int32_t night_drop = (solar_alt_deg < -6.0f) ? -12 : 0;
    const int32_t pad_notes[3] = {
        eng->root_midi - 12 + (night_drop / 2),
        eng->root_midi - 5,
        eng->root_midi + KS_MODAL_SCALES[mood][2]
    };

    for (uint32_t v = 0U; v < KS_PAD_VOICES; ++v) {
        ks_pad_voice_t *pv = &eng->pad_voices[v];
        if (v >= pad_layers) {
            if (pv->stage != KS_ENV_IDLE) {
                pv->stage = KS_ENV_RELEASE;
            }
            continue;
        }
        pv->stage       = KS_ENV_ATTACK;
        pv->midi_note   = pad_notes[v];
        pv->freq_hz     = ks_midi_to_hz(pad_notes[v]);
        pv->velocity    = 0.42f - 0.06f * (float)v;
        pv->attack_inc  = 1.0f / fmaxf(3.2f * eng->sample_rate, 64.0f);
        pv->release_dec = 1.0f / fmaxf(5.2f * eng->sample_rate, 64.0f);
        if (pv->env_level <= 0.001f) {
            pv->phase_a     = ks_rng_unit(&eng->rng_state);
            pv->phase_b     = ks_rng_unit(&eng->rng_state);
            pv->drift_phase = ks_rng_unit(&eng->rng_state);
        }
        pv->drift_inc = ks_rng_range(&eng->rng_state, 0.032f, 0.078f) * eng->inv_sample_rate;
        pv->base_pan  = ((float)v - 1.0f) * 0.55f;
    }
}

ks_audio_engine_t *ks_audio_init(ks_audio_arena_t *arena, float sample_rate) {
    if (arena == NULL) {
        return NULL;
    }
    memset(arena->storage, 0, sizeof(arena->storage));
    struct ks_audio_engine *eng = (struct ks_audio_engine *)(void *)arena->storage;

    const float sr = (sample_rate >= 16000.0f && sample_rate <= 192000.0f) ? sample_rate : 48000.0f;
    const float sr_scale = sr / 48000.0f;

    eng->sample_rate     = sr;
    eng->inv_sample_rate = 1.0f / sr;
    eng->rng_state       = 0x20261130E407A9E5ULL;

    ks_build_wavetables(eng);

    const uint32_t ap_d[2] = { 347U, 521U };
    for (uint32_t i = 0U; i < 2U; ++i) {
        uint32_t scaled = (uint32_t)((float)ap_d[i] * sr_scale);
        if (scaled >= KS_AP_LEN - 8U) {
            scaled = KS_AP_LEN - 8U;
        }
        eng->diff_l[i].delay_samples = scaled;
        eng->diff_r[i].delay_samples = (scaled + 29U < KS_AP_LEN - 8U) ? (scaled + 29U) : scaled;
    }

    const uint32_t fdn_base[KS_FDN_CHANS] = { 1601U, 1999U, 2503U, 3119U };
    for (uint32_t c = 0U; c < KS_FDN_CHANS; ++c) {
        uint32_t scaled = (uint32_t)((float)fdn_base[c] * sr_scale);
        if (scaled >= KS_FDN_LEN - 32U) {
            scaled = KS_FDN_LEN - 32U;
        }
        eng->fdn_delays[c] = scaled;
    }

    atomic_init(&eng->pending_seed, 0x20261129ULL);
    atomic_init(&eng->pending_mood, 0U);
    atomic_init(&eng->scene_epoch, 1U);
    atomic_init(&eng->pending_loop_seed, 0x20261129ULL);
    atomic_init(&eng->reseed_epoch, 1U);
    atomic_init(&eng->gain_milli, 580U);
    atomic_init(&eng->density_milli, 720U);
    atomic_init(&eng->playing_flag, true);
    atomic_init(&eng->solar_enabled_flag, false);
    atomic_init(&eng->solar_alt_deci, 240);
    atomic_init(&eng->solar_hour_centi, 850U);
    atomic_init(&eng->harmony_colors_slot, 4U);
    atomic_init(&eng->visual_pulse_milli, 0U);

    eng->applied_scene_epoch  = 1U;
    eng->applied_reseed_epoch = 1U;
    eng->active_seed          = 0x20261129ULL;
    eng->active_mood          = 0U;
    eng->active_harmony_colors   = 4U;
    eng->root_midi            = KS_MODAL_ROOTS[0]; /* Db3 (Incommensurable Drift) */
    eng->smoothed_gain        = 0.58f;
    eng->play_env             = 1.0f;
    eng->smoothed_pad_cutoff  = 620.0f;
    eng->smoothed_morph       = 1.15f;
    eng->smoothed_width       = 0.80f;
    eng->pad_svf_g            = tanf(KS_PI * 620.0f * eng->inv_sample_rate);

    ks_configure_tape_loops(eng, 0x20261129ULL, true);
    ks_revoice_pad_bed(eng, 24.0f);
    return eng;
}

void ks_audio_set_scene(ks_audio_engine_t *engine, uint64_t seed, uint32_t mood_id) {
    if (engine == NULL) {
        return;
    }
    atomic_store_explicit(&engine->pending_seed, seed, memory_order_relaxed);
    atomic_store_explicit(&engine->pending_mood, mood_id & 3U, memory_order_relaxed);
    atomic_fetch_add_explicit(&engine->scene_epoch, 1U, memory_order_release);
}

void ks_audio_set_solar_and_harmony(
    ks_audio_engine_t *engine,
    bool solar_enabled,
    float solar_hour,
    float solar_altitude_deg,
    uint32_t active_color_count
) {
    if (engine == NULL) {
        return;
    }
    const uint32_t clamped_colors = (active_color_count < 1U)
        ? 1U
        : ((active_color_count > 4U) ? 4U : active_color_count);
    const int32_t alt_deci = (int32_t)lrintf(ks_clamp(solar_altitude_deg, -30.0f, 75.0f) * 10.0f);
    const uint32_t hr_centi = (uint32_t)lrintf(ks_clamp(solar_hour, 0.0f, 24.0f) * 100.0f);

    const uint32_t prev_colors = atomic_exchange_explicit(
        &engine->harmony_colors_slot,
        clamped_colors,
        memory_order_relaxed
    );
    atomic_store_explicit(&engine->solar_enabled_flag, solar_enabled, memory_order_relaxed);
    atomic_store_explicit(&engine->solar_alt_deci, alt_deci, memory_order_relaxed);
    atomic_store_explicit(&engine->solar_hour_centi, hr_centi, memory_order_relaxed);

    if (prev_colors != clamped_colors) {
        atomic_fetch_add_explicit(&engine->scene_epoch, 1U, memory_order_release);
    }
}

void ks_audio_set_loop_density(ks_audio_engine_t *engine, float density) {
    if (engine == NULL) {
        return;
    }
    const uint32_t milli = (uint32_t)(ks_clamp(density, 0.05f, 1.0f) * 1000.0f + 0.5f);
    atomic_store_explicit(&engine->density_milli, milli, memory_order_relaxed);
}

void ks_audio_reseed_loops(ks_audio_engine_t *engine, uint64_t loop_seed) {
    if (engine == NULL) {
        return;
    }
    atomic_store_explicit(&engine->pending_loop_seed, loop_seed, memory_order_relaxed);
    atomic_fetch_add_explicit(&engine->reseed_epoch, 1U, memory_order_release);
}

float ks_audio_get_visual_pulse(const ks_audio_engine_t *engine) {
    if (engine == NULL) {
        return 0.0f;
    }
    const uint32_t milli = atomic_load_explicit(&engine->visual_pulse_milli, memory_order_relaxed);
    return ks_clamp((float)milli * 0.001f, 0.0f, 1.0f);
}

void ks_audio_note_on(ks_audio_engine_t *engine, int32_t midi_note, float velocity) {
    if (engine == NULL) {
        return;
    }
    ks_trigger_melody_voice(engine, midi_note, velocity, 0.0f, 24.0f);
}

void ks_audio_note_off(ks_audio_engine_t *engine, int32_t midi_note) {
    if (engine == NULL) {
        return;
    }
    for (uint32_t v = 0U; v < KS_MELODY_VOICES; ++v) {
        if (engine->melody_voices[v].midi_note == midi_note && engine->melody_voices[v].stage != KS_ENV_IDLE) {
            engine->melody_voices[v].stage = KS_ENV_DECAY;
        }
    }
}

void ks_audio_set_level(ks_audio_engine_t *engine, float master_gain, bool is_playing) {
    if (engine == NULL) {
        return;
    }
    const uint32_t milli = (uint32_t)(ks_clamp(master_gain, 0.0f, 1.0f) * 1000.0f + 0.5f);
    atomic_store_explicit(&engine->gain_milli, milli, memory_order_relaxed);
    atomic_store_explicit(&engine->playing_flag, is_playing, memory_order_relaxed);
}

static void ks_step_tape_loops(
    struct ks_audio_engine *eng,
    float dt_scaled,
    float trigger_prob,
    float solar_alt_deg
) {
    const uint32_t active_loops = ks_active_loop_count(eng->active_harmony_colors);
    const uint32_t mood = eng->active_mood & 3U;

    for (uint32_t i = 0U; i < active_loops; ++i) {
        ks_tape_loop_t *lp = &eng->loops[i];
        lp->playhead_sec += dt_scaled;
        if (lp->playhead_sec >= lp->cycle_sec) {
            lp->playhead_sec -= lp->cycle_sec;
            for (uint32_t e = 0U; e < KS_MAX_PHRASE_EV; ++e) {
                lp->fired_this_cycle[e] = false;
            }
        }

        for (uint32_t e = 0U; e < lp->phrase_len; ++e) {
            if (!lp->fired_this_cycle[e] && lp->playhead_sec >= lp->event_offsets[e]) {
                lp->fired_this_cycle[e] = true;

                /* Stochastic 70-85% probability gate (modulated by Loop Density slider) */
                if (ks_rng_unit(&eng->rng_state) <= trigger_prob) {
                    const uint32_t deg = lp->degree_slots[e] % 10U;
                    int32_t note = eng->root_midi + KS_MODAL_SCALES[mood][deg];

                    /* Solar register mapping: Night lowers octave; Dawn/Noon awakens upper bells */
                    if (solar_alt_deg < -4.0f && note > 56) {
                        note -= 12;
                    } else if (solar_alt_deg > 18.0f && (i & 1U) != 0U && note < 68) {
                        note += 12;
                    }

                    const float base_vel = (e == 0U) ? 0.62f : 0.48f;
                    ks_trigger_melody_voice(eng, note, base_vel, lp->pan_bias, solar_alt_deg);
                }
            }
        }
    }
}

void ks_audio_process(
    ks_audio_engine_t *engine,
    float *out_left,
    float *out_right,
    uint32_t frame_count
) {
    if (out_left == NULL || out_right == NULL || frame_count == 0U) {
        return;
    }
    if (engine == NULL) {
        memset(out_left, 0, (size_t)frame_count * sizeof(float));
        memset(out_right, 0, (size_t)frame_count * sizeof(float));
        return;
    }

    const bool solar_on = atomic_load_explicit(&engine->solar_enabled_flag, memory_order_relaxed);
    const float raw_alt = (float)atomic_load_explicit(&engine->solar_alt_deci, memory_order_relaxed) * 0.1f;
    const float eff_alt = solar_on ? raw_alt : 22.0f;

    const uint32_t scene_ep = atomic_load_explicit(&engine->scene_epoch, memory_order_acquire);
    if (scene_ep != engine->applied_scene_epoch) {
        engine->applied_scene_epoch = scene_ep;
        engine->active_seed         = atomic_load_explicit(&engine->pending_seed, memory_order_relaxed);
        engine->active_mood         = atomic_load_explicit(&engine->pending_mood, memory_order_relaxed) & 3U;
        const uint32_t cols         = atomic_load_explicit(&engine->harmony_colors_slot, memory_order_relaxed);
        engine->active_harmony_colors  = (cols >= 1U && cols <= 4U) ? cols : 3U;

        uint64_t root_mix = engine->active_seed ^ 0x57414441524F4F54ULL;
        engine->root_midi = KS_MODAL_ROOTS[ks_rng_next(&root_mix) % 6ULL];
        ks_revoice_pad_bed(engine, eff_alt);
    }

    const uint32_t reseed_ep = atomic_load_explicit(&engine->reseed_epoch, memory_order_acquire);
    if (reseed_ep != engine->applied_reseed_epoch) {
        engine->applied_reseed_epoch = reseed_ep;
        const uint64_t lseed = atomic_load_explicit(&engine->pending_loop_seed, memory_order_relaxed);
        ks_configure_tape_loops(engine, lseed, true);
    }

    /* Solar trajectory coupling: 0.82x half-speed tape feel at Dusk/Night -> 1.04x at Solar Noon */
    const float sun_norm = ks_clamp((eff_alt + 22.0f) / 90.0f, 0.0f, 1.0f);
    const float tape_speed = 0.82f + 0.22f * sun_norm;
    const float density_norm = (float)atomic_load_explicit(&engine->density_milli, memory_order_relaxed) * 0.001f;
    const float trigger_prob = 0.42f + 0.50f * density_norm; /* ~0.78 at default 0.72 density */
    const float loop_rate_scale = tape_speed * (0.78f + 0.36f * density_norm);

    const float target_pad_fc = 260.0f + 880.0f * (sun_norm * sun_norm);
    const float target_morph  = 0.20f + 1.85f * sun_norm;
    const float target_width  = 0.52f + 0.48f * sun_norm;
    const float shimmer_amt   = 0.04f + 0.14f * sun_norm;

    const float target_gain = (float)atomic_load_explicit(&engine->gain_milli, memory_order_relaxed) * 0.001f;
    const float target_play = atomic_load_explicit(&engine->playing_flag, memory_order_relaxed) ? 1.0f : 0.0f;

    const float dt       = engine->inv_sample_rate;
    const float sr_scale = engine->sample_rate / 48000.0f;
    const float delay_l_base = fminf(0.375f * engine->sample_rate, (float)(KS_DELAY_LEN - 128U));
    const float delay_r_base = fminf(0.530f * engine->sample_rate, (float)(KS_DELAY_LEN - 128U));

    for (uint32_t idx = 0U; idx < frame_count; ++idx) {
        engine->smoothed_gain       += (target_gain   - engine->smoothed_gain)       * 0.0008f;
        engine->play_env            += (target_play   - engine->play_env)            * 0.0005f;
        engine->smoothed_pad_cutoff += (target_pad_fc - engine->smoothed_pad_cutoff) * 0.0004f;
        engine->smoothed_morph      += (target_morph  - engine->smoothed_morph)      * 0.0004f;
        engine->smoothed_width      += (target_width  - engine->smoothed_width)      * 0.0004f;

        /* Advance 7 virtual tape loops every 32 samples (~0.66 ms resolution) */
        if ((engine->coeff_counter++ & 31U) == 0U) {
            ks_step_tape_loops(engine, dt * 32.0f * loop_rate_scale, trigger_prob, eff_alt);
            const float p_fc = ks_clamp(engine->smoothed_pad_cutoff, 140.0f, engine->sample_rate * 0.35f);
            engine->pad_svf_g = tanf(KS_PI * p_fc * dt);

            /* Smooth visual specular pulse envelope (~85ms rise, ~1.5s gentle release) */
            if (engine->pulse_peak > engine->pulse_env) {
                engine->pulse_env += (engine->pulse_peak - engine->pulse_env) * 0.018f;
                if (engine->pulse_peak - engine->pulse_env < 0.02f) {
                    engine->pulse_peak = 0.0f;
                }
            } else {
                engine->pulse_env *= 0.99945f;
            }
            const uint32_t p_milli = (uint32_t)(ks_clamp(engine->pulse_env, 0.0f, 1.0f) * 1000.0f);
            atomic_store_explicit(&engine->visual_pulse_milli, p_milli, memory_order_relaxed);
        } else if (engine->pulse_peak > engine->pulse_env) {
            engine->pulse_env += (engine->pulse_peak - engine->pulse_env) * 0.0006f;
        } else {
            engine->pulse_env *= 0.999985f;
        }

        float melody_l = 0.0f;
        float melody_r = 0.0f;

        /* Layer 1: 5 Warm Felt-Piano / Electric Tine Bell Voices */
        for (uint32_t v = 0U; v < KS_MELODY_VOICES; ++v) {
            ks_melody_voice_t *mv = &engine->melody_voices[v];
            if (mv->stage == KS_ENV_IDLE) {
                continue;
            }
            if (mv->stage == KS_ENV_ATTACK) {
                mv->env_level += mv->attack_inc;
                if (mv->env_level >= 1.0f) {
                    mv->env_level = 1.0f;
                    mv->stage = KS_ENV_DECAY;
                }
            } else {
                mv->env_level *= mv->decay_mul;
                mv->tine_env  *= mv->tine_mul;
                if (mv->env_level <= 0.00025f) {
                    mv->env_level = 0.0f;
                    mv->stage = KS_ENV_IDLE;
                    continue;
                }
            }

            mv->wow_phase += 0.44f * dt;
            if (mv->wow_phase >= 1.0f) {
                mv->wow_phase -= 1.0f;
            }
            mv->flutter_phase += 2.85f * dt;
            if (mv->flutter_phase >= 1.0f) {
                mv->flutter_phase -= 1.0f;
            }
            const float tape_mod = KS_WOW_THREE_CENT * (
                0.78f * sinf(mv->wow_phase * KS_TWO_PI) + 0.22f * sinf(mv->flutter_phase * KS_TWO_PI)
            );
            mv->phase += mv->freq_hz * dt * (1.0f + tape_mod);
            if (mv->phase >= 1.0f) {
                mv->phase -= 1.0f;
            }

            const float ph_rad = mv->phase * KS_TWO_PI;
            const float sine_tri = 0.72f * sinf(ph_rad) + 0.22f * ks_triangle_wave(mv->phase);
            const float rhodes_tine = (0.24f * sinf(2.0f * ph_rad) + 0.08f * sinf(3.0f * ph_rad) * mv->tine_env)
                                    * mv->tine_env * mv->timbre_bright;
            const float env_shaped = mv->env_level * mv->env_level * (3.0f - 2.0f * mv->env_level);
            const float raw_bell = (sine_tri + rhodes_tine) * mv->velocity * env_shaped;

            const float flt1 = ks_svf_lp2(raw_bell, mv->svf_g, 1.55f, &mv->svf1_ic1, &mv->svf1_ic2);
            const float flt2 = ks_svf_lp2(ks_soft_saturate(flt1 * 1.15f), mv->svf_g, 1.60f, &mv->svf2_ic1, &mv->svf2_ic2);
            const float voiced = flt2 * 0.34f;

            const float pan_ang = (mv->pan * engine->smoothed_width * 0.5f + 0.5f) * (KS_PI * 0.5f);
            melody_l += voiced * cosf(pan_ang);
            melody_r += voiced * sinf(pan_ang);
        }

        /* Layer 2: 3 Subtle Tape-Saturated Stereo-Unison Pad Bed Voices */
        float pad_l = 0.0f;
        float pad_r = 0.0f;
        for (uint32_t v = 0U; v < KS_PAD_VOICES; ++v) {
            ks_pad_voice_t *pv = &engine->pad_voices[v];
            if (pv->stage == KS_ENV_IDLE) {
                continue;
            }
            if (pv->stage == KS_ENV_ATTACK) {
                pv->env_level += pv->attack_inc;
                if (pv->env_level >= 1.0f) {
                    pv->env_level = 1.0f;
                    pv->stage = KS_ENV_SUSTAIN;
                }
            } else if (pv->stage == KS_ENV_RELEASE) {
                pv->env_level -= pv->release_dec;
                if (pv->env_level <= 0.0f) {
                    pv->env_level = 0.0f;
                    pv->stage = KS_ENV_IDLE;
                    continue;
                }
            }

            pv->drift_phase += pv->drift_inc;
            if (pv->drift_phase >= 1.0f) {
                pv->drift_phase -= 1.0f;
            }
            const float drift_s = sinf(pv->drift_phase * KS_TWO_PI);
            const float inc = pv->freq_hz * dt * (1.0f + 0.0014f * drift_s);

            pv->phase_a += inc * KS_DETUNE_DOWN;
            if (pv->phase_a >= 1.0f) {
                pv->phase_a -= 1.0f;
            }
            pv->phase_b += inc * KS_DETUNE_UP;
            if (pv->phase_b >= 1.0f) {
                pv->phase_b -= 1.0f;
            }

            const float osc = 0.5f * (
                ks_read_wavetable_morph(engine, pv->phase_a, engine->smoothed_morph)
                + ks_read_wavetable_morph(engine, pv->phase_b, engine->smoothed_morph + 0.16f)
            ) * pv->velocity;

            const float env_s = pv->env_level * pv->env_level * (3.0f - 2.0f * pv->env_level);
            const float p1 = ks_svf_lp2(osc, engine->pad_svf_g, 1.52f, &pv->svf1_ic1, &pv->svf1_ic2);
            const float p2 = ks_svf_lp2(ks_soft_saturate(p1 * 1.35f), engine->pad_svf_g, 1.58f, &pv->svf2_ic1, &pv->svf2_ic2);
            const float bed = p2 * env_s * 0.18f;

            const float pan_ang = (pv->base_pan * engine->smoothed_width * 0.5f + 0.5f) * (KS_PI * 0.5f);
            pad_l += bed * cosf(pan_ang);
            pad_r += bed * sinf(pan_ang);
        }

        /* Asynchronous Dual-Tap Tape Delay (375ms L / 530ms R with warm head saturation) */
        engine->delay_wow_phase += 0.31f * dt;
        if (engine->delay_wow_phase >= 1.0f) {
            engine->delay_wow_phase -= 1.0f;
        }
        const float d_wow = 14.0f * sr_scale * sinf(engine->delay_wow_phase * KS_TWO_PI);
        const float tap375 = ks_read_ring_frac(engine->delay_l, KS_DELAY_MASK, engine->delay_write, delay_l_base + d_wow);
        const float tap530 = ks_read_ring_frac(engine->delay_r, KS_DELAY_MASK, engine->delay_write, delay_r_base - d_wow);

        engine->delay_lp_l = tap375 * 0.28f + engine->delay_lp_l * 0.72f;
        engine->delay_lp_r = tap530 * 0.28f + engine->delay_lp_r * 0.72f;

        engine->delay_l[engine->delay_write] = ks_soft_saturate(melody_l * 0.72f + engine->delay_lp_r * 0.38f);
        engine->delay_r[engine->delay_write] = ks_soft_saturate(melody_r * 0.72f + engine->delay_lp_l * 0.38f);
        engine->delay_write = (engine->delay_write + 1U) & KS_DELAY_MASK;

        const float dry_mix_l = melody_l + pad_l + engine->delay_lp_l * 0.36f;
        const float dry_mix_r = melody_r + pad_r + engine->delay_lp_r * 0.36f;

        /* Stereo Modulated Chorus */
        engine->chorus_lfo_phase += 0.22f * dt;
        if (engine->chorus_lfo_phase >= 1.0f) {
            engine->chorus_lfo_phase -= 1.0f;
        }
        engine->chorus_l[engine->chorus_write] = pad_l + engine->delay_lp_l * 0.25f;
        engine->chorus_r[engine->chorus_write] = pad_r + engine->delay_lp_r * 0.25f;
        const float ch_l = ks_read_ring_frac(
            engine->chorus_l,
            KS_CHORUS_MASK,
            engine->chorus_write,
            (535.0f + 135.0f * sinf(engine->chorus_lfo_phase * KS_TWO_PI)) * sr_scale
        );
        const float ch_r = ks_read_ring_frac(
            engine->chorus_r,
            KS_CHORUS_MASK,
            engine->chorus_write,
            (562.0f + 135.0f * cosf(engine->chorus_lfo_phase * KS_TWO_PI)) * sr_scale
        );
        engine->chorus_write = (engine->chorus_write + 1U) & KS_CHORUS_MASK;

        const float ens_l = dry_mix_l + ch_r * 0.28f;
        const float ens_r = dry_mix_r + ch_l * 0.28f;

        /* ~6.5s Lush Hall / Shimmer 4x4 Hadamard FDN Reverb (0.905 feedback, damped highs) */
        const float oct_rect = fabsf(melody_l + melody_r) - 0.12f * (fabsf(pad_l) + fabsf(pad_r));
        engine->shimmer_hp = oct_rect - engine->shimmer_lp;
        engine->shimmer_lp += (oct_rect - engine->shimmer_lp) * 0.04f;
        const float shim = ks_clamp(engine->shimmer_hp, -0.25f, 0.25f) * shimmer_amt;

        float diff_in_l = ks_process_diffuser(&engine->diff_l[0], (ens_l + shim) * 0.44f);
        diff_in_l       = ks_process_diffuser(&engine->diff_l[1], diff_in_l);
        float diff_in_r = ks_process_diffuser(&engine->diff_r[0], (ens_r + shim) * 0.44f);
        diff_in_r       = ks_process_diffuser(&engine->diff_r[1], diff_in_r);

        engine->fdn_mod_phase += 0.16f * dt;
        if (engine->fdn_mod_phase >= 1.0f) {
            engine->fdn_mod_phase -= 1.0f;
        }
        const float fdn_wob = 9.0f * sr_scale * sinf(engine->fdn_mod_phase * KS_TWO_PI);

        float tank_out[KS_FDN_CHANS];
        for (uint32_t c = 0U; c < KS_FDN_CHANS; ++c) {
            const float sign = (c & 1U) ? -1.0f : 1.0f;
            const float tap = ks_read_ring_frac(
                engine->fdn_buf[c],
                KS_FDN_MASK,
                engine->fdn_write,
                (float)engine->fdn_delays[c] + sign * fdn_wob
            );
            /* Warm hall high-frequency damping */
            engine->fdn_damp_state[c] = tap * 0.64f + engine->fdn_damp_state[c] * 0.36f;
            tank_out[c] = engine->fdn_damp_state[c];
        }

        const float s01 = tank_out[0] + tank_out[1];
        const float d01 = tank_out[0] - tank_out[1];
        const float s23 = tank_out[2] + tank_out[3];
        const float d23 = tank_out[2] - tank_out[3];
        const float fdn_fb = 0.5f * 0.905f; /* ~6.5s lush hall RT60 */

        engine->fdn_buf[0][engine->fdn_write] = diff_in_l + (s01 + s23) * fdn_fb;
        engine->fdn_buf[1][engine->fdn_write] = diff_in_r + (d01 + d23) * fdn_fb;
        engine->fdn_buf[2][engine->fdn_write] = diff_in_l * 0.68f + (s01 - s23) * fdn_fb;
        engine->fdn_buf[3][engine->fdn_write] = diff_in_r * 0.68f + (d01 - d23) * fdn_fb;
        engine->fdn_write = (engine->fdn_write + 1U) & KS_FDN_MASK;

        const float rev_l = (tank_out[0] + tank_out[2]) * 0.54f;
        const float rev_r = (tank_out[1] + tank_out[3]) * 0.54f;

        const float gain = engine->smoothed_gain * engine->play_env;
        out_left[idx]  = ks_soft_saturate((ens_l * 0.72f + rev_l * 0.66f) * gain);
        out_right[idx] = ks_soft_saturate((ens_r * 0.72f + rev_r * 0.66f) * gain);
    }
}

size_t ks_audio_export_wav_size(uint32_t sample_rate, uint32_t duration_seconds) {
    if (sample_rate < 8000U || duration_seconds == 0U || duration_seconds > 600U) {
        return 0U;
    }
    const size_t total_frames = (size_t)sample_rate * (size_t)duration_seconds;
    return 44U + total_frames * 4U;
}

static void ks_write_u16_le(uint8_t *dst, uint16_t val) {
    dst[0] = (uint8_t)(val & 0xFFU);
    dst[1] = (uint8_t)((val >> 8U) & 0xFFU);
}

static void ks_write_u32_le(uint8_t *dst, uint32_t val) {
    dst[0] = (uint8_t)(val & 0xFFU);
    dst[1] = (uint8_t)((val >> 8U) & 0xFFU);
    dst[2] = (uint8_t)((val >> 16U) & 0xFFU);
    dst[3] = (uint8_t)((val >> 24U) & 0xFFU);
}

static int16_t ks_float_to_pcm16(float sample) {
    const float clamped = ks_clamp(sample, -1.0f, 1.0f);
    const float scaled = clamped * 32767.0f;
    return (int16_t)((scaled >= 0.0f) ? (scaled + 0.5f) : (scaled - 0.5f));
}

size_t ks_audio_render_wav(
    ks_audio_arena_t *scratch_arena,
    uint64_t seed,
    uint32_t mood_id,
    uint32_t sample_rate,
    uint32_t duration_seconds,
    uint8_t *out_wav,
    size_t out_wav_capacity
) {
    const size_t required = ks_audio_export_wav_size(sample_rate, duration_seconds);
    if (scratch_arena == NULL || out_wav == NULL || required == 0U || out_wav_capacity < required) {
        return 0U;
    }

    ks_audio_engine_t *eng = ks_audio_init(scratch_arena, (float)sample_rate);
    if (eng == NULL) {
        return 0U;
    }
    ks_audio_set_scene(eng, seed, mood_id);
    ks_audio_reseed_loops(eng, seed ^ 0x99887766ULL);
    ks_audio_set_level(eng, 0.80f, true);

    const uint32_t total_frames = sample_rate * duration_seconds;
    const uint32_t data_bytes   = total_frames * 4U;

    memcpy(&out_wav[0], "RIFF", 4U);
    ks_write_u32_le(&out_wav[4], 36U + data_bytes);
    memcpy(&out_wav[8], "WAVE", 4U);
    memcpy(&out_wav[12], "fmt ", 4U);
    ks_write_u32_le(&out_wav[16], 16U);
    ks_write_u16_le(&out_wav[20], 1U);
    ks_write_u16_le(&out_wav[22], 2U);
    ks_write_u32_le(&out_wav[24], sample_rate);
    ks_write_u32_le(&out_wav[28], sample_rate * 4U);
    ks_write_u16_le(&out_wav[32], 4U);
    ks_write_u16_le(&out_wav[34], 16U);
    memcpy(&out_wav[36], "data", 4U);
    ks_write_u32_le(&out_wav[40], data_bytes);

    float block_l[256];
    float block_r[256];

    /* Warmup 2.5 seconds so pad bed + first felt-piano tape loop & hall tail are blooming */
    uint32_t warmup_rem = sample_rate * 2U + (sample_rate / 2U);
    while (warmup_rem > 0U) {
        const uint32_t chunk = (warmup_rem > 256U) ? 256U : warmup_rem;
        ks_audio_process(eng, block_l, block_r, chunk);
        warmup_rem -= chunk;
    }

    uint8_t *pcm_cursor = &out_wav[44];
    uint32_t rem = total_frames;
    while (rem > 0U) {
        const uint32_t chunk = (rem > 256U) ? 256U : rem;
        ks_audio_process(eng, block_l, block_r, chunk);
        for (uint32_t i = 0U; i < chunk; ++i) {
            ks_write_u16_le(pcm_cursor, (uint16_t)ks_float_to_pcm16(block_l[i]));
            ks_write_u16_le(pcm_cursor + 2U, (uint16_t)ks_float_to_pcm16(block_r[i]));
            pcm_cursor += 4U;
        }
        rem -= chunk;
    }

    uint32_t xfade_frames = sample_rate / 2U;
    if (xfade_frames * 4U > total_frames) {
        xfade_frames = total_frames / 4U;
    }
    uint8_t *pcm_base = &out_wav[44];
    for (uint32_t f = 0U; f < xfade_frames; ++f) {
        float tail_l[1];
        float tail_r[1];
        ks_audio_process(eng, tail_l, tail_r, 1U);

        const float t_val = (float)f / (float)(xfade_frames > 0U ? xfade_frames : 1U);
        const float w_head = sinf(t_val * (KS_PI * 0.5f));
        const float w_tail = cosf(t_val * (KS_PI * 0.5f));

        uint8_t *slot = pcm_base + (size_t)f * 4U;
        const int16_t cur_l = (int16_t)((uint16_t)slot[0] | ((uint16_t)slot[1] << 8U));
        const int16_t cur_r = (int16_t)((uint16_t)slot[2] | ((uint16_t)slot[3] << 8U));

        const float mix_l = ((float)cur_l / 32767.0f) * w_head + tail_l[0] * w_tail;
        const float mix_r = ((float)cur_r / 32767.0f) * w_head + tail_r[0] * w_tail;
        ks_write_u16_le(slot, (uint16_t)ks_float_to_pcm16(mix_l));
        ks_write_u16_le(slot + 2U, (uint16_t)ks_float_to_pcm16(mix_r));
    }

    return required;
}
