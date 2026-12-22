import Foundation

public enum RiskTier: String, Codable, CaseIterable, Sendable, Comparable {
    case safe
    case review
    case protected

    public var label: String {
        switch self {
        case .safe: return "Safe"
        case .review: return "Review"
        case .protected: return "Protected"
        }
    }

    private var sortRank: Int {
        switch self {
        case .safe: return 0
        case .review: return 1
        case .protected: return 2
        }
    }

    public static func < (lhs: RiskTier, rhs: RiskTier) -> Bool {
        lhs.sortRank < rhs.sortRank
    }
}

public enum ScanCategory: String, Codable, CaseIterable, Identifiable, Sendable {
    case systemCaches
    case devCaches
    case projectArtifacts
    case aiModels
    case vmsAndEmulators
    case appLeftovers
    case downloads

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .systemCaches: return "System & App Caches"
        case .devCaches: return "Developer Caches"
        case .projectArtifacts: return "Project Artifacts"
        case .aiModels: return "AI Models & Bloat"
        case .vmsAndEmulators: return "VMs & Emulators"
        case .appLeftovers: return "App Leftovers"
        case .downloads: return "Large Downloads"
        }
    }

    public var shortTitle: String {
        switch self {
        case .systemCaches: return "Caches"
        case .devCaches: return "Dev Caches"
        case .projectArtifacts: return "Projects"
        case .aiModels: return "AI Bloat"
        case .vmsAndEmulators: return "VMs"
        case .appLeftovers: return "Leftovers"
        case .downloads: return "Downloads"
        }
    }

    public var symbolName: String {
        switch self {
        case .systemCaches: return "internaldrive"
        case .devCaches: return "wrench.and.screwdriver"
        case .projectArtifacts: return "shippingbox"
        case .aiModels: return "cpu"
        case .vmsAndEmulators: return "square.stack.3d.up"
        case .appLeftovers: return "doc.badge.gearshape"
        case .downloads: return "arrow.down.circle"
        }
    }

    public var summary: String {
        switch self {
        case .systemCaches: return "Regenerable browser, IDE, and app cache directories."
        case .devCaches: return "Package manager, build-tool, and SDK download caches."
        case .projectArtifacts: return "Rebuildable target/, node_modules/, .venv/, and build/ folders."
        case .aiModels: return "Hidden Ollama duplicate manifests, orphan blobs, and LM Studio internals."
        case .vmsAndEmulators: return "Stopped Docker/Colima VMs and orphaned Android emulator disks."
        case .appLeftovers: return "Application Support and cache remnants from uninstalled apps."
        case .downloads: return "Large files in Downloads (always unchecked by default)."
        }
    }
}

public enum ItemBadge: String, Codable, Sendable, Hashable {
    case orphaned = "Orphaned"
    case appRemoved = "App Removed"
    case activeApp = "Active"
    case running = "Running"
    case duplicate = "Duplicate"
    case pinned = "Keep List"
    case regenerable = "Regenerable"
    case sparseVM = "VM Disk"
}

public enum DeletionKind: String, Codable, Sendable {
    case path
    case ollamaManifest
    case ollamaOrphanBlob
}

public enum DeletionMode: String, Codable, CaseIterable, Sendable {
    case trash
    case permanent

    public var label: String {
        switch self {
        case .trash: return "Move to Trash (Reversible)"
        case .permanent: return "Delete Permanently"
        }
    }
}

public struct ScanItem: Identifiable, Codable, Sendable, Equatable {
    public let id: String
    public var title: String
    public var subtitle: String
    public var path: String
    public var sizeBytes: Int64
    public var fileCount: Int
    public var lastModified: Date?
    public var category: ScanCategory
    public var risk: RiskTier
    public var reason: String
    public var badges: [ItemBadge]
    public var deletionKind: DeletionKind
    public var isSelected: Bool
    public var relatedAppName: String?

