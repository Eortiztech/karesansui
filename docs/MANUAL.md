# Karesansui v2.0 — User Manual

**Open-License Freeware (MIT) · Apple Silicon Native (`arm64` M1 and later, macOS 14.0+)**  
**Author:** Eric Luis Ortiz ([LinkedIn](https://www.linkedin.com/in/eortiztech/) · [GitHub](https://github.com/Eortiztech))  
**Companion Generative Music App:** [**Rubberoom**](https://github.com/Eortiztech/rubberoom)

---

## 1. System Requirements & M1 Air (16 GB) Optimization

* **Processor:** Apple Silicon (`M1`, `M2`, `M3`, `M4` and later — native `arm64`).
* **Operating System:** `macOS 14.0` (Sonoma) or later.
* **Memory & Thermal Budget:** Engineered specifically for fanless **16 GB unified-memory M1 Air** systems:
  * **0 W Idle GPU:** The live `MTKView` viewport pauses automatically between parameter changes (`isPaused = true`), drawing **0% GPU** when idle.
  * **Streaming 64-Row Strip Export:** Lossless 16-bit PNG exports convert GPU `RGBA16Float` textures in small 64-row strips rather than full-frame duplicate arrays, saving over `300 MB` of peak unified RAM during `5K` and `6K` renders.
  * **Decoupled Audio Process:** The generative tape-loop synthesizer has been separated into its own standalone freeware application, [**Rubberoom**](https://github.com/Eortiztech/rubberoom), keeping `Karesansui.app` 100% focused on optical wallpaper rendering with zero background audio threads.

---

## 2. Modern Original Styles vs. Nature Landscapes

Use the **Modern | Nature** segmented switch in the top toolbar (or Module 1: **Surface & Landscape**, `⇧⌘M` / `⇧⌘N`) to switch between both visual lineages:

### A. Modern Original Styles (`⇧⌘M`)
1. **Split Prism:** Sleek angled color-block planes sliced into crisp, stair-stepped optical glass facets with zero fractal rock noise.
2. **Monolith Glass:** Pure architectural vertical and angled fluted-glass panels over luminous studio color fields.
3. **Ma Sanctuary:** Smooth minimalist sanctuary ribbons parting around deep `#000000` negative-space channels.

### B. Nature Landscape Biomes (`⇧⌘N`)
1. **Volcanic Basalt & Caldera:** Terraced obsidian ridges and deep caldera fissures.
2. **Aeolian Sand Dunes:** Wind-sculpted asymmetric desert crests and leeward shadow slopes.
3. **Karst Limestone Terraces:** Stepped contour pools and travertine ledges.
4. **Glacial Fjord & Pack Ice:** Polygonal crystalline plates and dark channels.
5. **Sedimentary Canyon Strata:** Tectonically folded geological fault bands.
6. **Coastal Tide Flats (*Ma*):** Minimalist tidal sandbars and serene dark channels.

> **Tip (`⌘G` — Randomize Surface / Landscape):** Clicking **Randomize Modern Layout** or **Randomize Landscape** (`⌘G`) generates a fresh surface formation while keeping your chosen **Pigment Harmony** locked.

---

## 3. Optical Glass Patterns (Module 2)

Choose between **6 zero-ring optical fluted-glass refraction modes** (`⌘R` randomizes):
1. **Linear Flutes:** Classic parallel cylindrical architectural glass ribs.
2. **Cross-Reeded:** Orthogonal intersecting prismatic diamond glass.
3. **Wave Moiré:** Dual phase-shifted angled interference silk gratings.
4. **Herringbone:** Precision chevron pleated architectural glass.
5. **Curl Flow:** Smooth divergence-free 2D laminar streamlines (zero concentric rings).
6. **Macro Fresnel:** Wide sweeping parabolic cylindrical lens bands.

---

## 4. Pigment Harmony & Crisp Color Separation (Module 3)

* **420-Combination Archive:** Browse or search `#001`–`#348` (**Series I**) and `#349`–`#420` (**Series II**) by number, English pigment name, or Japanese name, or press `⇧⌘R` for a smooth animated random draw.
* **Active Color Zones (`1`–`4` + `dice`):** Select exactly how many separated pigment channels appear in the composition.
* **Color Separation Slider (`0%`–`100%`, default `88%`):**
  * High values (`80%`–`100%`) partition `color1`, `color2`, `color3`, and `color4` into **razor-crisp, unmuddied chromatic zones** refracted through water-clear crystal glass.
  * Lower values (`0%`–`40%`) soften zone boundaries into gentle atmospheric transitions.

---

## 5. 24-Hour Solar Arc & Exports (Modules 4 & 5)

* **Dynamic Solar Mode:** Scrub the `00:00`–`23:59` sun timeline or click **Play Solar** to preview Dawn, Solar Noon, Dusk, and Night shadows across Dallas, Portland, Kyoto, or Equatorial latitudes.
* **Display Presets (`⌘1`–`⌘4`):**
  * `Laptop 16:10` (`2560×1600` — native M1 Air Retina resolution, `⌘2`)
  * `Desktop 5K` (`5120×2880`, `⌘1`)
  * `Mobile Portrait` (`1206×2622` with optional Lock Screen safe-zone guide, `⌘3`)
  * `Reference 6K` (`6016×3384`, `⌘4`)
* **Exports:**
  * **Export PNG (`⌘E`):** Lossless 16-bit RGB PNG (`4×` RGSS supersampling).
  * **Solar `.heic` (`⇧⌘D`):** Native macOS multi-frame Dynamic Desktop `.heic` (`apple_desktop:solar` XMP metadata).
  * **All 3 Screen Sizes (`⇧⌘E`):** Batch exports matched `5K` + `2560×1600` + `Mobile Portrait` 16-bit PNGs.
  * **Set as Desktop Wallpaper (`⇧⌘W`):** Automatically detects your active display's exact native pixel resolution and applies the rendered 16-bit PNG immediately.

---

## 6. Modular Workspace Customization

* **Collapse / Expand:** Click any module header to fold or expand its controls.
* **Drag to Reorder:** Drag any module card header up or down inside the `.ultraThinMaterial` inspector.
* **Pop Out Utility Panels (`pip.exit`):** Detach any module into a floating `NSPanel` window; closing the panel automatically docks it back into the inspector.
* **Reset Layout (`⌘0`):** Restores all 5 modules to the default minimalist layout.
