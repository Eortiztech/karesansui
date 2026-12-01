# ADR 0001: Zen Native macOS Architecture & Clean-Room Generative Audio

- **Status:** Accepted
- **Date:** 2026-11-29
- **Author:** Eric Luis Ortiz (`https://www.linkedin.com/in/eortiztech/`)

---

## Context

`Karesansui` pairs an interactive Apple Silicon Metal fluted-glass Japanese dry-landscape (*karesansui*) visual renderer with a calm, seed-synchronized generative ambient soundscape and lossless 16-bit desktop wallpaper export.

Two strict engineering constraints govern the design:
1. **Zero-Bloat Native Performance:** Real-time audio callbacks cannot tolerate garbage collection, ARC locks, or heap allocations, while 5K 4x-supersampled optical ray refraction requires native Metal unified memory (`MTLResourceOptions.storageModeShared`).
2. **Clean-Room Open-Source Synth Isolation:** The ambient synthesizer must be purpose-built from first principles in pure ISO C17 as a lightweight, calm meditative sound generator (harmonic sine/triangle drone + pentatonic bell droplets + filtered courtyard breeze + Schroeder reverb), keeping proprietary commercial/private synthesizer DSP engines completely separate.

## Decision

1. **`CoreC` (`Sources/CoreC/`):** Pure ISO C17 module owning deterministic SplitMix64 *Ma* stone layout synthesis (`ks_generate_scene`) and the zero-malloc, lock-free generative calm audio engine (`ks_audio_init`, `ks_audio_configure`, `ks_audio_process`, `ks_audio_write_wav_16bit`).
2. **`ComputeMetal` (`Sources/ComputeMetal/`):** Shared 16-byte-aligned `shader_types.h` (`KSStoneInstance`, `KSSceneUniforms`), offline-verified `kernels.metal` implementing composite heightmap normals, Snell RGB chromatic dispersion, Beer-Lambert smoked glass absorption, GGX glints, and ACES tonemapping, plus `MetalPipeline.swift` for live `MTKView` drawing and tiled 16-bit RGB PNG export.
3. **`AppEngine` (`Sources/AppEngine/`):** Swift 6 strict-concurrency coordinator (`GardenCoordinator`), `AVAudioEngine` `AVAudioSourceNode` real-time host (`AmbientAudioPlayer`), and `NSWorkspace` desktop wallpaper integration.
4. **`AppUI` & `KaresansuiCLI` (`Sources/AppUI/`, `Sources/KaresansuiCLI/`):** Native macOS SwiftUI + AppKit split-view studio (`Karesansui.app`) and reproducible headless CLI (`karesansui-cli`).