    public init(
        id: String? = nil,
        title: String,
        subtitle: String,
        path: String,
        sizeBytes: Int64,
        fileCount: Int = 0,
        lastModified: Date? = nil,
        category: ScanCategory,
        risk: RiskTier,
        reason: String,
        badges: [ItemBadge] = [],
        deletionKind: DeletionKind = .path,
        isSelected: Bool? = nil,
        relatedAppName: String? = nil
    ) {
        self.id = id ?? "\(category.rawValue):\(deletionKind.rawValue):\(path)"
        self.title = title
        self.subtitle = subtitle
        self.path = path
        self.sizeBytes = max(0, sizeBytes)
        self.fileCount = max(0, fileCount)
        self.lastModified = lastModified
        self.category = category
        self.risk = risk
        self.reason = reason
        self.badges = badges
        self.deletionKind = deletionKind
        self.isSelected = isSelected ?? (risk == .safe)
        self.relatedAppName = relatedAppName
    }

    public var url: URL {
        URL(fileURLWithPath: path)
    }

    public var isSelectable: Bool {
        risk != .protected && !badges.contains(.pinned)
    }
}

public struct DiskSnapshot: Codable, Sendable, Equatable {
    public let volumePath: String
    public let totalBytes: Int64
    public let availableBytes: Int64
    public let purgeableBytes: Int64
    public let usedBytes: Int64
    public let capturedAt: Date

    public init(
        volumePath: String,
        totalBytes: Int64,
        availableBytes: Int64,
        purgeableBytes: Int64 = 0,
        capturedAt: Date = Date()
    ) {
        self.volumePath = volumePath
        self.totalBytes = max(0, totalBytes)
        self.availableBytes = max(0, availableBytes)
        self.purgeableBytes = max(0, purgeableBytes)
        self.usedBytes = max(0, totalBytes - availableBytes)
        self.capturedAt = capturedAt
    }

    public var usedFraction: Double {
        guard totalBytes > 0 else { return 0 }
        return min(1.0, max(0.0, Double(usedBytes) / Double(totalBytes)))
    }

    public static func current(volumePath: String = "/System/Volumes/Data") -> DiskSnapshot {
        let targetPath = FileManager.default.fileExists(atPath: volumePath) ? volumePath : "/"
        let url = URL(fileURLWithPath: targetPath)
        let keys: Set<URLResourceKey> = [
            .volumeTotalCapacityKey,
            .volumeAvailableCapacityKey,
            .volumeAvailableCapacityForImportantUsageKey
        ]
        if let values = try? url.resourceValues(forKeys: keys),
           let total = values.volumeTotalCapacity {
            let rawAvail = Int64(values.volumeAvailableCapacity ?? 0)
            let importantAvail = values.volumeAvailableCapacityForImportantUsage ?? rawAvail
            let purgeable = max(0, importantAvail - rawAvail)
            return DiskSnapshot(
                volumePath: targetPath,
                totalBytes: Int64(total),
                availableBytes: rawAvail,
                purgeableBytes: purgeable
            )
        }
        return DiskSnapshot(volumePath: targetPath, totalBytes: 0, availableBytes: 0)
    }
}

public struct OllamaManifestReport: Identifiable, Codable, Sendable, Equatable {
    public let id: String
    public let displayName: String
    public let manifestPath: String
    public let runner: String?
    public let format: String?
    public let blobCount: Int
    public let totalBytes: Int64
    public let uniqueBlobCount: Int
    public let uniqueBytes: Int64
    public let sharedBlobCount: Int
    public let isHiddenInternal: Bool
    public let sourceModelHint: String?
    public let lastModified: Date?

    public init(
        id: String,
        displayName: String,
        manifestPath: String,
        runner: String?,
        format: String?,
        blobCount: Int,
        totalBytes: Int64,
        uniqueBlobCount: Int,
        uniqueBytes: Int64,
        sharedBlobCount: Int,
        isHiddenInternal: Bool,
        sourceModelHint: String?,
        lastModified: Date?
    ) {
        self.id = id
        self.displayName = displayName
        self.manifestPath = manifestPath
        self.runner = runner
        self.format = format
        self.blobCount = blobCount
        self.totalBytes = totalBytes
        self.uniqueBlobCount = uniqueBlobCount
        self.uniqueBytes = uniqueBytes
        self.sharedBlobCount = sharedBlobCount
        self.isHiddenInternal = isHiddenInternal
        self.sourceModelHint = sourceModelHint
        self.lastModified = lastModified
    }
}

