import AppKit
import Foundation
import SwiftUI
import TareCore

enum NavigationTab: String, CaseIterable, Identifiable {
    case overview
    case smartClean
    case aiAuditor
    case spaceLens
    case settings

    var id: String { rawValue }

    var title: String {
        switch self {
        case .overview: return "Overview"
        case .smartClean: return "Smart Clean"
        case .aiAuditor: return "AI Auditor"
        case .spaceLens: return "Space Lens"
        case .settings: return "Keep List & History"
        }
    }

    var symbolName: String {
        switch self {
        case .overview: return "gauge.with.dots.needle.33percent"
        case .smartClean: return "sparkles"
        case .aiAuditor: return "cpu"
        case .spaceLens: return "circle.grid.cross"
        case .settings: return "shield.checkered"
        }
    }
}

@MainActor
final class AppState: ObservableObject {
    @Published var selectedTab: NavigationTab = .overview
    @Published var diskSnapshot: DiskSnapshot = .current()
    @Published var items: [ScanItem] = []
    @Published var ollamaAudit: OllamaAuditReport = .empty
    @Published var lastScanDuration: Double = 0
    @Published var lastScannedAt: Date?
    @Published var isScanning: Bool = false
    @Published var scanStatus: String = "Ready to scan"

    @Published var selectedCategoryFilter: ScanCategory?
    @Published var searchQuery: String = ""
    @Published var riskFilter: RiskTier?

    @Published var settings: TareSettings
    @Published var history: [CleanupHistoryEntry]

    @Published var lastCleanupReport: CleanupReport?
    @Published var showConfirmCleanSheet: Bool = false
    @Published var showCleanupResultSheet: Bool = false
    @Published var pendingDryRun: Bool = false
    @Published var deletionMode: DeletionMode

    @Published var spaceLensRootPath: String
    @Published var spaceLensNode: SpaceLensNode?
    @Published var isBuildingLens: Bool = false

    private let store = TareStore()
    private let scanner = ScannerEngine()
    private var activeScanTask: Task<Void, Never>?
    private var activeLensTask: Task<Void, Never>?

    init() {
        let loadedSettings = store.loadSettings()
        self.settings = loadedSettings
        self.history = store.loadHistory()
        self.deletionMode = loadedSettings.allowPermanentDelete ? loadedSettings.defaultDeletionMode : .trash
        self.spaceLensRootPath = FileManager.default.homeDirectoryForCurrentUser.path
    }

    var totalReclaimableBytes: Int64 {
        items.filter { $0.isSelectable }.reduce(0) { $0 + $1.sizeBytes }
    }

    var safeBytes: Int64 {
        items.filter { $0.risk == .safe && $0.isSelectable }.reduce(0) { $0 + $1.sizeBytes }
    }

    var reviewBytes: Int64 {
        items.filter { $0.risk == .review && $0.isSelectable }.reduce(0) { $0 + $1.sizeBytes }
    }

    var protectedBytes: Int64 {
        items.filter { !$0.isSelectable }.reduce(0) { $0 + $1.sizeBytes }
    }

    var selectedItems: [ScanItem] {
        items.filter { $0.isSelected && $0.isSelectable }
    }

    var selectedBytes: Int64 {
        selectedItems.reduce(0) { $0 + $1.sizeBytes }
    }

    var totalHistoricalFreed: Int64 {
        history.filter { !$0.wasDryRun }.reduce(0) { $0 + $1.freedBytes }
    }

    var filteredItems: [ScanItem] {
        items.filter { item in
            if let cat = selectedCategoryFilter, item.category != cat { return false }
            if let rf = riskFilter, item.risk != rf { return false }
            if !searchQuery.isEmpty {
                let q = searchQuery.lowercased()
                return item.title.lowercased().contains(q) ||
                       item.subtitle.lowercased().contains(q) ||
                       item.reason.lowercased().contains(q)
            }
            return true
        }
    }

    func bytes(for category: ScanCategory) -> Int64 {
        items.filter { $0.category == category && $0.isSelectable }.reduce(0) { $0 + $1.sizeBytes }
    }

