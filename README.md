# Karesansui (`枯山水`) — v1.8

[![CI](https://github.com/Eortiztech/karesansui/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/Eortiztech/karesansui/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![macOS DMG](https://img.shields.io/badge/macOS_15+-Drag_%26_Drop_.dmg-success)](https://github.com/Eortiztech/karesansui/releases/latest)

**Minimalist Apple Silicon Metal procedural geology & fluted-glass wallpaper studio featuring 6 zero-ring optical refraction patterns, 6 tectonic geological biomes, a 420-combination mineral & botanical pigment harmony catalog, 24-hour Solar Dynamic `.heic` exporter, modular desktop workspace, and a 7-track asynchronous tape-loop ambient synthesizer.**

![Karesansui Procedural Geology & Optical Fluted-Glass Render](docs/assets/karesansui_hero.png)

---

## Overview

`Karesansui` is a zero-dependency native macOS application (`Karesansui.app`) and reproducible command-line renderer (`karesansui-cli`) engineered in **ISO C17**, **Metal 3.1**, and **Swift 6** (`SwiftUI` + `AppKit` + `CoreAudio`).

### Design Philosophy: Sculptural Geology, Prismatic Optics & Functionalist Restraint

Drawing from mid-century functionalist grid discipline, architectural fluted glass, and translucent optical refraction:

1. **6 Zero-Ring Optical Glass & Interference Patterns (`KSOpticalPattern`):**
   * *Architectural Linear Flutes*, *Cross-Reeded Prismatic Glass*, *Wave-Interference Moiré*, *Herringbone / Chevron Ribbing*, *Organic Streamlines (Divergence-Free 2D Curl)*, and *Macro Lens Fresnel Bands*—rendered with chromatic Snell refraction, Beer-Lambert optical thickness absorption, and zero concentric circle artifacts.
2. **6 Procedural Geological Landscape Biomes (`KSGeologyBiome`):**
   * Two-pass tectonic domain-warped FBM, ridged multifractals, Voronoi `F2 - F1` ice plates, and stepped contour terraces across *Volcanic Basalt & Caldera*, *Aeolian Sand Dunes*, *Karst Limestone Terraces*, *Glacial Fjord & Pack Ice*, *Sedimentary Canyon Strata*, and *Coastal Tide Flats (Ma)*.
   * **Independent Landscape Randomizer (`⌘G`):** Generates fresh geological formations, fault angles, warp turbulence, and terracing while keeping your active pigment harmony locked.
3. **Modular 6-Card Desktop Workspace (`90%+` Live Metal Viewport):**
   * Unified macOS toolbar paired with 6 collapsible (`DisclosureGroup`), drag-reorderable, `.ultraThinMaterial` inspector modules—each capable of popping out into a native floating `NSPanel` utility window or resetting cleanly with `⌘0`.
4. **420-Combination Archival Pigment Harmony Catalog & 24-Hour Solar `.heic`:**
   * **348 Series I (`#001`–`#348`)** + **72 Series II (`#349`–`#420`)** mineral & botanical pigment combinations rendered with proportional color weights (`65–75%` atmospheric base, `20–30%` refracted wave, `5–10%` specular glint), live 24-hour solar trajectory (`apple_desktop:solar` XMP multi-frame `.heic`), and lossless 16-bit PNG exports (`Desktop 5K`, `Laptop 16:10`, `Mobile Portrait`, `Reference 6K`).

---

## Why I Built This — And the Story Behind Its "Big Brother" Synth

I've been an audio and systems engineer since 2005, spending my days designing acoustic spaces and AV infrastructure and my nights experimenting with synthesizers, single-sample sound design, and real-time DSP on Apple Silicon.

Alongside this project, I have been developing a much larger, closed-source macOS Standalone and **AUv3 Instrument Plugin** synthesizer built around a 5-voice rotating hybrid architecture, zero-delay feedback filters, harmonic wavefolding, a 1024-stage bucket-brigade physical-modeling resonator, MPE expression, and per-voice analog thermal drift.

When `Karesansui` started out as a silent GPU fluted-glass wallpaper experiment, looking at raked ridges and geological strata on screen without sound felt unfinished—a real dry-landscape courtyard isn't silent; it breathes. I didn't want to open-source the full commercial plugin DSP engine (or bloat a meditative desktop tool with complex modulation matrices and aggressive wavefolders). Instead, I took the same strict real-time discipline—zero heap allocations on the audio thread, lock-free atomic state transitions, and warm analog-inspired filtering—and distilled a **simplified, open-source "little brother" ambient synthesizer** in pure ISO C17 (`Sources/CoreC/tape_loop_synth.c`) built for one purpose: **effortless calm**.

---

## Inside the Asynchronous 7-Track Tape-Loop & 8-Voice Ambient Engine

Audio playback is isolated behind `AmbientSynthPlayerProtocol`, supporting both an optional symbol-stripped `Frameworks/ExternalSynthPlayer.xcframework` binary slot (`external_synth_player_abi.h`) and the built-in zero-malloc MIT **Asynchronous 7-Loop Tape & Felt-Piano Engine** (`768 KB` pre-allocated arena):

1. **7 Incommensurable Virtual Tape Loops (`TapeLoopEngine`):**
   * Runs 7 asynchronous virtual tape loops at prime and fractional cycle durations (`17.8s`, `20.1s`, `23.5s`, `25.9s`, `29.9s`, `31.8s`, `37.3s`) with a `70–85%` stochastic probability gate and on-demand **Reseed Loops (`shuffle`)** button so sustained tones, 2-note intervals, and sparse 3-note phrases naturally cluster, harmonize, and drift apart without a rigid 4/4 grid.
2. **8-Voice Split Timbral Layering + Tape Delay & `~6.5s` Hall/Shimmer Reverb:**
   * **5 Warm Felt-Piano & Electric Tine Bell Voices** (`±3 cents` tape wow/flutter, zero-delay trapezoidal 24 dB/oct SVF) + **3 Tape-Saturated Stereo-Unison Pad Bed Voices** routed through an asynchronous `375ms` / `530ms` dual-tap tape delay, stereo chorus, and `~6.5s` damped `4×4` Hadamard hall/shimmer reverb.
3. **Curated Modal Scales & Audiovisual Coupling:**
   * *Mixolydian Drift*, *Lydian Suspended*, *Hirajōshi Pentatonic*, and *Dorian Nocturne* coupled to the 24-hour solar arc, active pigment channel count, and gentle flute specular `note_pulse`.

---

## Quick Install & Keyboard Shortcuts

1. Download **`Karesansui-macOS-arm64.dmg`** from the [**Latest GitHub Release**](https://github.com/Eortiztech/karesansui/releases/latest) and drag **`Karesansui.app`** to **`Applications`**.
2. Keyboard shortcuts:
   * `⌘G`: Randomize procedural geological landscape (keeps pigment harmony locked)
   * `⇧⌘R`: Random Series I & II pigment harmony (smooth `60/120fps` transition)
   * `⌘R`: Randomize optical glass pattern & asynchronous tape loops (`⌘Z` / `⇧⌘Z` Undo/Redo)
   * `⌘0`: Reset modular inspector & dock floating `NSPanel` windows to default minimalist layout
   * `⌘1` / `⌘2` / `⌘3` / `⌘4`: Switch `Desktop 5K`, `Laptop 16:10`, `Mobile Portrait`, and `Reference 6K` framing
   * `⌘E`: Export lossless 16-bit PNG (`NSSavePanel`)
   * `⇧⌘D`: Export 24-Hour macOS Solar Dynamic `.heic` wallpaper
   * `⇧⌘I`: Export Mobile Portrait Solar Frame Set (`1206×2622`)
   * `⌥⌘P`: Play / Mute generative ambient soundscape

---

## System Architecture

```mermaid
flowchart TD
    UI["AppUI (90% MTKView Canvas + 6-Module Collapsible / Floating NSPanel Workspace)"]
    ENG["AppEngine (GeologyBiome + OpticalPattern + PigmentHarmonyCatalog 420 + GardenCoordinator)"]
    METAL["ComputeMetal (6 Optical Patterns + 6 Domain-Warped Biomes + SolarHEICExporter)"]
    COREC["CoreC (ISO C17 176B Scene & Astronomy Solver + Zero-Malloc 7-Loop Tape Synth)"]
    HW_GPU["Apple Silicon GPU (.storageModeShared Unified Memory)"]
    HW_AUD["CoreAudio Real-Time Render Thread (AVAudioSourceNode)"]

    UI -->|"Geology, Optics, Pigment Harmony & Solar Arc"| ENG
    UI -->|"120fps Smooth Interpolated Draw"| METAL
    ENG -->|"ks_generate_scene / ks_compute_solar_angles"| COREC
    ENG -->|"16-Bit PNG & Dynamic .heic Export"| METAL
    ENG -->|"Lock-Free C11 Atomics"| HW_AUD
    HW_AUD -->|"O(1) ks_audio_process"| COREC
    METAL -->|"176-Byte Aligned Uniforms"| HW_GPU
```

---

## CLI Usage & Build From Source

```bash
# Run full 4-stage verification gate (SwiftLint + Offline Metal + ASan/UBSan + Python Oracle)
just verify

# Render Volcanic Basalt + Curl Streamlines in Pigment Harmony #397 (5K 16-bit PNG or 16-frame Solar .heic)
swift run -c release karesansui-cli --harmony 397 --biome volcanic --pattern curl --preset desktop5k --out ./volcanic_5k.png
swift run -c release karesansui-cli --harmony 348 --biome karst --pattern reeded --lat kyoto --frames 16 --heic ./karst_solar.heic

# Package signed Karesansui.app + CLI into dist/Karesansui-macOS-arm64.dmg
just dmg
```

---

## Author & License

Engineered by **Eric Luis Ortiz** ([LinkedIn](https://www.linkedin.com/in/eortiztech/) · [GitHub](https://github.com/Eortiztech)).  
Released under the [MIT License](LICENSE).
