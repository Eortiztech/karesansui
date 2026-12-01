# Specification: 24-Hour Solar Dynamic Wallpaper Engine (`solar-dynamic-wallpaper.md`)

## 1. Overview
Adds physically inspired 24-hour solar lighting, ray-marched heightfield shadows, interactive real-time sun scrubbing, native macOS Dynamic Desktop `.heic` export (`apple_desktop:solar`), and matched Mobile Portrait (`1206×2622`) time-of-day 16-bit PNG keyframe sets.

## 2. Spherical Astronomy & Metal Lighting
- `CoreC` (`ks_compute_solar_angles`) solves solar declination, hour angle, altitude (`-30.0°..+75.0°`), and clockwise azimuth (`0.0°..360.0°`) with zero heap allocations.
- `ComputeMetal` (`evaluateSolarState` + `computeSolarShadow`) computes the 3D directional sun/moon vector, marches along the composite geological + optical flute heightfield for elongated low-angle shadows, and modulates color temperature across Dawn/Golden Hour (`#E6A856`), Solar Noon, Dusk/Blue Hour, and Night (`#000000` OLED).

## 3. Native macOS Dynamic `.heic` & Mobile Solar Frame Sets
- `SolarHEICExporter` uses `ImageIO` (`CGImageDestinationCreateWithURL`, `AVFileType.heic.rawValue`) + `CGImageMetadataCreateMutable` to register `http://ns.apple.com/namespace/1.0/` (`apple_desktop:solar`) on frame `0` with Base64-encoded binary `PropertyList` (`si` + `ap`).
- `GardenCoordinator.exportMobileSolarFrameSet` renders numbered `1206×2622` 16-bit PNG keyframes (`01_Night.png` .. `16_Night.png`) inside `autoreleasepool` blocks.
