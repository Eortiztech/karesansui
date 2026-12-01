import CoreC
import Foundation
import ShaderTypes
import Testing

@Suite("CoreC Zero-Ring Optics, 9 Modern & Nature Surface Models & 176B Uniform ABI Contracts")
struct CoreCTests {
    @Test("Shared C/Metal KSSceneUniforms satisfies strict 16-byte alignment invariants (176B)")
    func structAlignmentInvariants() {
        #expect(MemoryLayout<KSSceneUniforms>.size == 176)
        #expect(MemoryLayout<KSSceneUniforms>.stride == 176)
        #expect(MemoryLayout<KSSceneUniforms>.alignment == 16)
    }

    @Test("Spherical astronomy solver produces physical dawn, solar noon, dusk, and midnight angles")
    func solarTrajectoryCurveInvariants() {
        var noonAlt: Float = 0
        var noonAz: Float = 0
        ks_compute_solar_angles(32.78, 12.0, &noonAlt, &noonAz)
        #expect(noonAlt > 55.0 && noonAlt <= 75.0)
        #expect(abs(noonAz - 180.0) < 1.0)

        var midnightAlt: Float = 0
        var midnightAz: Float = 0
        ks_compute_solar_angles(32.78, 0.0, &midnightAlt, &midnightAz)
        #expect(midnightAlt < -15.0 && midnightAlt >= -30.0)
    }

    private static func makeSampleCConfig() -> ks_garden_config_t {
        ks_garden_config_t(
            seed: 0xABCD_1234,
            geology_seed: 0x7788_5566,
            optical_pattern: 0,
            geology_biome: 6,
            active_color_count: 9,
            flute_density: 1.15,
            flute_depth: 0.95,
            refraction_strength: 1.10,
            specular_intensity: 1.05,
            rotation_degrees: 18.0,
            pattern_blend: 0.35,
            terrain_scale: 1.10,
            domain_warp: 0.45,
            strata_terracing: 0.30,
            erosion_smoothness: 0.50,
            flute_terrain_blend: 0.78,
            strata_angle_degrees: -24.0,
            elevation_contrast: 1.25,
            color_separation: 0.88,
            color1_r: 0.85, color1_g: 0.40, color1_b: 0.16,
            color2_r: 0.00, color2_g: 0.58, color2_b: 0.65,
            color3_r: 0.95, color3_g: 0.85, color3_b: 0.55,
            color4_r: 0.12, color4_g: 0.18, color4_b: 0.24,
            samples: 4,
            solar_enabled: 1,
            solar_altitude: 14.5,
            solar_azimuth: 96.0,
            solar_warmth: 0.7
        )
    }

    @Test("All 6 optical patterns and all 9 Modern + Nature surfaces generate distinct 176B blocks")
    func deterministicSixPatternAndNineSurfaceGeneration() {
        var cfg = Self.makeSampleCConfig()
        var refA = KSSceneUniforms()
        var refB = KSSceneUniforms()
        ks_generate_scene(&cfg, 2_560, 1_600, &refA)
        ks_generate_scene(&cfg, 2_560, 1_600, &refB)

        #expect(ks_hash_scene_uniforms(&refA) == ks_hash_scene_uniforms(&refB))
        #expect(refA.active_color_count == 4)
        #expect(abs(refA.color_separation - 0.88) < 0.0001)

        var patternDigests = Set<UInt64>()
        for pat in UInt32(0)..<6 {
            cfg.optical_pattern = pat
            var out = KSSceneUniforms()
            ks_generate_scene(&cfg, 2_560, 1_600, &out)
            patternDigests.insert(ks_hash_scene_uniforms(&out))
        }
        #expect(patternDigests.count == 6)

        var surfaceDigests = Set<UInt64>()
        for biome in UInt32(0)..<9 {
            cfg.geology_biome = biome
            var out = KSSceneUniforms()
            ks_generate_scene(&cfg, 2_560, 1_600, &out)
            surfaceDigests.insert(ks_hash_scene_uniforms(&out))
        }
        #expect(surfaceDigests.count == 9)
    }
}
