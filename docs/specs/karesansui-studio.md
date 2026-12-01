# Specification: Karesansui Interactive Studio & CLI (`karesansui-studio.md`)

## 1. Functional Scope

1. **Procedural Geological & Optical Glass Generation:**
   - **Randomize Landscape (`Cmd+G`)** mutates the two-pass domain-warped geological heightfield (`geologySeed`, biome, warp, scale, terracing, strata angle) while keeping the active pigment harmony locked.
   - **Randomize Optical Pattern (`Cmd+R`)** updates the optical seed, switches zero-ring fluted-glass refraction modes, and reseeds the 7 asynchronous tape loops with `UndoManager` history.
2. **Four Curated Modal Scales:**
   - `Mixolydian Drift` (`0`), `Lydian Suspended` (`1`), `Hirajōshi Pentatonic` (`2`), and `Dorian Nocturne` (`3`).
3. **Lossless Exports & Desktop Integration:**
   - **16-Bit RGB PNG Presets:** `Desktop 5K (5120×2880)`, `Laptop 16:10 (2560×1600)`, `Mobile Portrait (1206×2622)`, and `Reference 6K (6016×3384)`.
   - **One-Click Set as Desktop Wallpaper:** Renders 5K 16-bit PNG at 4× RGSS to `~/Pictures/Karesansui/` and applies it via `NSWorkspace.shared.setDesktopImageURL`.
   - **Ambient WAV Loop Export:** Renders a seamless stereo 16-bit PCM `.wav` loop (`30s` / `45s`) offline via `CoreC`.
