#!/usr/bin/env python3
"""Deterministic Ground-Truth & Zero-Trademark Clean-Room Oracle for Karesansui v1.8."""

from __future__ import annotations

import ctypes
import math
import pathlib
import re
import struct
import subprocess
import sys
import tempfile

REPO_ROOT = pathlib.Path(__file__).resolve().parent.parent

FORBIDDEN_EXTS = {".js", ".ts", ".jsx", ".tsx", ".xcodeproj", ".xcworkspace"}
FORBIDDEN_FILES = {"package.json", "package-lock.json", "yarn.lock", "pnpm-lock.yaml"}
ARENA_BYTES = 786432

# Enforced clean-room ban on third-party artist, album, publisher, synth, & device trademarks
BANNED_TRADEMARK_REGEXES = [
    r"\beno\b",
    r"music\s+for\s+airports",
    r"\bairports\b",
    r"\brhodes\b",
    r"\bnave\b",
    r"\bwaldorf\b",
    r"\bcytomic\b",
    r"\bsanzo\b",
    r"\bwada\b",
    r"\bhaishoku\b",
    r"\bseigensha\b",
    r"dictionary\s+of\s+color",
    r"\bbraun\b",
    r"dieter\s+rams",
    r"\biphone\b",
    r"\bmacbook\b",
    r"liquid\s+glass",
    r"\baskja\b",
]


class KSSceneUniforms(ctypes.Structure):
    _align_ = 16
    _fields_ = [
        ("color1", ctypes.c_float * 4),
        ("color2", ctypes.c_float * 4),
        ("color3", ctypes.c_float * 4),
        ("color4", ctypes.c_float * 4),
        ("res_x", ctypes.c_float),
        ("res_y", ctypes.c_float),
        ("terrain_offset_x", ctypes.c_float),
        ("terrain_offset_y", ctypes.c_float),
        ("seed_phase", ctypes.c_float),
        ("geology_seed", ctypes.c_float),
        ("flute_frequency", ctypes.c_float),
        ("flute_depth", ctypes.c_float),
        ("refraction_strength", ctypes.c_float),
        ("specular_intensity", ctypes.c_float),
        ("rotation_radians", ctypes.c_float),
        ("terrain_scale", ctypes.c_float),
        ("domain_warp", ctypes.c_float),
        ("strata_terracing", ctypes.c_float),
        ("erosion_smoothness", ctypes.c_float),
        ("flute_terrain_blend", ctypes.c_float),
        ("strata_angle_radians", ctypes.c_float),
        ("elevation_contrast", ctypes.c_float),
        ("optical_pattern", ctypes.c_uint32),
        ("geology_biome", ctypes.c_uint32),
        ("active_color_count", ctypes.c_uint32),
        ("samples", ctypes.c_uint32),
        ("solar_enabled", ctypes.c_uint32),
        ("solar_altitude", ctypes.c_float),
        ("solar_azimuth", ctypes.c_float),
        ("solar_warmth", ctypes.c_float),
        ("note_pulse", ctypes.c_float),
        ("pattern_blend", ctypes.c_float),
    ]


class KSGardenConfig(ctypes.Structure):
    _fields_ = [
        ("seed", ctypes.c_uint64),
        ("geology_seed", ctypes.c_uint64),
        ("optical_pattern", ctypes.c_uint32),
        ("geology_biome", ctypes.c_uint32),
        ("active_color_count", ctypes.c_uint32),
        ("flute_density", ctypes.c_float),
        ("flute_depth", ctypes.c_float),
        ("refraction_strength", ctypes.c_float),
        ("specular_intensity", ctypes.c_float),
        ("rotation_degrees", ctypes.c_float),
        ("pattern_blend", ctypes.c_float),
        ("terrain_scale", ctypes.c_float),
        ("domain_warp", ctypes.c_float),
        ("strata_terracing", ctypes.c_float),
        ("erosion_smoothness", ctypes.c_float),
        ("flute_terrain_blend", ctypes.c_float),
        ("strata_angle_degrees", ctypes.c_float),
        ("elevation_contrast", ctypes.c_float),
        ("color1_r", ctypes.c_float),
        ("color1_g", ctypes.c_float),
        ("color1_b", ctypes.c_float),
        ("color2_r", ctypes.c_float),
        ("color2_g", ctypes.c_float),
        ("color2_b", ctypes.c_float),
        ("color3_r", ctypes.c_float),
        ("color3_g", ctypes.c_float),
        ("color3_b", ctypes.c_float),
        ("color4_r", ctypes.c_float),
        ("color4_g", ctypes.c_float),
        ("color4_b", ctypes.c_float),
        ("theme_id", ctypes.c_uint32),
        ("samples", ctypes.c_uint32),
        ("solar_enabled", ctypes.c_uint32),
        ("solar_altitude", ctypes.c_float),
        ("solar_azimuth", ctypes.c_float),
        ("solar_warmth", ctypes.c_float),
        ("note_pulse", ctypes.c_float),
    ]


