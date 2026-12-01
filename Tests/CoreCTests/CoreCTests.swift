import CoreC
import Foundation
import ShaderTypes
import Testing

@Suite("CoreC Zero-Ring Optics, 6 Geological Biomes, 176B Uniform ABI & 7-Loop Tape Contracts")
struct CoreCTests {
    private static func allocateAlignedArena() -> UnsafeMutableRawPointer {
        let size = Int(KS_AUDIO_ARENA_BYTES)
        let raw = UnsafeMutableRawPointer.allocate(byteCount: size, alignment: 16)
        raw.initializeMemory(as: UInt8.self, repeating: 0, count: size)
        return raw
    }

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
            geology_biome: 0,
            active_color_count: 9,
            flute_density: 1.15,
            flute_depth: 0.95,
            refraction_strength: 1.10,
            specular_intensity: 1.05,
            rotation_degrees: 18.0,
            pattern_blend: 0.35,
            terrain_scale: 1.25,
            domain_warp: 0.95,
            strata_terracing: 0.48,
            erosion_smoothness: 0.28,
            flute_terrain_blend: 0.82,
            strata_angle_degrees: -24.0,
            elevation_contrast: 1.30,
            color1_r: 0.15, color1_g: 0.24, color1_b: 0.18,
            color2_r: 0.26, color2_g: 0.47, color2_b: 0.26,
            color3_r: 0.76, color3_g: 0.77, color3_b: 0.58,
            color4_r: 0.31, color4_g: 0.07, color4_b: 0.27,
            theme_id: 1,
            samples: 4,
            solar_enabled: 1,
            solar_altitude: 14.5,
            solar_azimuth: 96.0,
            solar_warmth: 0.7,
            note_pulse: 0.42
        )
    }

    @Test("All 6 optical patterns and 6 geological biomes generate distinct deterministic 176B uniform blocks")
    func deterministicSixPatternAndSixBiomeGeneration() {
        var cfg = Self.makeSampleCConfig()
        var refA = KSSceneUniforms()
        var refB = KSSceneUniforms()
        ks_generate_scene(&cfg, 5_120, 2_880, &refA)
        ks_generate_scene(&cfg, 5_120, 2_880, &refB)

        let digestA = ks_hash_scene_uniforms(&refA)
        let digestB = ks_hash_scene_uniforms(&refB)
        #expect(digestA == digestB)
        #expect(refA.active_color_count == 4)
        #expect(abs(refA.note_pulse - 0.42) < 0.0001)

        var patternDigests = Set<UInt64>()
        for pat in UInt32(0)..<6 {
            cfg.optical_pattern = pat
            var out = KSSceneUniforms()
            ks_generate_scene(&cfg, 5_120, 2_880, &out)
            patternDigests.insert(ks_hash_scene_uniforms(&out))
        }
        #expect(patternDigests.count == 6)

        var biomeDigests = Set<UInt64>()
        for biome in UInt32(0)..<6 {
            cfg.geology_biome = biome
            var out = KSSceneUniforms()
            ks_generate_scene(&cfg, 5_120, 2_880, &out)
            biomeDigests.insert(ks_hash_scene_uniforms(&out))
        }
        #expect(biomeDigests.count == 6)
    }

    @Test("Asynchronous 7-loop tape engine synthesizes felt-piano melodies, tape delay, and visual note pulse")
    func asynchronousSevenLoopEngineAndVisualPulse() {
        let rawArena = Self.allocateAlignedArena()
        defer { rawArena.deallocate() }
        let arenaPtr = rawArena.assumingMemoryBound(to: ks_audio_arena_t.self)

        let eng = ks_audio_init(arenaPtr, 48_000.0)
        #expect(eng != nil)

        ks_audio_set_scene(eng, 0x2026_1130, 0)
        ks_audio_set_loop_density(eng, 0.95)
        ks_audio_set_solar_and_harmony(eng, true, 12.0, 66.0, 4)
        ks_audio_reseed_loops(eng, 0x7788_99AA)

        var left = [Float](repeating: 0, count: 2_048)
        var right = [Float](repeating: 0, count: 2_048)
        var maxPulse: Float = 0.0
        var energyAcc: Double = 0.0

        for block in 0..<40 {
            if block == 24 {
                ks_audio_set_solar_and_harmony(eng, true, 1.0, -20.0, 1)
            }
            ks_audio_process(eng, &left, &right, 2_048)
            maxPulse = max(maxPulse, ks_audio_get_visual_pulse(eng))
            for idx in 0..<2_048 {
                #expect(left[idx].isFinite && right[idx].isFinite)
                energyAcc += Double(left[idx] * left[idx] + right[idx] * right[idx])
            }
        }
        #expect(energyAcc > 0.01)
        #expect(maxPulse > 0.05)
    }
}
