import Foundation

public enum TareFormat {
    public static func bytes(_ count: Int64) -> String {
        let clamped = max(0, count)
        if clamped < 1024 {
            return "\(clamped) B"
        }
        let formatter = ByteCountFormatter()
        formatter.allowedUnits = [.useKB, .useMB, .useGB, .useTB]
        formatter.countStyle = .binary
        formatter.includesUnit = true
        formatter.isAdaptive = true
        return formatter.string(fromByteCount: clamped)
    }

    public static func shortRelativeDate(_ date: Date?, now: Date = Date()) -> String {
        guard let date else { return "Unknown" }
        let seconds = now.timeIntervalSince(date)
        if seconds < 0 { return "Just now" }
        if seconds < 60 { return "Just now" }
        let minutes = Int(seconds / 60)
        if minutes < 60 { return "\(minutes)m ago" }
        let hours = Int(seconds / 3600)
        if hours < 24 { return "\(hours)h ago" }
        let days = Int(seconds / 86_400)
        if days < 30 { return "\(days)d ago" }
        let months = Int(days / 30)
        if months < 12 { return "\(months)mo ago" }
        let years = Int(days / 365)
        return "\(years)y ago"
    }

    public static func abbreviatedPath(_ path: String, homeDirectory: String = FileManager.default.homeDirectoryForCurrentUser.path) -> String {
        if path == homeDirectory { return "~" }
        if path.hasPrefix(homeDirectory + "/") {
            return "~" + String(path.dropFirst(homeDirectory.count))
        }
        return path
    }
}