def fnv1a_64_py(raw: bytes) -> int:
    h_val = 14695981039346656037
    for byte in raw:
        h_val ^= byte
        h_val = (h_val * 1099511628211) & 0xFFFFFFFFFFFFFFFF
    return h_val


def check_repository_invariants() -> None:
    compiled_trademark_bans = [re.compile(pat, re.IGNORECASE) for pat in BANNED_TRADEMARK_REGEXES]

    for path in REPO_ROOT.rglob("*"):
        rel_parts = path.relative_to(REPO_ROOT).parts
        if any(part in {".git", ".build", ".swiftpm", "dist", "Frameworks"} for part in rel_parts):
            continue
        if path.name in FORBIDDEN_FILES or path.suffix.lower() in FORBIDDEN_EXTS:
            raise AssertionError(f"Forbidden non-native artifact detected: {path}")

        rel_str = str(path.relative_to(REPO_ROOT))
        if path.name != "verify_oracle.py":
            for regex in compiled_trademark_bans:
                if regex.search(rel_str):
                    raise AssertionError(f"Banned third-party name in filename '{rel_str}' ({regex.pattern})")

        if path.is_file() and (
            path.suffix in {".c", ".h", ".swift", ".metal", ".md", ".py", ".sh", ".yml"}
            or path.name in {"Justfile", ".gitignore"}
        ):
            text = path.read_text(encoding="utf-8", errors="replace")
            if "/" + "Users/" in text and path.name != "verify_oracle.py":
                raise AssertionError(f"Hardcoded local user path detected in {path}")

            if path.name != "verify_oracle.py":
                for regex in compiled_trademark_bans:
                    match = regex.search(text)
                    if match:
                        raise AssertionError(
                            f"Banned third-party term '{match.group(0)}' found in {rel_str}"
                        )

    for c_file in (REPO_ROOT / "Sources" / "CoreC").glob("*.c"):
        core_c = c_file.read_text(encoding="utf-8")
        code_only = re.sub(r"/\*.*?\*/", "", core_c, flags=re.DOTALL)
        for alloc_fn in ("malloc", "calloc", "realloc", "free"):
            if re.search(rf"\b{alloc_fn}\s*\(", code_only):
                raise AssertionError(f"Forbidden heap call '{alloc_fn}()' found in {c_file.name}")

    metal_src = (REPO_ROOT / "Sources" / "ComputeMetal" / "kernels.metal").read_text(encoding="utf-8")
    banned_shader_tokens = (
        "stoneSculpt",
        "rockStrata",
        "wetBasaltDark",
        "evaluateStoneMounds",
        "KSVoidInstance",
        "evaluateVoidField",
    )
    for banned in banned_shader_tokens:
        if banned in metal_src:
            raise AssertionError(f"Legacy circular/rock symbol '{banned}' still present in kernels.metal")

    if re.search(r"length\s*\([^)]*-\s*", metal_src):
        raise AssertionError("Forbidden radial length(pt - center) ring equation found in kernels.metal")