public struct OllamaOrphanBlob: Identifiable, Codable, Sendable, Equatable {
    public let id: String
    public let name: String
    public let path: String
    public let sizeBytes: Int64
    public let lastModified: Date?

    public init(name: String, path: String, sizeBytes: Int64, lastModified: Date?) {
        self.id = name
        self.name = name
        self.path = path
        self.sizeBytes = sizeBytes
        self.lastModified = lastModified
    }
}

public struct OllamaAuditReport: Codable, Sendable, Equatable {
    public let ollamaRoot: String
    public let manifests: [OllamaManifestReport]
    public let orphanBlobs: [OllamaOrphanBlob]
    public let totalDiskBytes: Int64

    public init(
        ollamaRoot: String,
        manifests: [OllamaManifestReport],
        orphanBlobs: [OllamaOrphanBlob],
        totalDiskBytes: Int64
    ) {
        self.ollamaRoot = ollamaRoot
        self.manifests = manifests
        self.orphanBlobs = orphanBlobs
        self.totalDiskBytes = totalDiskBytes
    }

    public var activeModelBytes: Int64 {
        manifests.filter { !$0.isHiddenInternal }.reduce(0) { $0 + $1.totalBytes }
    }

    public var hiddenDuplicateBytes: Int64 {
        manifests.filter { $0.isHiddenInternal && $0.uniqueBytes > 0 }.reduce(0) { $0 + $1.uniqueBytes }
    }

    public var orphanBlobBytes: Int64 {
        orphanBlobs.reduce(0) { $0 + $1.sizeBytes }
    }

    public var reclaimableBytes: Int64 {
        hiddenDuplicateBytes + orphanBlobBytes
    }

    public static var empty: OllamaAuditReport {
        OllamaAuditReport(ollamaRoot: "", manifests: [], orphanBlobs: [], totalDiskBytes: 0)
    }
}

public struct SpaceLensNode: Identifiable, Codable, Sendable, Equatable {
    public let id: String
    public let name: String
    public let path: String
    public let sizeBytes: Int64
    public let isDirectory: Bool
    public let children: [SpaceLensNode]

    public init(
        name: String,
        path: String,
        sizeBytes: Int64,
        isDirectory: Bool,
        children: [SpaceLensNode] = []
    ) {
        self.id = path
        self.name = name
        self.path = path
        self.sizeBytes = max(0, sizeBytes)
        self.isDirectory = isDirectory
        self.children = children
    }
}

public struct ScanReport: Codable, Sendable, Equatable {
    public let snapshot: DiskSnapshot
    public let items: [ScanItem]
    public let ollamaAudit: OllamaAuditReport
    public let scanDurationSeconds: Double
    public let scannedAt: Date

    public init(
        snapshot: DiskSnapshot,
        items: [ScanItem],
        ollamaAudit: OllamaAuditReport,
        scanDurationSeconds: Double,
        scannedAt: Date = Date()
    ) {
        self.snapshot = snapshot
        self.items = items
        self.ollamaAudit = ollamaAudit
        self.scanDurationSeconds = scanDurationSeconds
        self.scannedAt = scannedAt
    }

    public var totalReclaimableBytes: Int64 {
        items.filter { $0.risk != .protected && !$0.badges.contains(.pinned) }.reduce(0) { $0 + $1.sizeBytes }
    }

    public var safeBytes: Int64 {
        items.filter { $0.risk == .safe && !$0.badges.contains(.pinned) }.reduce(0) { $0 + $1.sizeBytes }
    }

    public var reviewBytes: Int64 {
        items.filter { $0.risk == .review && !$0.badges.contains(.pinned) }.reduce(0) { $0 + $1.sizeBytes }
    }

