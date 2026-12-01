# Ubiquitous Domain Language (`glossary.md`)

> **Rule:** Every noun defined here appears verbatim across `CoreC` headers (`snake_case`), `shader_types.h` (`PascalCase` / `snake_case` fields), Swift 6 actors/views (`PascalCase` / `camelCase`), and macOS UI labels.

---

## Core Domain Nouns

| Term | C Identifier (`CoreC`) | Metal / Shared Identifier | Swift Identifier | Definition |
| :--- | :--- | :--- | :--- | :--- |
| **Garden Config** | `ks_garden_config_t` | — | `GardenConfig` | User-selected Optical Glass Pattern, Modern/Nature Surface, Pigment Separation, and 24-hour Solar parameters (`seed`, `geologySeed`, `opticalPattern`, `geologyBiome`, `colorSeparation`). |
| **Surface Category** | — | — | `SurfaceCategory` | Top-level grouping switching between `modernOriginal` (`3` architectural studio styles) and `natureLandscapes` (`6` geological biomes). |
| **Optical Pattern** | `KSOpticalPattern` | `KSOpticalPattern` | `OpticalPattern` | Six zero-ring fluted-glass & optical interference modes: `linearFlutes`, `crossReeded`, `waveMoire`, `herringbone`, `curlStreamlines`, and `macroFresnel`. |
| **Surface / Biome** | `KSGeologyBiome` | `KSGeologyBiome` | `GeologyBiome` | Nine surface models: 6 Nature Biomes (`0..5`) + 3 Modern Original Studio Styles (`6..8`: `modernSplitPrism`, `modernMonolith`, `modernMaSanctuary`). |
| **Color Separation** | `color_separation` | `color_separation` | `colorSeparation` | `[0.0, 1.0]` control governing crispness between pure, unmuddied pigment zones behind water-clear crystal glass. |
| **Scene Uniforms** | `KSSceneUniforms` | `KSSceneUniforms` | `KSSceneUniforms` | 176-byte (`11 * 16`, 16-byte-aligned) C/Metal uniform block shared across C17, Metal 3.1, and Swift 6. |
| **Workspace Module** | — | — | `WorkspaceModuleID` / `WorkspaceLayoutManager` | Five collapsible (`DisclosureGroup`), drag-reorderable, pop-out (`NSPanel`) inspector modules persisted in `UserDefaults`. |
| **Pigment Harmony Catalog** | — | `HarmonyPalette` | `PigmentHarmonyCatalog` | Complete 420-combination mineral & botanical pigment archive (`#001`–`#348` Series I + `#349`–`#420` Series II). |
| **Solar Dynamic HEIC** | — | — | `SolarHEICExporter` | Multi-frame HEIC container (`AVFileType.heic`) carrying macOS `apple_desktop:solar` XMP Base64 binary `PropertyList` (`si` + `ap`). |
