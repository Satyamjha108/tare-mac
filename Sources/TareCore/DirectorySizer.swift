import Foundation

public struct DirectoryStats: Sendable, Equatable {
    public let sizeBytes: Int64
    public let fileCount: Int
    public let lastModified: Date?

    public init(sizeBytes: Int64, fileCount: Int, lastModified: Date?) {
        self.sizeBytes = sizeBytes
        self.fileCount = fileCount
        self.lastModified = lastModified
    }

    public static let zero = DirectoryStats(sizeBytes: 0, fileCount: 0, lastModified: nil)
}

public enum DirectorySizer {
    private static let statKeys: [URLResourceKey] = [
        .isRegularFileKey,
        .isSymbolicLinkKey,
        .isDirectoryKey,
        .totalFileAllocatedSizeKey,
        .fileAllocatedSizeKey,
        .fileSizeKey,
        .contentModificationDateKey
    ]

    private static let statKeySet = Set(statKeys)

    /// Computes real allocated APFS disk usage without following symlinks (prevents sparse-disk inflation and loops).
    public static func measure(at url: URL) -> DirectoryStats {
        let fm = FileManager.default
        guard let values = try? url.resourceValues(forKeys: statKeySet) else {
            return .zero
        }
        if values.isSymbolicLink == true {
            return DirectoryStats(sizeBytes: 0, fileCount: 0, lastModified: values.contentModificationDate)
        }
        if values.isRegularFile == true {
            let alloc = Int64(values.totalFileAllocatedSize ?? values.fileAllocatedSize ?? values.fileSize ?? 0)
            return DirectoryStats(sizeBytes: alloc, fileCount: 1, lastModified: values.contentModificationDate)
        }
        guard values.isDirectory == true else {
            return .zero
        }

        var totalBytes: Int64 = 0
        var totalFiles = 0
        var newestDate = values.contentModificationDate

        guard let enumerator = fm.enumerator(
            at: url,
            includingPropertiesForKeys: statKeys,
            options: [.skipsPackageDescendants],
            errorHandler: { _, _ in true }
        ) else {
            return .zero
        }

        while let entry = enumerator.nextObject() as? URL {
            if Task.isCancelled { break }
            guard let itemValues = try? entry.resourceValues(forKeys: statKeySet) else { continue }
            if itemValues.isSymbolicLink == true {
                continue
            }
            if let mod = itemValues.contentModificationDate {
                if newestDate == nil || mod > newestDate! {
                    newestDate = mod
                }
            }
            if itemValues.isRegularFile == true {
                let alloc = Int64(itemValues.totalFileAllocatedSize ?? itemValues.fileAllocatedSize ?? itemValues.fileSize ?? 0)
                totalBytes += alloc
                totalFiles += 1
            } else if itemValues.isDirectory == true && entry.pathExtension == "app" {
                // Measure .app bundles skipped by skipsPackageDescendants via a quick shallow walk.
                let bundleStats = measureExactNoPackageSkip(at: entry)
                totalBytes += bundleStats.sizeBytes
                totalFiles += bundleStats.fileCount
                if let bMod = bundleStats.lastModified, (newestDate == nil || bMod > newestDate!) {
                    newestDate = bMod
                }
            }
        }

        return DirectoryStats(sizeBytes: totalBytes, fileCount: totalFiles, lastModified: newestDate)
    }

    private static func measureExactNoPackageSkip(at url: URL) -> DirectoryStats {
        let fm = FileManager.default
        var totalBytes: Int64 = 0
        var totalFiles = 0
        var newestDate: Date?
        guard let enumerator = fm.enumerator(
            at: url,
            includingPropertiesForKeys: statKeys,
            options: [],
            errorHandler: { _, _ in true }
        ) else {
            return .zero
        }
        while let entry = enumerator.nextObject() as? URL {
            if Task.isCancelled { break }
            guard let values = try? entry.resourceValues(forKeys: statKeySet) else { continue }
            if values.isSymbolicLink == true { continue }
            if values.isRegularFile == true {
                totalBytes += Int64(values.totalFileAllocatedSize ?? values.fileAllocatedSize ?? values.fileSize ?? 0)
                totalFiles += 1
                if let mod = values.contentModificationDate, (newestDate == nil || mod > newestDate!) {
                    newestDate = mod
                }
            }
        }
        return DirectoryStats(sizeBytes: totalBytes, fileCount: totalFiles, lastModified: newestDate)
    }

    /// Builds a depth-limited Space Lens tree suitable for DaisyDisk-style sunburst + sorted list views.
    public static func buildSpaceLens(at rootURL: URL, maxDepth: Int = 2, maxChildren: Int = 12) -> SpaceLensNode {
        let fm = FileManager.default
        guard let entries = try? fm.contentsOfDirectory(
            at: rootURL,
            includingPropertiesForKeys: [.isDirectoryKey, .isSymbolicLinkKey, .totalFileAllocatedSizeKey, .fileAllocatedSizeKey, .fileSizeKey],
            options: []
        ) else {
            let stats = measure(at: rootURL)
            return SpaceLensNode(name: rootURL.lastPathComponent, path: rootURL.path, sizeBytes: stats.sizeBytes, isDirectory: true)
        }

        var children: [SpaceLensNode] = []
        var totalBytes: Int64 = 0
        var otherBytes: Int64 = 0

        let scored: [(URL, Bool, Int64)] = entries.compactMap { entry in
            if Task.isCancelled { return nil }
            guard let vals = try? entry.resourceValues(forKeys: [.isDirectoryKey, .isSymbolicLinkKey, .totalFileAllocatedSizeKey, .fileAllocatedSizeKey, .fileSizeKey]) else {
                return nil
            }
            if vals.isSymbolicLink == true { return nil }
            let isDir = vals.isDirectory == true
            let size: Int64
            if isDir {
                size = measure(at: entry).sizeBytes
            } else {
                size = Int64(vals.totalFileAllocatedSize ?? vals.fileAllocatedSize ?? vals.fileSize ?? 0)
            }
            guard size > 0 else { return nil }
            return (entry, isDir, size)
        }.sorted { $0.2 > $1.2 }

        for (index, item) in scored.enumerated() {
            totalBytes += item.2
            if index < maxChildren {
                if item.1 && maxDepth > 1 && item.2 >= 20 * 1024 * 1024 {
                    let sub = buildSpaceLens(at: item.0, maxDepth: maxDepth - 1, maxChildren: max(6, maxChildren - 2))
                    children.append(sub)
                } else {
                    children.append(SpaceLensNode(
                        name: item.0.lastPathComponent,
                        path: item.0.path,
                        sizeBytes: item.2,
                        isDirectory: item.1
                    ))
                }
            } else {
                otherBytes += item.2
            }
        }

        if otherBytes > 0 {
            children.append(SpaceLensNode(
                name: "Other (\(max(0, scored.count - maxChildren)) items)",
                path: rootURL.path + "#other",
                sizeBytes: otherBytes,
                isDirectory: false
            ))
        }

        return SpaceLensNode(
            name: rootURL.lastPathComponent.isEmpty ? rootURL.path : rootURL.lastPathComponent,
            path: rootURL.path,
            sizeBytes: totalBytes,
            isDirectory: true,
            children: children
        )
    }
}
