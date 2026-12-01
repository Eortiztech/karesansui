#!/usr/bin/env python3
"""Deterministic Ground-Truth & Zero-Trademark Clean-Room Oracle for Karesansui v2.0."""

from __future__ import annotations

import ctypes
import pathlib
import re
import subprocess
import sys
import tempfile

REPO_ROOT = pathlib.Path(__file__).resolve().parent.parent

FORBIDDEN_EXTS = {".js", ".ts", ".jsx", ".tsx", ".xcodeproj", ".xcworkspace"}
FORBIDDEN_FILES = {"package.json", "package-lock.json", "yarn.lock", "pnpm-lock.yaml"}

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
        ("color_separation", ctypes.c_float),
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
        ("color_separation", ctypes.c_float),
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
        ("samples", ctypes.c_uint32),
        ("solar_enabled", ctypes.c_uint32),
        ("solar_altitude", ctypes.c_float),
        ("solar_azimuth", ctypes.c_float),
        ("solar_warmth", ctypes.c_float),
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

        alt_noon = ctypes.c_float()
        az_noon = ctypes.c_float()
        lib.ks_compute_solar_angles(32.78, 12.0, ctypes.byref(alt_noon), ctypes.byref(az_noon))
        assert 55.0 <= alt_noon.value <= 75.0
        assert abs(az_noon.value - 180.0) < 1.0

        pattern_digests = set()
        surface_digests = set()

        for pat in range(6):
            cfg = KSGardenConfig(
                seed=0x20261129,
                geology_seed=0x20267788,
                optical_pattern=pat,
                geology_biome=6,
                active_color_count=4,
                flute_density=1.0,
                flute_depth=1.0,
                refraction_strength=1.0,
                specular_intensity=0.90,
                rotation_degrees=0.0,
                pattern_blend=0.30,
                terrain_scale=1.0,
                domain_warp=0.25,
                strata_terracing=0.20,
                erosion_smoothness=0.50,
                flute_terrain_blend=0.75,
                strata_angle_degrees=-18.0,
                elevation_contrast=1.20,
                color_separation=0.88,
                color1_r=0.85,
                color1_g=0.40,
                color1_b=0.16,
                color2_r=0.00,
                color2_g=0.58,
                color2_b=0.65,
                color3_r=0.95,
                color3_g=0.85,
                color3_b=0.55,
                color4_r=0.12,
                color4_g=0.18,
                color4_b=0.24,
                samples=4,
                solar_enabled=1,
                solar_altitude=alt_noon.value,
                solar_azimuth=az_noon.value,
                solar_warmth=0.65,
            )
            uniforms = KSSceneUniforms()
            lib.ks_generate_scene(ctypes.byref(cfg), 2560.0, 1600.0, ctypes.byref(uniforms))

            raw_bytes = ctypes.string_at(ctypes.byref(uniforms), ctypes.sizeof(KSSceneUniforms))
            py_digest = fnv1a_64_py(raw_bytes)
            c_digest = int(lib.ks_hash_scene_uniforms(ctypes.byref(uniforms)))
            assert py_digest == c_digest
            pattern_digests.add(c_digest)

        for surface_id in range(9):
            cfg.geology_biome = surface_id
            uniforms = KSSceneUniforms()
            lib.ks_generate_scene(ctypes.byref(cfg), 2560.0, 1600.0, ctypes.byref(uniforms))
            surface_digests.add(int(lib.ks_hash_scene_uniforms(ctypes.byref(uniforms))))

        assert len(pattern_digests) == 6
        assert len(surface_digests) == 9
        print(
            "[Oracle] PASS: struct=176B patterns=6 surfaces=9(6_nature+3_modern) "
            "m1_target=macOS14+ zero_trademarks=OK"
        )


def main() -> int:
    check_repository_invariants()
    check_core_c_parity()
    return 0


if __name__ == "__main__":
    sys.exit(main())
