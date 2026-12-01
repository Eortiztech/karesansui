# Architectural Tradeoffs (`TRADEOFFS.md`)

1. **64-Row Streaming `RGBA16Float` Strip Conversion for 16 GB M1 Systems:**
   * Converting a `5120×2880` or `6016×3384` `RGBA16Float` texture via full-frame intermediate arrays spikes over `320 MB` of unified memory. `MetalPipeline` reads `MTLTexture` rows in a reusable `64`-row strip buffer (`< 3 MB`) and renders multi-frame `.heic` keyframes directly into compact 8-bit sRGB `CGImage`s inside `autoreleasepool` blocks, keeping memory pressure minimal on 16 GB Apple Silicon systems.
2. **Event-Driven `MTKView` (`isPaused = true`, `0 W` Idle GPU) on Fanless M1 Hardware:**
   * Pausing `MTKView` between user interactions drops idle GPU utilization to **0%**, while solar-cycle playback dynamically uses `1×` sampling during animation and `2×` sampling at rest (`4×` RGSS on export).
3. **Separated Companion Synth App (`Rubberoom`):**
   * Extracting the zero-malloc C17 7-loop tape & 8-voice ambient synthesizer into standalone [**Rubberoom**](https://github.com/Eortiztech/rubberoom) keeps `Karesansui.app` completely free of background CoreAudio threads while giving the generative music system its own dedicated open-license freeware instrument.
