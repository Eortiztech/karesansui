import AVFoundation
import CoreC
import Darwin
import Foundation

/// Abstract IP-isolated ambient audio playback contract so AppUI and Metal never depend on DSP internals.
@MainActor
public protocol AmbientSynthPlayerProtocol: AnyObject {
    var isRunning: Bool { get }
    var backendDisplayName: String { get }
    var currentVisualPulse: Float { get }

    func start(config: GardenConfig, volume: Float, loopDensity: Float, isPlaying: Bool)
    func stop()
    func updateScene(seed: UInt64, theme: LightingTheme)
    func updateSolarAndHarmony(
        solarEnabled: Bool,
        solarHour: Float,
        solarAltitude: Float,
        activeColorCount: Int
    )
    func setLoopDensity(_ density: Float)
    func reseedLoops(seed: UInt64)
    func setLevel(volume: Float, isPlaying: Bool)
    func noteOn(midiNote: Int32, velocity: Float)
    func noteOff(midiNote: Int32)
}

/// Thread-safe function table resolved from an optional symbol-stripped `ExternalSynthPlayer.xcframework`.
private final class ExternalSynthBinaryBridgeBox: @unchecked Sendable {
    let dylibHandle: UnsafeMutableRawPointer?
    let playerContext: UnsafeMutableRawPointer?
    let initFn: synth_player_init_fn
    let destroyFn: synth_player_destroy_fn?
    let noteOnFn: synth_player_note_on_fn
    let noteOffFn: synth_player_note_off_fn
    let setSolarFn: synth_player_set_solar_params_fn
    let renderStereoFn: synth_player_render_stereo_fn

    var gainBits: UInt32 = 580
    var isPlayingFlag: Bool = true

    init?(sampleRate: Float) {
        let candidatePaths: [String] = [
            Bundle.main.privateFrameworksPath.map { "\($0)/ExternalSynthPlayer.framework/ExternalSynthPlayer" } ?? "",
            "@executable_path/../Frameworks/ExternalSynthPlayer.framework/ExternalSynthPlayer"
        ].filter { !$0.isEmpty }

        var loadedHandle: UnsafeMutableRawPointer?
        for path in candidatePaths {
            if let handle = dlopen(path, RTLD_NOW | RTLD_LOCAL) {
                loadedHandle = handle
                break
            }
        }
        guard let handle = loadedHandle else {
            return nil
        }

        guard
            let symInit = dlsym(handle, "player_init"),
            let symOn = dlsym(handle, "player_note_on"),
            let symOff = dlsym(handle, "player_note_off"),
            let symSolar = dlsym(handle, "player_set_solar_params"),
            let symRender = dlsym(handle, "player_render_stereo")
        else {
            dlclose(handle)
            return nil
        }

        self.dylibHandle = handle
        self.initFn = unsafeBitCast(symInit, to: synth_player_init_fn.self)
        if let symDestroy = dlsym(handle, "player_destroy") {
            self.destroyFn = unsafeBitCast(symDestroy, to: synth_player_destroy_fn.self)
        } else {
            self.destroyFn = nil
        }
        self.noteOnFn = unsafeBitCast(symOn, to: synth_player_note_on_fn.self)
        self.noteOffFn = unsafeBitCast(symOff, to: synth_player_note_off_fn.self)
        self.setSolarFn = unsafeBitCast(symSolar, to: synth_player_set_solar_params_fn.self)
        self.renderStereoFn = unsafeBitCast(symRender, to: synth_player_render_stereo_fn.self)

        guard let ctx = self.initFn(sampleRate) else {
            dlclose(handle)
            return nil
        }
        self.playerContext = UnsafeMutableRawPointer(ctx)
    }

    deinit {
        if let ctx = playerContext {
            destroyFn?(OpaquePointer(ctx))
        }
        if let handle = dylibHandle {
            dlclose(handle)
        }
    }
}

/// Optional binary-slot player driving a symbol-stripped `ExternalSynthPlayer.xcframework` when installed.
@MainActor
public final class ExternalSynthBinaryPlayer: AmbientSynthPlayerProtocol {
    private let audioEngine = AVAudioEngine()
    private var sourceNode: AVAudioSourceNode?
    private let bridgeBox: ExternalSynthBinaryBridgeBox
    private var currentMood: LightingTheme = .kyotoMoss
    public private(set) var isRunning: Bool = false
    public private(set) var currentVisualPulse: Float = 0.0

    public var backendDisplayName: String {
        "External Synth Binary Engine"
    }

    public init?() {
        let mixerFormat = audioEngine.mainMixerNode.outputFormat(forBus: 0)
        let sr = mixerFormat.sampleRate > 8_000 ? Float(mixerFormat.sampleRate) : 48_000.0
        guard let resolved = ExternalSynthBinaryBridgeBox(sampleRate: sr) else {
            return nil
        }
        self.bridgeBox = resolved
    }

