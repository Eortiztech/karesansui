# Architectural Tradeoffs (`TRADEOFFS.md`)

1. **Tiled `RGBA16Float` Unified-Memory Export vs. Single-Pass Giant Command Buffer:**
   * Rendering `5120×2880` (`14.7 MP`) with `4×` rotated-grid supersampling evaluates `~59M` refractive heightmap/dispersion samples. Splitting offscreen export into `4..8` horizontal `MTLScissorRect` command buffers keeps per-command-buffer GPU execution well inside macOS WindowServer watchdog limits while reading back directly from `.storageModeShared` unified memory without an extra blit staging buffer.
2. **Event-Driven `MTKView` (`isPaused = true`, `enableSetNeedsDisplay = true`) vs. Continuous 120 FPS Loop:**
   * Because the fluted-glass landscape is a contemplative composition while the ambient soundscape evolves continuously on CoreAudio, pausing `MTKView` between parameter/note-pulse updates drops idle GPU power draw toward **0 W** while keeping interactive parameter scrubbing instantaneous.
3. **Zero-Malloc ISO C17 7-Loop Tape & 8-Voice Synth vs. External Audio Frameworks:**
   * Rather than pulling in heavy modulation matrices or third-party DSP dependencies, `CoreC` implements a dedicated `768 KB`-arena generative ambient synthesizer (7 incommensurable virtual tape loops + 5 felt-piano/electric-tine voices + 3 stereo-unison wavetable pad voices + dual-tap tape delay + `4×4` Hadamard hall reverb). This guarantees `O(1)` real-time callback determinism, sub-1% CPU utilization, and a clean, auditable MIT codebase.
