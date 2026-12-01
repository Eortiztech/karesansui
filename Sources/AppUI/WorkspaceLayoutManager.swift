import Foundation
import Observation

/// Six independent, collapsible, reorderable, and pop-out studio inspector modules.
public enum WorkspaceModuleID: String, CaseIterable, Identifiable, Codable, Sendable {
    case geology
    case optics
    case pigmentHarmony
    case solarLight
    case soundscape
    case screenExport

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .geology:        return "Geological Environment"
        case .optics:         return "Optical Glass Pattern"
        case .pigmentHarmony: return "Archival Pigment Palette"
        case .solarLight:     return "Solar & Atmospheric Light"
        case .soundscape:     return "Generative Tape Soundscape"
        case .screenExport:   return "Display Framing & Export"
        }
    }

    public var headerBadge: String {
        switch self {
        case .geology:        return "GEOLOGICAL ENVIRONMENT"
        case .optics:         return "OPTICAL GLASS PATTERN"
        case .pigmentHarmony: return "ARCHIVAL PIGMENT PALETTE"
        case .solarLight:     return "SOLAR & ATMOSPHERIC LIGHT"
        case .soundscape:     return "GENERATIVE TAPE SOUNDSCAPE"
        case .screenExport:   return "DISPLAY FRAMING & EXPORT"
        }
    }

    public var symbolName: String {
        switch self {
        case .geology:        return "mountain.2.fill"
        case .optics:         return "camera.aperture"
        case .pigmentHarmony: return "swatchpalette"
        case .solarLight:     return "sun.and.horizon"
        case .soundscape:     return "waveform.path"
        case .screenExport:   return "rectangle.on.rectangle"
        }
    }
}

/// Persists modular inspector order, visibility, disclosure collapse state, and floating NSPanel state.
@MainActor
@Observable
public final class WorkspaceLayoutManager {
    private enum StorageKey {
        static let order = "karesansui.workspace.v18.order"
        static let visible = "karesansui.workspace.v18.visible"
        static let collapsed = "karesansui.workspace.v18.collapsed"
    }

    private let defaults: UserDefaults
    public private(set) var moduleOrder: [WorkspaceModuleID]
    public private(set) var visibleModules: Set<WorkspaceModuleID>
    public private(set) var collapsedModules: Set<WorkspaceModuleID>
    public private(set) var poppedOutModules: Set<WorkspaceModuleID> = []

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let defaultOrder = WorkspaceModuleID.allCases
        let defaultVisible = Set(WorkspaceModuleID.allCases)
        let defaultCollapsed: Set<WorkspaceModuleID> = [.soundscape]

        if let data = defaults.data(forKey: StorageKey.order),
           let decoded = try? JSONDecoder().decode([WorkspaceModuleID].self, from: data),
           !decoded.isEmpty {
            var merged = decoded
            for item in defaultOrder where !merged.contains(item) {
                merged.append(item)
            }
            self.moduleOrder = merged
        } else {
            self.moduleOrder = defaultOrder
        }

        if let data = defaults.data(forKey: StorageKey.visible),
           let decoded = try? JSONDecoder().decode(Set<WorkspaceModuleID>.self, from: data) {
            self.visibleModules = decoded
        } else {
            self.visibleModules = defaultVisible
        }

        if let data = defaults.data(forKey: StorageKey.collapsed),
           let decoded = try? JSONDecoder().decode(Set<WorkspaceModuleID>.self, from: data) {
            self.collapsedModules = decoded
        } else {
            self.collapsedModules = defaultCollapsed
        }
    }

    public var dockedInspectorModules: [WorkspaceModuleID] {
        moduleOrder.filter { visibleModules.contains($0) && !poppedOutModules.contains($0) }
    }

    public func isVisible(_ module: WorkspaceModuleID) -> Bool {
        visibleModules.contains(module)
    }

    public func isCollapsed(_ module: WorkspaceModuleID) -> Bool {
        collapsedModules.contains(module)
    }

    public func isPoppedOut(_ module: WorkspaceModuleID) -> Bool {
        poppedOutModules.contains(module)
    }

    public func toggleVisibility(_ module: WorkspaceModuleID) {
        if visibleModules.contains(module) {
            visibleModules.remove(module)
        } else {
            visibleModules.insert(module)
        }
        persist()
    }

    public func setCollapsed(_ isCollapsed: Bool, for module: WorkspaceModuleID) {
        if isCollapsed {
            collapsedModules.insert(module)
        } else {
            collapsedModules.remove(module)
        }
        persist()
    }

    public func toggleCollapsed(_ module: WorkspaceModuleID) {
        setCollapsed(!collapsedModules.contains(module), for: module)
    }

    public func moveModule(draggedRawValue: String, target: WorkspaceModuleID) {
        guard let dragged = WorkspaceModuleID(rawValue: draggedRawValue),
              dragged != target,
              let fromIdx = moduleOrder.firstIndex(of: dragged),
              let toIdx = moduleOrder.firstIndex(of: target) else {
            return
        }
        var updated = moduleOrder
        let removed = updated.remove(at: fromIdx)
        updated.insert(removed, at: toIdx)
        moduleOrder = updated
        persist()
    }

    public func markPoppedOut(_ module: WorkspaceModuleID) {
        visibleModules.insert(module)
        collapsedModules.remove(module)
        poppedOutModules.insert(module)
        persist()
    }

    public func markDocked(_ module: WorkspaceModuleID) {
        poppedOutModules.remove(module)
    }

    @discardableResult
    public func resetToDefaultMinimalistLayout() -> Set<WorkspaceModuleID> {
        let previouslyPopped = poppedOutModules
        moduleOrder = WorkspaceModuleID.allCases
        visibleModules = Set(WorkspaceModuleID.allCases)
        collapsedModules = [.soundscape]
        poppedOutModules.removeAll()
        persist()
        return previouslyPopped
    }

    private func persist() {
        let encoder = JSONEncoder()
        if let orderData = try? encoder.encode(moduleOrder) {
            defaults.set(orderData, forKey: StorageKey.order)
        }
        if let visData = try? encoder.encode(visibleModules) {
            defaults.set(visData, forKey: StorageKey.visible)
        }
        if let colData = try? encoder.encode(collapsedModules) {
            defaults.set(colData, forKey: StorageKey.collapsed)
        }
    }
}