    public var protectedBytes: Int64 {
        items.filter { $0.risk == .protected || $0.badges.contains(.pinned) }.reduce(0) { $0 + $1.sizeBytes }
    }

    public func bytes(for category: ScanCategory) -> Int64 {
        items
            .filter { $0.category == category && $0.risk != .protected && !$0.badges.contains(.pinned) }
            .reduce(0) { $0 + $1.sizeBytes }
    }
}

public struct CleanupFailure: Identifiable, Codable, Sendable, Equatable {
    public let id: String
    public let title: String
    public let path: String
    public let reason: String

    public init(title: String, path: String, reason: String) {
        self.id = path
        self.title = title
        self.path = path
        self.reason = reason
    }
}

public struct CleanupHistoryEntry: Identifiable, Codable, Sendable, Equatable {
    public let id: UUID
    public let timestamp: Date
    public let mode: DeletionMode
    public let wasDryRun: Bool
    public let cleanedCount: Int
    public let freedBytes: Int64
    public let failureCount: Int
    public let itemTitles: [String]

    public init(
        id: UUID = UUID(),
        timestamp: Date = Date(),
        mode: DeletionMode,
        wasDryRun: Bool,
        cleanedCount: Int,
        freedBytes: Int64,
        failureCount: Int,
        itemTitles: [String]
    ) {
        self.id = id
        self.timestamp = timestamp
        self.mode = mode
        self.wasDryRun = wasDryRun
        self.cleanedCount = cleanedCount
        self.freedBytes = freedBytes
        self.failureCount = failureCount
        self.itemTitles = itemTitles
    }
}

public struct CleanupReport: Codable, Sendable, Equatable {
    public let mode: DeletionMode
    public let wasDryRun: Bool
    public let cleanedItems: [ScanItem]
    public let failures: [CleanupFailure]
    public let freedBytes: Int64
    public let completedAt: Date

    public init(
        mode: DeletionMode,
        wasDryRun: Bool,
        cleanedItems: [ScanItem],
        failures: [CleanupFailure],
        freedBytes: Int64,
        completedAt: Date = Date()
    ) {
        self.mode = mode
        self.wasDryRun = wasDryRun
        self.cleanedItems = cleanedItems
        self.failures = failures
        self.freedBytes = freedBytes
        self.completedAt = completedAt
    }
}

public struct TareSettings: Codable, Sendable, Equatable {
    public var keepListPaths: [String]
    public var projectScanRoots: [String]
    public var defaultDeletionMode: DeletionMode
    public var allowPermanentDelete: Bool
    public var largeDownloadThresholdBytes: Int64
    public var showMenuBarExtra: Bool

    public init(
        keepListPaths: [String] = [],
        projectScanRoots: [String] = TareSettings.defaultProjectRoots(),
        defaultDeletionMode: DeletionMode = .trash,
        allowPermanentDelete: Bool = false,
        largeDownloadThresholdBytes: Int64 = 25 * 1024 * 1024,
        showMenuBarExtra: Bool = true
    ) {
        self.keepListPaths = keepListPaths
        self.projectScanRoots = projectScanRoots
        self.defaultDeletionMode = defaultDeletionMode
        self.allowPermanentDelete = allowPermanentDelete
        self.largeDownloadThresholdBytes = largeDownloadThresholdBytes
        self.showMenuBarExtra = showMenuBarExtra
    }

    public static func defaultProjectRoots(homeDirectory: URL = FileManager.default.homeDirectoryForCurrentUser) -> [String] {
        let candidates = [
            "Projects",
            "Projects folder",
            "Developer",
            "Code",
            "src",
            "workspace",
            "repos"
        ]
        var found: [String] = []
        for name in candidates {
            let url = homeDirectory.appendingPathComponent(name)
            var isDir: ObjCBool = false
            if FileManager.default.fileExists(atPath: url.path, isDirectory: &isDir), isDir.boolValue {
                found.append(url.path)
            }
        }
        return found
    }
}
