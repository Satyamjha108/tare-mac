import Foundation

public struct OllamaManifestInfo: Sendable {
    public let url: URL
    public let relativeName: String
    public let referencedBlobs: Set<String>
    public let runner: String?
    public let format: String?
    public let sourceModelHint: String?
    public let isHiddenInternal: Bool
    public let lastModified: Date?
}

public enum OllamaAuditor {
    public static func defaultRoot(homeDirectory: URL = FileManager.default.homeDirectoryForCurrentUser) -> URL {
        homeDirectory.appendingPathComponent(".ollama").appendingPathComponent("models")
    }

    public static func audit(modelsRoot: URL = defaultRoot()) -> OllamaAuditReport {
        let fm = FileManager.default
        let manifestsDir = modelsRoot.appendingPathComponent("manifests")
        let blobsDir = modelsRoot.appendingPathComponent("blobs")

        guard fm.fileExists(atPath: manifestsDir.path) || fm.fileExists(atPath: blobsDir.path) else {
            return OllamaAuditReport(ollamaRoot: modelsRoot.path, manifests: [], orphanBlobs: [], totalDiskBytes: 0)
        }

        let parsed = parseAllManifests(in: manifestsDir)

        // Build blob size lookup map
        var blobSizes: [String: (size: Int64, modified: Date?, url: URL)] = [:]
        var totalDiskBytes: Int64 = 0
        if let blobEntries = try? fm.contentsOfDirectory(
            at: blobsDir,
            includingPropertiesForKeys: [.isRegularFileKey, .totalFileAllocatedSizeKey, .fileAllocatedSizeKey, .fileSizeKey, .contentModificationDateKey],
            options: [.skipsHiddenFiles]
        ) {
            for blobURL in blobEntries {
                guard let vals = try? blobURL.resourceValues(forKeys: [.isRegularFileKey, .totalFileAllocatedSizeKey, .fileAllocatedSizeKey, .fileSizeKey, .contentModificationDateKey]),
                      vals.isRegularFile == true else { continue }
                let size = Int64(vals.totalFileAllocatedSize ?? vals.fileAllocatedSize ?? vals.fileSize ?? 0)
                blobSizes[blobURL.lastPathComponent] = (size, vals.contentModificationDate, blobURL)
                totalDiskBytes += size
            }
        }

        var allReferenced = Set<String>()
        for m in parsed {
            allReferenced.formUnion(m.referencedBlobs)
        }

        // Map each blob to how many manifests reference it
        var refCounts: [String: Int] = [:]
        for m in parsed {
            for blob in m.referencedBlobs {
                refCounts[blob, default: 0] += 1
            }
        }

        let manifestReports: [OllamaManifestReport] = parsed.map { m in
            var totalBytes: Int64 = 0
            var uniqueBytes: Int64 = 0
            var uniqueCount = 0
            var sharedCount = 0
            for blob in m.referencedBlobs {
                let size = blobSizes[blob]?.size ?? 0
                totalBytes += size
                if refCounts[blob, default: 0] == 1 {
                    uniqueCount += 1
                    uniqueBytes += size
                } else {
                    sharedCount += 1
                }
            }
            let display = formatDisplayName(relativeName: m.relativeName, isHidden: m.isHiddenInternal, sourceHint: m.sourceModelHint)
            return OllamaManifestReport(
                id: m.url.path,
                displayName: display,
                manifestPath: m.url.path,
                runner: m.runner,
                format: m.format,
                blobCount: m.referencedBlobs.count,
                totalBytes: totalBytes,
                uniqueBlobCount: uniqueCount,
                uniqueBytes: uniqueBytes,
                sharedBlobCount: sharedCount,
                isHiddenInternal: m.isHiddenInternal,
                sourceModelHint: m.sourceModelHint,
                lastModified: m.lastModified
            )
        }.sorted { lhs, rhs in
            if lhs.isHiddenInternal != rhs.isHiddenInternal { return lhs.isHiddenInternal }
            return lhs.totalBytes > rhs.totalBytes
        }

        let orphanBlobs: [OllamaOrphanBlob] = blobSizes.compactMap { name, info in
            guard !allReferenced.contains(name) else { return nil }
            return OllamaOrphanBlob(name: name, path: info.url.path, sizeBytes: info.size, lastModified: info.modified)
        }.sorted { $0.sizeBytes > $1.sizeBytes }

        return OllamaAuditReport(
            ollamaRoot: modelsRoot.path,
            manifests: manifestReports,
            orphanBlobs: orphanBlobs,
            totalDiskBytes: totalDiskBytes
        )
    }

