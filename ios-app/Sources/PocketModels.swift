import Foundation
import Photos

enum PocketCategory: String, CaseIterable, Identifiable {
    case largeVideos
    case screenshots
    case screenRecordings
    case duplicateCandidates
    case bursts

    var id: String { rawValue }

    var title: String {
        switch self {
        case .largeVideos: return "Large Videos"
        case .screenshots: return "Screenshots"
        case .screenRecordings: return "Screen Recordings"
        case .duplicateCandidates: return "Duplicate Candidates"
        case .bursts: return "Burst Captures"
        }
    }

    var symbolName: String {
        switch self {
        case .largeVideos: return "video.fill"
        case .screenshots: return "rectangle.dashed"
        case .screenRecordings: return "record.circle"
        case .duplicateCandidates: return "square.on.square"
        case .bursts: return "square.stack.3d.forward.dottedline"
        }
    }
}

struct PocketItem: Identifiable, Equatable {
    let id: String
    let asset: PHAsset
    let title: String
    let subtitle: String
    let sizeBytes: Int64
    let category: PocketCategory
    let createdAt: Date?
    var isSelected: Bool

    static func == (lhs: PocketItem, rhs: PocketItem) -> Bool {
        lhs.id == rhs.id && lhs.isSelected == rhs.isSelected
    }
}

struct PocketStorageSnapshot {
    let totalBytes: Int64
    let availableBytes: Int64
    let usedBytes: Int64

    var usedFraction: Double {
        guard totalBytes > 0 else { return 0 }
        return min(1.0, max(0.0, Double(usedBytes) / Double(totalBytes)))
    }

    static func current() -> PocketStorageSnapshot {
        let url = URL(fileURLWithPath: NSHomeDirectory())
        let keys: Set<URLResourceKey> = [
            .volumeTotalCapacityKey,
            .volumeAvailableCapacityForImportantUsageKey,
            .volumeAvailableCapacityKey
        ]
        if let vals = try? url.resourceValues(forKeys: keys),
           let total = vals.volumeTotalCapacity {
            let avail = vals.volumeAvailableCapacityForImportantUsage ?? Int64(vals.volumeAvailableCapacity ?? 0)
            return PocketStorageSnapshot(
                totalBytes: Int64(total),
                availableBytes: max(0, avail),
                usedBytes: max(0, Int64(total) - max(0, avail))
            )
        }
        return PocketStorageSnapshot(totalBytes: 0, availableBytes: 0, usedBytes: 0)
    }
}

enum PocketFormat {
    static func bytes(_ count: Int64) -> String {
        let f = ByteCountFormatter()
        f.countStyle = .file
        f.includesUnit = true
        return f.string(fromByteCount: max(0, count))
    }

    static func shortDate(_ date: Date?) -> String {
        guard let date else { return "Unknown" }
        let df = DateFormatter()
        df.dateStyle = .medium
        df.timeStyle = .none
        return df.string(from: date)
    }
}
