# Karesansui (`枯山水`) — v2.0

[![CI](https://github.com/Eortiztech/karesansui/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/Eortiztech/karesansui/actions/workflows/ci.yml)
[![License: MIT Freeware](https://img.shields.io/badge/License-MIT_Open_Freeware-blue.svg)](LICENSE)
[![macOS 14+ M1 Native](https://img.shields.io/badge/macOS_14+_Apple_Silicon_M1+-Drag_%26_Drop_.dmg-success)](https://github.com/Eortiztech/karesansui/releases/latest)

**Open-license freeware Apple Silicon (`M1+`, `macOS 14.0+`, 16 GB-optimized) optical fluted-glass wallpaper studio uniting sleek Modern Original architectural glass styles with 6 procedural Nature Landscape biomes, crisp unmuddied Color Separation across 420 pigment harmonies, and 24-hour Solar Dynamic `.heic` export.**

> **User Manual:** Read the complete [**Karesansui v2.0 User Manual (`docs/MANUAL.md`)**](docs/MANUAL.md).  
> **Companion Ambient Music Studio:** Looking for the generative 7-loop tape & felt-piano synthesizer? It now lives as its own standalone open-license freeware macOS app: [**Rubberoom (`Eortiztech/rubberoom`)**](https://github.com/Eortiztech/rubberoom).

![Karesansui Modern Split Prism & Geological Optical Glass Render](docs/assets/karesansui_hero.png)

---

## Highlights in v2.0

1. **Both Modern Original & Nature Landscape Models (`⇧⌘M` / `⇧⌘N`):**
   * **Modern Original (`3` Architectural Studio Styles):** *Split Prism* (crisp angled color-block planes sliced by optical ribs), *Monolith Glass* (pure vertical/angled studio panels), and *Ma Sanctuary* (smooth laminar ribbons & `#000000` negative space—zero fractal rock noise).
   * **Nature Landscapes (`6` Procedural Biomes):** *Volcanic Basalt & Caldera*, *Aeolian Sand Dunes*, *Karst Limestone Terraces*, *Glacial Fjord & Pack Ice*, *Sedimentary Canyon Strata*, and *Coastal Tide Flats*.
2. **Crisp Color Separation (Zero Muddy Cross-Blending):**
   * Water-clear crystal Snell refraction and hue-preserving tone mapping keep `color1`, `color2`, `color3`, and `color4` in **vivid, sharply separated chromatic zones**, tunable live with the **Color Separation (`0%–100%`)** slider across all **420 Series I & Series II pigment harmonies**.
3. **6 Zero-Ring Optical Glass Patterns:**
   * *Linear Flutes*, *Cross-Reeded Prismatic*, *Wave-Interference Moiré*, *Herringbone / Chevron*, *Organic Curl Streamlines*, and *Macro Lens Fresnel Bands*.
4. **Engineered for Fanless M1 Air (16 GB Unified Memory, `macOS 14.0+`):**
   * Event-driven `0 W` idle `MTKView`, native `2560×1600` (`16:10`) Retina default framing, 64-row streaming 16-bit PNG export (saving `>300 MB` RAM on 5K/6K exports), and zero background audio threads.

---

## Quick Install & Keyboard Shortcuts

1. Download **`Karesansui-macOS-arm64.dmg`** from [**Releases**](https://github.com/Eortiztech/karesansui/releases/latest) and drag **`Karesansui.app`** to **`Applications`**.
2. Essential shortcuts (full guide in [**`docs/MANUAL.md`**](docs/MANUAL.md)):
   * `⇧⌘M` / `⇧⌘N`: Switch **Modern Original** vs. **Nature Landscapes**
   * `⌘G`: Randomize surface or landscape (keeps pigment harmony locked)
   * `⇧⌘R`: Random 420-catalog pigment harmony
   * `⌘R`: Randomize optical glass pattern
   * `⌘0`: Reset modular 5-card inspector & dock floating `NSPanel` windows
   * `⌘1` / `⌘2` / `⌘3` / `⌘4`: `Desktop 5K`, `Laptop 16:10 (2560×1600)`, `Mobile Portrait`, `Reference 6K`
   * `⌘E` / `⇧⌘D` / `⇧⌘W`: Export 16-bit PNG / Export 24h Solar `.heic` / Set Desktop Wallpaper

---

## CLI Usage & Build From Source

```bash
# Run full 4-stage verification gate (SwiftLint + Offline Metal + ASan/UBSan + Python Oracle)
just verify

# Render Modern Split Prism with crisp 92% color separation at native 2560x1600 M1 16:10 resolution
swift run -c release karesansui-cli --biome modern --pattern linear --harmony 1 --separation 0.92 --preset laptop --out ./modern_prism.png

# Render Volcanic Basalt + Curl Streamlines in 5K 16-bit PNG
swift run -c release karesansui-cli --biome volcanic --pattern curl --harmony 214 --separation 0.88 --preset desktop5k --out ./volcanic_5k.png

# Package signed Karesansui.app + CLI into dist/Karesansui-macOS-arm64.dmg
just dmg
```

---

## Open-License Freeware

`Karesansui` is free, open-source software engineered by **Eric Luis Ortiz** ([LinkedIn](https://www.linkedin.com/in/eortiztech/) · [GitHub](https://github.com/Eortiztech)) and distributed as **Open-License Freeware** under the permissive [MIT License](LICENSE).