    nonisolated private static func makeBinaryRealtimeNode(
        format: AVAudioFormat,
        retainedBox: ExternalSynthBinaryBridgeBox
    ) -> AVAudioSourceNode {
        let renderFn = retainedBox.renderStereoFn
        let rawCtx = retainedBox.playerContext
        return AVAudioSourceNode(format: format) { _, _, frameCount, audioBufferList -> OSStatus in
            let abl = UnsafeMutableAudioBufferListPointer(audioBufferList)
            guard
                abl.count >= 2,
                let leftRaw = abl[0].mData,
                let rightRaw = abl[1].mData,
                let ctx = rawCtx
            else {
                return noErr
            }
            let leftPtr = leftRaw.assumingMemoryBound(to: Float.self)
            let rightPtr = rightRaw.assumingMemoryBound(to: Float.self)
            if !retainedBox.isPlayingFlag {
                leftPtr.update(repeating: 0, count: Int(frameCount))
                rightPtr.update(repeating: 0, count: Int(frameCount))
                return noErr
            }
            renderFn(OpaquePointer(ctx), leftPtr, rightPtr, frameCount)
            let gain = Float(retainedBox.gainBits) * 0.001
            for idx in 0..<Int(frameCount) {
                leftPtr[idx] *= gain
                rightPtr[idx] *= gain
            }
            return noErr
        }
    }

    public func start(config: GardenConfig, volume: Float, loopDensity: Float, isPlaying: Bool) {
        let angles = config.currentSolarAngles
        currentMood = config.theme
        setLoopDensity(loopDensity)
        setLevel(volume: volume, isPlaying: isPlaying)
        updateSolarAndHarmony(
            solarEnabled: config.solarEnabled,
            solarHour: config.solarHour,
            solarAltitude: angles.altitude,
            activeColorCount: config.activeColorCount
        )
        guard !isRunning else { return }

        let mixer = audioEngine.mainMixerNode
        let sr = mixer.outputFormat(forBus: 0).sampleRate > 8_000
            ? mixer.outputFormat(forBus: 0).sampleRate
            : 48_000.0
        guard let stereoFormat = AVAudioFormat(standardFormatWithSampleRate: sr, channels: 2) else {
            return
        }
        let node = Self.makeBinaryRealtimeNode(format: stereoFormat, retainedBox: bridgeBox)
        audioEngine.attach(node)
        audioEngine.connect(node, to: mixer, format: stereoFormat)
        sourceNode = node

        do {
            try audioEngine.start()
            isRunning = true
            noteOn(midiNote: 49, velocity: 0.70)
        } catch {
            isRunning = false
        }
    }

    public func stop() {
        guard isRunning else { return }
        audioEngine.stop()
        isRunning = false
    }

    public func updateScene(seed: UInt64, theme: LightingTheme) {
        currentMood = theme
        noteOn(midiNote: Int32(48 + (seed % 7)), velocity: 0.65)
    }

    public func updateSolarAndHarmony(
        solarEnabled: Bool,
        solarHour: Float,
        solarAltitude: Float,
        activeColorCount: Int
    ) {
        guard let ctx = bridgeBox.playerContext else { return }
        let alt = solarEnabled ? solarAltitude : 22.0
        bridgeBox.setSolarFn(
            OpaquePointer(ctx),
            solarHour,
            alt,
            Int32(min(max(activeColorCount, 1), 4)),
            Int32(currentMood.rawValue)
        )
    }

    public func setLoopDensity(_ density: Float) {
        _ = density
    }

    public func reseedLoops(seed: UInt64) {
        noteOn(midiNote: Int32(49 + (seed % 8)), velocity: 0.62)
    }

    public func setLevel(volume: Float, isPlaying: Bool) {
        let clamped = min(max(volume, 0.0), 1.0)
        bridgeBox.gainBits = UInt32(clamped * 1_000.0)
        bridgeBox.isPlayingFlag = isPlaying
    }

    public func noteOn(midiNote: Int32, velocity: Float) {
        guard let ctx = bridgeBox.playerContext else { return }
        bridgeBox.noteOnFn(OpaquePointer(ctx), midiNote, velocity)
    }

    public func noteOff(midiNote: Int32) {
        guard let ctx = bridgeBox.playerContext else { return }
        bridgeBox.noteOffFn(OpaquePointer(ctx), midiNote)
    }
}

/// Factory resolving `ExternalSynthPlayer.xcframework` if installed, or the built-in MIT 7-Loop Tape Engine.
public enum AmbientSynthFactory {
    @MainActor
    public static func makeDefaultPlayer() -> any AmbientSynthPlayerProtocol {
        if let binaryPlayer = ExternalSynthBinaryPlayer() {
            return binaryPlayer
        }
        return AmbientAudioPlayer()
    }
}
