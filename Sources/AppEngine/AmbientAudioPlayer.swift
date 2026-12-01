import AVFoundation
import CoreC
import Foundation

/// Thread-safe, ARC-managed wrapper keeping the pre-allocated 768 KB CoreC audio arena alive
/// for the exact lifetime of both the UI controller and any active CoreAudio render block,
/// without materializing a large struct temporary on Swift's 512 KB cooperative thread stack.
private final class AudioArenaBox: Sendable {
    let rawArenaAddress: UInt
    let engineAddress: UInt

    init(sampleRate: Float) {
        let byteSize = Int(KS_AUDIO_ARENA_BYTES)
        let rawPtr = UnsafeMutableRawPointer.allocate(byteCount: byteSize, alignment: 16)
        rawPtr.initializeMemory(as: UInt8.self, repeating: 0, count: byteSize)
        let typedPtr = rawPtr.assumingMemoryBound(to: ks_audio_arena_t.self)
        self.rawArenaAddress = UInt(bitPattern: rawPtr)
        if let eng = ks_audio_init(typedPtr, sampleRate) {
            self.engineAddress = UInt(bitPattern: eng)
        } else {
            self.engineAddress = 0
        }
    }

    deinit {
        if let rawPtr = UnsafeMutableRawPointer(bitPattern: rawArenaAddress) {
            rawPtr.deallocate()
        }
    }
}

/// Built-in open-source Asynchronous 7-Track Tape-Loop + 8-Voice Felt-Piano & Pad Engine.
@MainActor
public final class AmbientAudioPlayer: AmbientSynthPlayerProtocol {
    private let audioEngine = AVAudioEngine()
    private var sourceNode: AVAudioSourceNode?
    private let arenaBox: AudioArenaBox
    public private(set) var isRunning: Bool = false

    public var backendDisplayName: String {
        "Asynchronous 7-Loop Tape & Felt-Piano Engine"
    }

    public var currentVisualPulse: Float {
        guard let eng = OpaquePointer(bitPattern: arenaBox.engineAddress) else {
            return 0.0
        }
        return ks_audio_get_visual_pulse(eng)
    }

    public init() {
        let mixerFormat = audioEngine.mainMixerNode.outputFormat(forBus: 0)
        let sampleRate = mixerFormat.sampleRate > 8_000 ? Float(mixerFormat.sampleRate) : 48_000.0
        self.arenaBox = AudioArenaBox(sampleRate: sampleRate)
    }

    /// Constructed inside a `nonisolated` static context so Swift 6 never infers `@MainActor`
    /// isolation or injects `_swift_task_checkIsolatedSwift` onto CoreAudio's real-time IO thread.
    nonisolated private static func makeRealtimeSourceNode(
        format: AVAudioFormat,
        retainedBox: AudioArenaBox
    ) -> AVAudioSourceNode {
        let engineAddr = retainedBox.engineAddress
        return AVAudioSourceNode(format: format) { _, _, frameCount, audioBufferList -> OSStatus in
            let ablPointer = UnsafeMutableAudioBufferListPointer(audioBufferList)
            guard
                ablPointer.count >= 2,
                let leftRaw = ablPointer[0].mData,
                let rightRaw = ablPointer[1].mData,
                let eng = OpaquePointer(bitPattern: engineAddr)
            else {
                return noErr
            }
            _ = retainedBox.rawArenaAddress
            let leftPtr = leftRaw.assumingMemoryBound(to: Float.self)
            let rightPtr = rightRaw.assumingMemoryBound(to: Float.self)
            ks_audio_process(eng, leftPtr, rightPtr, frameCount)
            return noErr
        }
    }

    public func start(config: GardenConfig, volume: Float, loopDensity: Float, isPlaying: Bool) {
        let angles = config.currentSolarAngles
        let pitchSeed = config.seed ^ UInt64(config.harmonyCombinationId &* 0x9E37)
        updateScene(seed: pitchSeed, theme: config.theme)
        updateSolarAndHarmony(
            solarEnabled: config.solarEnabled,
            solarHour: config.solarHour,
            solarAltitude: angles.altitude,
            activeColorCount: config.activeColorCount
        )
        setLoopDensity(loopDensity)
        setLevel(volume: volume, isPlaying: isPlaying)

        guard !isRunning, arenaBox.engineAddress != 0 else {
            return
        }

        let mixer = audioEngine.mainMixerNode
        let outFormat = mixer.outputFormat(forBus: 0)
        let sampleRate = outFormat.sampleRate > 8_000 ? outFormat.sampleRate : 48_000.0
        guard let stereoFormat = AVAudioFormat(
            standardFormatWithSampleRate: sampleRate,
            channels: 2
        ) else {
            return
        }

        let node = Self.makeRealtimeSourceNode(format: stereoFormat, retainedBox: arenaBox)
        audioEngine.attach(node)
        audioEngine.connect(node, to: mixer, format: stereoFormat)
        sourceNode = node

        do {
            try audioEngine.start()
            isRunning = true
        } catch {
            fputs("[Karesansui Audio] AVAudioEngine start failed: \(error)\n", stderr)
            isRunning = false
        }
    }

    public func stop() {
        guard isRunning else {
            return
        }
        audioEngine.stop()
        isRunning = false
    }

    public func updateScene(seed: UInt64, theme: LightingTheme) {
        guard let eng = OpaquePointer(bitPattern: arenaBox.engineAddress) else {
            return
        }
        ks_audio_set_scene(eng, seed, theme.rawValue)
    }

    public func updateSolarAndHarmony(
        solarEnabled: Bool,
        solarHour: Float,
        solarAltitude: Float,
        activeColorCount: Int
    ) {
        guard let eng = OpaquePointer(bitPattern: arenaBox.engineAddress) else {
            return
        }
        ks_audio_set_solar_and_harmony(
            eng,
            solarEnabled,
            solarHour,
            solarAltitude,
            UInt32(min(max(activeColorCount, 1), 4))
        )
    }

    public func setLoopDensity(_ density: Float) {
        guard let eng = OpaquePointer(bitPattern: arenaBox.engineAddress) else {
            return
        }
        ks_audio_set_loop_density(eng, density)
    }

    public func reseedLoops(seed: UInt64) {
        guard let eng = OpaquePointer(bitPattern: arenaBox.engineAddress) else {
            return
        }
        ks_audio_reseed_loops(eng, seed)
    }

    public func setLevel(volume: Float, isPlaying: Bool) {
        guard let eng = OpaquePointer(bitPattern: arenaBox.engineAddress) else {
            return
        }
        ks_audio_set_level(eng, volume, isPlaying)
    }

    public func noteOn(midiNote: Int32, velocity: Float) {
        guard let eng = OpaquePointer(bitPattern: arenaBox.engineAddress) else {
            return
        }
        ks_audio_note_on(eng, midiNote, velocity)
    }

    public func noteOff(midiNote: Int32) {
        guard let eng = OpaquePointer(bitPattern: arenaBox.engineAddress) else {
            return
        }
        ks_audio_note_off(eng, midiNote)
    }
}