    public static func parseAllManifests(in manifestsDir: URL) -> [OllamaManifestInfo] {
        let fm = FileManager.default
        guard let enumerator = fm.enumerator(
            at: manifestsDir,
            includingPropertiesForKeys: [.isRegularFileKey, .contentModificationDateKey],
            options: [.skipsHiddenFiles]
        ) else {
            return []
        }

        var results: [OllamaManifestInfo] = []
        let basePath = manifestsDir.standardizedFileURL.path
        while let fileURL = enumerator.nextObject() as? URL {
            guard let vals = try? fileURL.resourceValues(forKeys: [.isRegularFileKey, .contentModificationDateKey]),
                  vals.isRegularFile == true else { continue }
            guard let data = try? Data(contentsOf: fileURL),
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { continue }

            var digests = Set<String>()
            var sourceHint: String?
            collectDigests(from: json, into: &digests, sourceHint: &sourceHint)

            let runner = json["runner"] as? String
            let format = json["format"] as? String
            let fullPath = fileURL.standardizedFileURL.path
            let rel = fullPath.hasPrefix(basePath + "/") ? String(fullPath.dropFirst(basePath.count + 1)) : fileURL.lastPathComponent
            let isHidden = isHiddenRunnerManifest(relativePath: rel, runner: runner)

            results.append(OllamaManifestInfo(
                url: fileURL,
                relativeName: rel,
                referencedBlobs: digests,
                runner: runner,
                format: format,
                sourceModelHint: sourceHint,
                isHiddenInternal: isHidden,
                lastModified: vals.contentModificationDate
            ))
        }
        return results
    }

    /// Computes exact deletable blob URLs for a target manifest, strictly excluding any blob shared with another manifest.
    public static func uniqueBlobURLsToDelete(forManifestAt targetURL: URL, modelsRoot: URL) -> (manifestMirror: URL?, blobs: [URL]) {
        let manifestsDir = modelsRoot.appendingPathComponent("manifests")
        let blobsDir = modelsRoot.appendingPathComponent("blobs")
        let targetStd = targetURL.standardizedFileURL.path
        let all = parseAllManifests(in: manifestsDir)

        guard let target = all.first(where: { $0.url.standardizedFileURL.path == targetStd }) else {
            return (nil, [])
        }
        var otherRefs = Set<String>()
        for m in all where m.url.standardizedFileURL.path != targetStd {
            otherRefs.formUnion(m.referencedBlobs)
        }

        let uniqueNames = target.referencedBlobs.subtracting(otherRefs).sorted()
        let blobURLs = uniqueNames
            .map { blobsDir.appendingPathComponent($0) }
            .filter { FileManager.default.fileExists(atPath: $0.path) }

        // If the manifest filename is a 64-hex hash, Ollama sometimes stores an unreferenced mirror blob `sha256-<hash>`.
        let leaf = target.url.lastPathComponent
        var mirror: URL?
        if isHexSHA256(leaf) {
            let mirrorName = "sha256-\(leaf)"
            if !otherRefs.contains(mirrorName) {
                let candidate = blobsDir.appendingPathComponent(mirrorName)
                if FileManager.default.fileExists(atPath: candidate.path) {
                    mirror = candidate
                }
            }
        }
        return (mirror, blobURLs)
    }

    private static func collectDigests(from value: Any, into digests: inout Set<String>, sourceHint: inout String?) {
        if let dict = value as? [String: Any] {
            if let digest = dict["digest"] as? String, digest.hasPrefix("sha256:") {
                let blobName = digest.replacingOccurrences(of: ":", with: "-")
                digests.insert(blobName)
            }
            if sourceHint == nil, let from = dict["from"] as? String, !from.isEmpty {
                sourceHint = from
            }
            for child in dict.values {
                collectDigests(from: child, into: &digests, sourceHint: &sourceHint)
            }
        } else if let array = value as? [Any] {
            for item in array {
                collectDigests(from: item, into: &digests, sourceHint: &sourceHint)
            }
        }
    }

    private static func isHiddenRunnerManifest(relativePath: String, runner: String?) -> Bool {
        let components = relativePath.split(separator: "/").map(String.init)
        guard let last = components.last else { return false }
        if isHexSHA256(last) {
            return true
        }
        if components.contains("llamacpp") && runner != nil {
            return true
        }
        return false
    }

    private static func isHexSHA256(_ value: String) -> Bool {
        guard value.count == 64 else { return false }
        return value.allSatisfy { $0.isHexDigit }
    }

    private static func formatDisplayName(relativeName: String, isHidden: Bool, sourceHint: String?) -> String {
        let stripped = relativeName
            .replacingOccurrences(of: "registry.ollama.ai/library/", with: "")
            .replacingOccurrences(of: "registry.ollama.ai/", with: "")
        let parts = stripped.split(separator: "/").map(String.init)
        if isHidden {
            if let hint = sourceHint {
                let runnerLabel = parts.count >= 2 ? parts[parts.count - 2] : "internal"
                return "\(hint) (\(runnerLabel) internal copy)"
            }
            let runnerLabel = parts.count >= 2 ? parts[parts.count - 2] : "internal"
            return "Hidden \(runnerLabel) manifest"
        }
        if parts.count >= 2 {
            return "\(parts[parts.count - 2]):\(parts[parts.count - 1])"
        }
        return stripped
    }
}