    func startScan() {
        activeScanTask?.cancel()
        isScanning = true
        scanStatus = "Scanning your Mac..."
        let currentSettings = settings

        activeScanTask = Task { [weak self] in
            guard let self else { return }
            let report = await self.scanner.runFullScan(
                config: ScannerConfiguration(settings: currentSettings)
            ) { msg in
                Task { @MainActor in
                    self.scanStatus = msg
                }
            }
            guard !Task.isCancelled else { return }
            self.diskSnapshot = report.snapshot
            self.items = report.items
            self.ollamaAudit = report.ollamaAudit
            self.lastScanDuration = report.scanDurationSeconds
            self.lastScannedAt = report.scannedAt
            self.isScanning = false
            self.scanStatus = "Found \(TareFormat.bytes(report.totalReclaimableBytes)) reclaimable in \(String(format: "%.1f", report.scanDurationSeconds))s"
        }
    }

    func cancelScan() {
        activeScanTask?.cancel()
        isScanning = false
        scanStatus = "Scan cancelled"
    }

    func toggleSelection(for itemID: String) {
        guard let idx = items.firstIndex(where: { $0.id == itemID }), items[idx].isSelectable else { return }
        items[idx].isSelected.toggle()
    }

    func selectSafeItems() {
        for idx in items.indices where items[idx].isSelectable {
            items[idx].isSelected = items[idx].risk == .safe
        }
    }

    func clearSelection() {
        for idx in items.indices {
            items[idx].isSelected = false
        }
    }

    func selectCategory(_ category: ScanCategory, selected: Bool) {
        for idx in items.indices where items[idx].category == category && items[idx].isSelectable {
            items[idx].isSelected = selected
        }
    }

    func performCleanup(dryRun: Bool) {
        let targets = selectedItems
        guard !targets.isEmpty else { return }
        let effectiveMode: DeletionMode = settings.allowPermanentDelete ? deletionMode : .trash
        let safety = SafetyGuard(keepListPaths: settings.keepListPaths)
        let cleaner = CleanerEngine(safety: safety, store: store)

        let report = cleaner.clean(items: targets, mode: effectiveMode, dryRun: dryRun)
        lastCleanupReport = report
        history = store.loadHistory()
        showConfirmCleanSheet = false
        showCleanupResultSheet = true

        if !dryRun {
            let removedIDs = Set(report.cleanedItems.map(\.id))
            items.removeAll { removedIDs.contains($0.id) }
            diskSnapshot = .current()
            if !report.cleanedItems.isEmpty {
                ollamaAudit = OllamaAuditor.audit()
            }
        }
    }

    func pinToKeepList(_ path: String) {
        let normalized = SafetyGuard.normalize(path)
        if !settings.keepListPaths.contains(normalized) {
            settings.keepListPaths.append(normalized)
            settings.keepListPaths.sort()
            persistSettings()
        }
        for idx in items.indices where SafetyGuard.isDescendantOrEqual(SafetyGuard.normalize(items[idx].path), of: normalized) {
            items[idx].isSelected = false
            items[idx].risk = .protected
            if !items[idx].badges.contains(.pinned) {
                items[idx].badges.append(.pinned)
            }
        }
    }

    func removeFromKeepList(_ path: String) {
        let normalized = SafetyGuard.normalize(path)
        settings.keepListPaths.removeAll { $0 == normalized }
        persistSettings()
        startScan()
    }

    func addProjectRoot(_ path: String) {
        let normalized = SafetyGuard.normalize(path)
        if !settings.projectScanRoots.contains(normalized) {
            settings.projectScanRoots.append(normalized)
            settings.projectScanRoots.sort()
            persistSettings()
        }
    }

    func removeProjectRoot(_ path: String) {
        settings.projectScanRoots.removeAll { $0 == path }
        persistSettings()
    }

    func persistSettings() {
        if !settings.allowPermanentDelete {
            deletionMode = .trash
            settings.defaultDeletionMode = .trash
        }
        try? store.saveSettings(settings)
    }

    func revealInFinder(_ path: String) {
        let url = URL(fileURLWithPath: path)
        NSWorkspace.shared.activateFileViewerSelecting([url])
    }

    func buildSpaceLens(at path: String? = nil) {
        let target = path ?? spaceLensRootPath
        spaceLensRootPath = target
        activeLensTask?.cancel()
        isBuildingLens = true
        activeLensTask = Task { [weak self] in
            let node = await Task.detached(priority: .userInitiated) {
                DirectorySizer.buildSpaceLens(at: URL(fileURLWithPath: target), maxDepth: 2, maxChildren: 12)
            }.value
            guard !Task.isCancelled, let self else { return }
            self.spaceLensNode = node
            self.isBuildingLens = false
        }
    }
}
