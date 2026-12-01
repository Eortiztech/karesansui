# Ubiquitous Domain Language (`glossary.md`)

> **Rule:** Every noun defined here appears verbatim across `CoreC` headers (`snake_case`), `shader_types.h` (`PascalCase` / `snake_case` fields), Swift 6 actors/views (`PascalCase` / `camelCase`), and macOS UI labels.

---

## Core Domain Nouns

| Term | C Identifier (`CoreC`) | Metal / Shared Identifier | Swift Identifier | Definition |
| :--- | :--- | :--- | :--- | :--- |
| **Garden Config** | `ks_garden_config_t` | — | `GardenConfig` | User-selected Optical Glass Pattern, Procedural Geological Biome, 4-channel Pigment Harmony, and 24-hour Solar parameters (`seed`, `geologySeed`, `opticalPattern`, `geologyBiome`, `terrainScale`, `domainWarp`, `strataTerracing`, `erosionSmoothness`, `fluteTerrainBlend`). |
| **Optical Pattern** | `KSOpticalPattern` | `KSOpticalPattern` | `OpticalPattern` | Six zero-ring fluted-glass & optical interference modes: `linearFlutes`, `crossReeded`, `waveMoire`, `herringbone`, `curlStreamlines`, and `macroFresnel`. |
| **Geology Biome** | `KSGeologyBiome` | `KSGeologyBiome` | `GeologyBiome` | Six two-pass domain-warped geological terrain generators: `volcanicBasalt`, `aeolianDunes`, `karstTerraces`, `glacialFjord`, `sedimentaryStrata`, and `coastalTideFlats`. |
| **Scene Uniforms** | `KSSceneUniforms` | `KSSceneUniforms` | `KSSceneUniforms` | 176-byte (`11 * 16`, 16-byte-aligned) C/Metal uniform block carrying 4 linear RGB pigment colors (`color1..color4`), optical flute & geological morphology scalars, and 24-hour solar angles. |
| **Workspace Module** | — | — | `WorkspaceModuleID` / `WorkspaceLayoutManager` | Six collapsible (`DisclosureGroup`), drag-reorderable, pop-out (`NSPanel`) inspector modules persisted in `UserDefaults`. |
| **Pigment Harmony Catalog** | — | `HarmonyPalette` | `PigmentHarmonyCatalog` | Complete 420-combination mineral & botanical pigment archive (`#001`–`#348` Series I + `#349`–`#420` Series II) with proportional color weights (`65–75%` base, `20–30%` wave, `5–10%` rim accent). |
| **Solar Trajectory** | `ks_compute_solar_angles` | `solar_altitude` / `solar_azimuth` | `SolarCalculator` | Deterministic spherical-astronomy solver mapping `(latitude_deg, solar_hour)` to solar altitude (`-30.0°..+75.0°`) and clockwise-from-North azimuth (`0.0°..360.0°`). |
| **Solar Dynamic HEIC** | — | — | `SolarHEICExporter` | Multi-frame 10-bit HEIC container (`AVFileType.heic`) carrying macOS `apple_desktop:solar` XMP Base64 binary `PropertyList` (`si` + `ap`). |
| **Audio Arena** | `ks_audio_arena_t` | — | `KS_AUDIO_ARENA_BYTES` | Caller-owned `786,432`-byte (`768 KB`) contiguous heap memory backing the 7-loop asynchronous tape & 8-voice ambient synthesizer (`0` real-time `malloc`/`free` calls). |
| **Tape-Loop Engine** | `ks_audio_engine_t` | `note_pulse` | `AmbientSynthPlayerProtocol` | 7-track incommensurable tape-loop (`17.8s..37.3s`) + 8-voice felt-piano, electric tine & unison pad synthesizer with dual-tap tape delay and `~6.5s` Hadamard hall/shimmer reverb. |
| **Garden Coordinator** | — | — | `GardenCoordinator` | Swift 6 actor mediating `CoreC` uniform generation, offscreen 16-bit Metal exports, Solar Dynamic `.heic` containers, desktop wallpaper assignment, and WAV loop rendering. |
