import AppEngine
@preconcurrency import AppKit
@preconcurrency import Foundation
import UniformTypeIdentifiers

extension StudioViewModel {
    public func exportSelectedPresetInteractive() {
        let preset = selectedPreset
        let dims = preset.dimensions
        let combo = activeCombination
        let hexSeed = String(config.seed, radix: 16, uppercase: true)

        let panel = NSSavePanel()
        panel.title = "Export 16-Bit PNG — \(preset.title) (\(dims.width)×\(dims.height))"
        panel.allowedContentTypes = [.png]
        panel.canCreateDirectories = true
        panel.nameFieldStringValue = "Karesansui_Harmony\(combo.id)_\(preset.fileSlug)_\(hexSeed).png"

        guard panel.runModal() == .OK, let targetURL = panel.url else { return }

        let snapshot = config
        isBusy = true
        statusMessage = "Rendering \(dims.width)×\(dims.height) 16-bit PNG (4× RGSS)…"

        Task {
            do {
                try await coordinator.exportWallpaperPNG(
                    config: snapshot,
                    width: dims.width,
                    height: dims.height,
                    samples: 4,
                    to: targetURL
                )
                self.statusMessage = "Exported 16-bit PNG: \(targetURL.lastPathComponent)"
            } catch {
                self.statusMessage = "Export failed: \(error)"
            }
            self.isBusy = false
        }
    }

    public func exportAllThreeSizesInteractive() {
        let panel = NSOpenPanel()
        panel.title = "Choose Folder for Matched 3-Screen Set (Desktop 5K + Laptop 16:10 + Mobile Portrait)"
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.canCreateDirectories = true
        panel.prompt = "Export All 3 Sizes"

        guard panel.runModal() == .OK, let folderURL = panel.url else { return }

        let snapshot = config
        isBusy = true
        statusMessage = "Batch rendering Desktop 5K, Laptop 16:10 & Mobile Portrait (16-bit PNGs)…"

        Task {
            do {
                let urls = try await coordinator.exportMatchedThreeScreenSet(
                    config: snapshot,
                    into: folderURL
                )
                self.statusMessage = "Saved matched \(urls.count)-screen 16-bit set to \(folderURL.lastPathComponent)"
            } catch {
                self.statusMessage = "Batch export failed: \(error)"
            }
            self.isBusy = false
        }
    }

    public func setAsDesktopWallpaper() {
        let snapshot = config
        isBusy = true
        statusMessage = "Rendering 5K 16-bit wallpaper for macOS Desktop…"

        Task {
            do {
                let savedURL = try await coordinator.applyAsDesktopWallpaper(config: snapshot)
                self.statusMessage = "Applied desktop wallpaper (\(savedURL.lastPathComponent))"
            } catch {
                self.statusMessage = "Wallpaper update failed: \(error)"
            }
            self.isBusy = false
        }
    }

    public func exportCalmAudioLoopInteractive() {
        let hexSeed = String(config.seed, radix: 16, uppercase: true)
        let panel = NSSavePanel()
        panel.title = "Export Seamless Ambient WAV Loop (45s)"
        panel.allowedContentTypes = [.wav]
        panel.canCreateDirectories = true
        panel.nameFieldStringValue = "Karesansui_Ambient_\(hexSeed).wav"

        guard panel.runModal() == .OK, let targetURL = panel.url else { return }

        let snapshot = config
        isBusy = true
        statusMessage = "Synthesizing seamless 48 kHz stereo ambient WAV loop…"

        Task {
            do {
                try await coordinator.exportAmbientWAV(
                    config: snapshot,
                    durationSeconds: 45,
                    sampleRate: 48_000,
                    to: targetURL
                )
                self.statusMessage = "Saved ambient WAV loop: \(targetURL.lastPathComponent)"
            } catch {
                self.statusMessage = "WAV export failed: \(error)"
            }
            self.isBusy = false
        }
    }

    public func toggleDayCyclePlayback() {
        if isPlayingDayCycle {
            stopDayCyclePlayback()
            statusMessage = "Paused solar cycle at \(SolarCalculator.formattedClock(hour: config.solarHour))"
            return
        }

        config.solarEnabled = true
        isPlayingDayCycle = true
        statusMessage = "Playing 24-hour solar arc (\(config.latitudePreset.title))…"

        dayCycleTask?.cancel()
        dayCycleTask = Task { @MainActor [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(16))
                guard let self, self.isPlayingDayCycle else { break }
                var nextHour = self.config.solarHour + 0.035
                if nextHour >= 24.0 {
                    nextHour -= 24.0
                }
                self.config.solarHour = nextHour
            }
        }
    }

    public func stopDayCyclePlayback() {
        isPlayingDayCycle = false
        dayCycleTask?.cancel()
        dayCycleTask = nil
    }

    public func exportSolarDynamicHEICInteractive() {
        stopDayCyclePlayback()
        let targetPreset: WallpaperPreset = (selectedPreset == .laptop16x10) ? .laptop16x10 : .desktop5K
        let dims = targetPreset.dimensions
        let frames = solarFrameCount.rawValue
        let combo = activeCombination

        let panel = NSSavePanel()
        panel.title = "Export macOS Solar Dynamic Wallpaper (.heic) — \(dims.width)×\(dims.height)"
        panel.allowedContentTypes = [.heic]
        panel.canCreateDirectories = true
        panel.nameFieldStringValue = "Karesansui_Harmony\(combo.id)_Solar_\(frames)f.heic"

        guard panel.runModal() == .OK, let targetURL = panel.url else { return }

        var snapshot = config
        snapshot.solarEnabled = true
        isBusy = true
        statusMessage = "Rendering \(frames)-frame Solar Dynamic .heic (\(dims.width)×\(dims.height))…"

        Task {
            do {
                try await coordinator.exportSolarDynamicHEIC(
                    config: snapshot,
                    frameCount: frames,
                    width: dims.width,
                    height: dims.height,
                    samples: 2,
                    to: targetURL
                )
                self.statusMessage = "Saved Solar Dynamic .heic (\(frames) frames): \(targetURL.lastPathComponent)"
            } catch {
                self.statusMessage = "Dynamic .heic export failed: \(error)"
            }
            self.isBusy = false
        }
    }

    public func exportMobileSolarFramesInteractive() {
        stopDayCyclePlayback()
        let frames = solarFrameCount.rawValue
        let combo = activeCombination

        let panel = NSOpenPanel()
        panel.title = "Choose Folder for Mobile Portrait Solar Frame Set (\(frames) PNGs)"
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.canCreateDirectories = true
        panel.prompt = "Export Solar Frames"

        guard panel.runModal() == .OK, let parentURL = panel.url else { return }

        let subDir = parentURL.appendingPathComponent(
            "Karesansui_Harmony\(combo.id)_MobilePortrait_Solar_\(frames)f",
            isDirectory: true
        )
        var snapshot = config
        snapshot.solarEnabled = true
        isBusy = true
        statusMessage = "Rendering \(frames) Mobile Portrait (1206×2622) solar keyframes…"

        Task {
            do {
                let urls = try await coordinator.exportMobileSolarFrameSet(
                    config: snapshot,
                    frameCount: frames,
                    samples: 2,
                    into: subDir
                )
                self.statusMessage = "Saved \(urls.count) Mobile Solar frames -> \(subDir.lastPathComponent)"
            } catch {
                self.statusMessage = "Mobile solar export failed: \(error)"
            }
            self.isBusy = false
        }
    }
}