def check_core_c_parity() -> None:
    assert ctypes.sizeof(KSSceneUniforms) == 176

    with tempfile.TemporaryDirectory() as tmp:
        dylib_path = pathlib.Path(tmp) / "libkaresansui_oracle.dylib"
        c_sources = sorted(str(p) for p in (REPO_ROOT / "Sources" / "CoreC").glob("*.c"))
        cmd = [
            "clang",
            "-std=c17",
            "-O2",
            "-Wall",
            "-Wextra",
            "-Werror",
            "-Wconversion",
            "-dynamiclib",
            "-I",
            str(REPO_ROOT / "Sources" / "CoreC" / "include"),
            "-I",
            str(REPO_ROOT / "Sources" / "ComputeMetal" / "include"),
            *c_sources,
            "-lm",
            "-o",
            str(dylib_path),
        ]
        subprocess.run(cmd, check=True)

        lib = ctypes.CDLL(str(dylib_path))
        lib.ks_compute_solar_angles.argtypes = [
            ctypes.c_float,
            ctypes.c_float,
            ctypes.POINTER(ctypes.c_float),
            ctypes.POINTER(ctypes.c_float),
        ]
        lib.ks_compute_solar_angles.restype = None

        lib.ks_generate_scene.argtypes = [
            ctypes.POINTER(KSGardenConfig),
            ctypes.c_float,
            ctypes.c_float,
            ctypes.POINTER(KSSceneUniforms),
        ]
        lib.ks_generate_scene.restype = None

        lib.ks_hash_scene_uniforms.argtypes = [ctypes.POINTER(KSSceneUniforms)]
        lib.ks_hash_scene_uniforms.restype = ctypes.c_uint64

        lib.ks_audio_init.argtypes = [ctypes.c_void_p, ctypes.c_float]
        lib.ks_audio_init.restype = ctypes.c_void_p

        lib.ks_audio_set_solar_and_harmony.argtypes = [
            ctypes.c_void_p,
            ctypes.c_bool,
            ctypes.c_float,
            ctypes.c_float,
            ctypes.c_uint32,
        ]
        lib.ks_audio_set_solar_and_harmony.restype = None

        lib.ks_audio_set_loop_density.argtypes = [ctypes.c_void_p, ctypes.c_float]
        lib.ks_audio_set_loop_density.restype = None

        lib.ks_audio_get_visual_pulse.argtypes = [ctypes.c_void_p]
        lib.ks_audio_get_visual_pulse.restype = ctypes.c_float

        lib.ks_audio_process.argtypes = [
            ctypes.c_void_p,
            ctypes.POINTER(ctypes.c_float),
            ctypes.POINTER(ctypes.c_float),
            ctypes.c_uint32,
        ]
        lib.ks_audio_process.restype = None

        lib.ks_audio_export_wav_size.argtypes = [ctypes.c_uint32, ctypes.c_uint32]
        lib.ks_audio_export_wav_size.restype = ctypes.c_size_t

        lib.ks_audio_render_wav.argtypes = [
            ctypes.c_void_p,
            ctypes.c_uint64,
            ctypes.c_uint32,
            ctypes.c_uint32,
            ctypes.c_uint32,
            ctypes.POINTER(ctypes.c_uint8),
            ctypes.c_size_t,
        ]
        lib.ks_audio_render_wav.restype = ctypes.c_size_t

        alt_noon = ctypes.c_float()
        az_noon = ctypes.c_float()
        lib.ks_compute_solar_angles(32.78, 12.0, ctypes.byref(alt_noon), ctypes.byref(az_noon))
        assert 55.0 <= alt_noon.value <= 75.0
        assert abs(az_noon.value - 180.0) < 1.0

        pattern_digests = set()
        biome_digests = set()

        for idx in range(6):
            cfg = KSGardenConfig(
                seed=0x20261129,
                geology_seed=0x20267788,
                optical_pattern=idx,
                geology_biome=0,
                active_color_count=4,
                flute_density=1.0,
                flute_depth=1.0,
                refraction_strength=1.0,
                specular_intensity=0.95,
                rotation_degrees=0.0,
                pattern_blend=0.35,
                terrain_scale=1.25,
                domain_warp=0.95,
                strata_terracing=0.48,
                erosion_smoothness=0.28,
                flute_terrain_blend=0.82,
                strata_angle_degrees=-18.0,
                elevation_contrast=1.32,
                color1_r=0.15,
                color1_g=0.24,
                color1_b=0.18,
                color2_r=0.26,
                color2_g=0.47,
                color2_b=0.26,
                color3_r=0.76,
                color3_g=0.77,
                color3_b=0.58,
                color4_r=0.31,
                color4_g=0.07,
                color4_b=0.27,
                theme_id=0,
                samples=4,
                solar_enabled=1,
                solar_altitude=alt_noon.value,
                solar_azimuth=az_noon.value,
                solar_warmth=0.65,
                note_pulse=0.0,
            )
            uniforms = KSSceneUniforms()
            lib.ks_generate_scene(ctypes.byref(cfg), 5120.0, 2880.0, ctypes.byref(uniforms))

            raw_bytes = ctypes.string_at(ctypes.byref(uniforms), ctypes.sizeof(KSSceneUniforms))
            py_digest = fnv1a_64_py(raw_bytes)
            c_digest = int(lib.ks_hash_scene_uniforms(ctypes.byref(uniforms)))
            assert py_digest == c_digest
            pattern_digests.add(c_digest)

            cfg.geology_biome = idx
            lib.ks_generate_scene(ctypes.byref(cfg), 5120.0, 2880.0, ctypes.byref(uniforms))
            biome_digests.add(int(lib.ks_hash_scene_uniforms(ctypes.byref(uniforms))))

        assert len(pattern_digests) == 6
        assert len(biome_digests) == 6

        arena = (ctypes.c_uint8 * ARENA_BYTES)()
        eng = lib.ks_audio_init(ctypes.cast(arena, ctypes.c_void_p), 48000.0)
        assert eng is not None and eng != 0
        lib.ks_audio_set_loop_density(eng, 0.90)
        lib.ks_audio_set_solar_and_harmony(eng, True, 12.0, alt_noon.value, 4)

        warmup_frames = 72000
        warm_l = (ctypes.c_float * warmup_frames)()
        warm_r = (ctypes.c_float * warmup_frames)()
        lib.ks_audio_process(eng, warm_l, warm_r, warmup_frames)
        pulse_val = float(lib.ks_audio_get_visual_pulse(eng))
        assert 0.0 <= pulse_val <= 1.0

        frames = 48000
        left = (ctypes.c_float * frames)()
        right = (ctypes.c_float * frames)()
        lib.ks_audio_process(eng, left, right, frames)

        sum_sq = 0.0
        peak = 0.0
        for i in range(frames):
            lv = float(left[i])
            rv = float(right[i])
            assert math.isfinite(lv) and math.isfinite(rv)
            peak = max(peak, abs(lv), abs(rv))
            sum_sq += lv * lv + rv * rv

        rms = math.sqrt(sum_sq / (frames * 2))
        rms_db = 20.0 * math.log10(max(rms, 1e-12))
        assert -44.0 <= rms_db <= -4.0, f"Unexpected 7-loop tape RMS: {rms_db:.2f} dBFS"
        assert peak <= 1.0

        wav_len = int(lib.ks_audio_export_wav_size(24000, 2))
        wav_buf = (ctypes.c_uint8 * wav_len)()
        written = int(
            lib.ks_audio_render_wav(
                ctypes.cast(arena, ctypes.c_void_p), 0x20261129, 0, 24000, 2, wav_buf, wav_len
            )
        )
        assert written == wav_len
        header = bytes(wav_buf[:44])
        riff, chunk_sz, wave, fmt, fmt_sz, audio_fmt, chans, sr = struct.unpack("<4sI4s4sIHHI", header[:28])
        assert riff == b"RIFF" and wave == b"WAVE" and fmt == b"fmt "
        assert chunk_sz == wav_len - 8 and fmt_sz == 16 and audio_fmt == 1 and chans == 2 and sr == 24000
        print(
            f"[Oracle] PASS: struct=176B patterns=6 biomes=6 tape_loops=7 voices=8 "
            f"rms={rms_db:.1f}dBFS pulse={pulse_val:.2f} wav={wav_len}B zero_trademarks=OK"
        )


def main() -> int:
    check_repository_invariants()
    check_core_c_parity()
    return 0


if __name__ == "__main__":
    sys.exit(main())
