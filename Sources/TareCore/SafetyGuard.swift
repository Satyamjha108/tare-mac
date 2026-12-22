import Foundation

public enum SafetyViolation: Error, Equatable, Sendable, LocalizedError {
    case invalidPath(String)
    case traversalDetected(String)
    case protectedSystemPath(String)
    case protectedUserPath(String)
    case sensitiveSecretPath(String)
    case outsideAllowedRoot(String)
    case pinnedByKeepList(String)
    case containsPinnedDescendant(String)
    case symlinkEscape(String)

    public var errorDescription: String? {
        switch self {
        case .invalidPath(let p): return "Invalid path rejected: \(p)"
        case .traversalDetected(let p): return "Path traversal sequence ('..') rejected: \(p)"
        case .protectedSystemPath(let p): return "Protected system path cannot be deleted: \(p)"
        case .protectedUserPath(let p): return "Protected user root cannot be deleted: \(p)"
        case .sensitiveSecretPath(let p): return "Credential or key path is permanently protected: \(p)"
        case .outsideAllowedRoot(let p): return "Path lies outside allowed home boundary: \(p)"
        case .pinnedByKeepList(let p): return "Path is protected by your Keep List: \(p)"
        case .containsPinnedDescendant(let p): return "Folder contains a Keep List item and cannot be deleted: \(p)"
        case .symlinkEscape(let p): return "Symlink points outside allowed boundary: \(p)"
        }
    }
}

public struct SafetyGuard: Sendable {
    public let homeDirectory: String
    public let allowedRoots: [String]
    public let keepListPaths: [String]

    private static let immutableSystemRoots: Set<String> = [
        "/",
        "/System",
        "/Library",
        "/usr",
        "/bin",
        "/sbin",
        "/private",
        "/Applications",
        "/System/Applications",
        "/opt",
        "/var",
        "/etc",
        "/dev",
        "/cores",
        "/Volumes",
        "/Users"
    ]

    private static let protectedUserRelativeRoots: [String] = [
        "",
        "Documents",
        "Desktop",
        "Pictures",
        "Music",
        "Movies",
        "Downloads",
        "Library",
        "Library/Application Support",
        "Library/Caches",
        "Library/Containers",
        "Library/Group Containers",
        "Library/Keychains",
        "Library/Mail",
        "Library/Messages",
        "Library/Photos",
        "Library/Safari",
        "Library/Calendars",
        "Library/Contacts",
        "Library/Preferences"
    ]

    private static let secretRelativePaths: [String] = [
        ".ssh",
        ".gnupg",
        ".aws",
        ".kube",
        ".netrc",
        ".git-credentials",
        ".config/gh",
        ".config/gcloud",
        ".docker/config.json",
        "Library/Keychains"
    ]

    private static let alwaysBlockedFileNames: Set<String> = [
        ".env",
        ".env.local",
        ".env.production",
        "id_rsa",
        "id_ed25519",
        "id_ecdsa",
        "authorized_keys",
        "known_hosts"
    ]

    public init(
        homeDirectory: URL = FileManager.default.homeDirectoryForCurrentUser,
        allowedRoots: [String]? = nil,
        keepListPaths: [String] = []
    ) {
        let normalizedHome = Self.normalize(homeDirectory.path)
        self.homeDirectory = normalizedHome
        let roots = allowedRoots ?? [normalizedHome]
        self.allowedRoots = roots.map { Self.normalize($0) }
        self.keepListPaths = keepListPaths.map { Self.normalize($0) }
    }

    public static func normalize(_ rawPath: String) -> String {
        let expanded = (rawPath as NSString).expandingTildeInPath
        let url = URL(fileURLWithPath: expanded).standardizedFileURL
        var path = url.path
        while path.count > 1 && path.hasSuffix("/") {
            path.removeLast()
        }
        return path
    }

    public static func isDescendantOrEqual(_ path: String, of root: String) -> Bool {
        if root == "/" { return path.hasPrefix("/") }
        return path == root || path.hasPrefix(root + "/")
    }

    public func isPinned(_ rawPath: String) -> Bool {
        let normalized = Self.normalize(rawPath)
        return keepListPaths.contains { Self.isDescendantOrEqual(normalized, of: $0) }
    }

    public func containsPinnedChild(_ rawPath: String) -> Bool {
        let normalized = Self.normalize(rawPath)
        return keepListPaths.contains { $0 != normalized && Self.isDescendantOrEqual($0, of: normalized) }
    }

    public func validateDeletion(of rawPath: String, allowDirectDownloadsFile: Bool = false) throws -> URL {
        guard !rawPath.isEmpty, !rawPath.contains("\0") else {
            throw SafetyViolation.invalidPath(rawPath)
        }
        guard rawPath.hasPrefix("/") || rawPath.hasPrefix("~") else {
            throw SafetyViolation.invalidPath(rawPath)
        }

        // Reject literal path traversal components before normalization hides them.
        let rawComponents = rawPath.split(separator: "/", omittingEmptySubsequences: true)
        if rawComponents.contains("..") {
            throw SafetyViolation.traversalDetected(rawPath)
        }

        let normalized = Self.normalize(rawPath)

        // Check symlink target escape when the path exists as a symlink.
        let fm = FileManager.default
        if let attrs = try? fm.attributesOfItem(atPath: normalized),
           let fileType = attrs[.type] as? FileAttributeType,
           fileType == .typeSymbolicLink {
            let resolved = URL(fileURLWithPath: normalized).resolvingSymlinksInPath().path
            let withinAllowed = allowedRoots.contains { Self.isDescendantOrEqual(resolved, of: $0) }
            if !withinAllowed {
                throw SafetyViolation.symlinkEscape(rawPath)
            }
        }

        // Resolve parent symlink chain to catch symlinked parent directories pointing to /System etc.
        let resolvedURL = URL(fileURLWithPath: normalized).resolvingSymlinksInPath()
        let resolvedPath = resolvedURL.path

        // 1. Immutable system roots (exact match or outside allowed user boundary)
        if Self.immutableSystemRoots.contains(normalized) || Self.immutableSystemRoots.contains(resolvedPath) {
            throw SafetyViolation.protectedSystemPath(normalized)
        }

        // 2. Enforce allowed root boundary (defaults to home directory; match resolved forms too for /var -> /private/var)
        let allowedResolvedRoots = allowedRoots.map { URL(fileURLWithPath: $0).resolvingSymlinksInPath().path }
        let allowedNormalized = allowedRoots.contains { Self.isDescendantOrEqual(normalized, of: $0) }
        let allowedResolved = allowedResolvedRoots.contains { Self.isDescendantOrEqual(resolvedPath, of: $0) }
        guard allowedNormalized && allowedResolved else {
            throw SafetyViolation.outsideAllowedRoot(normalized)
        }

        // 3. Hard block credential/secret vaults anywhere inside allowed roots
        for secret in Self.secretRelativePaths {
            let secretPath = Self.normalize("\(homeDirectory)/\(secret)")
            if Self.isDescendantOrEqual(normalized, of: secretPath) || Self.isDescendantOrEqual(resolvedPath, of: secretPath) {
                throw SafetyViolation.sensitiveSecretPath(normalized)
            }
        }
        let leafName = URL(fileURLWithPath: normalized).lastPathComponent
        if Self.alwaysBlockedFileNames.contains(leafName) {
            throw SafetyViolation.sensitiveSecretPath(normalized)
        }

        // 4. Protect critical user directories (exact match; Downloads files may be explicitly allowed)
        for rel in Self.protectedUserRelativeRoots {
            let protectedPath = rel.isEmpty ? homeDirectory : Self.normalize("\(homeDirectory)/\(rel)")
            if normalized == protectedPath || resolvedPath == protectedPath {
                throw SafetyViolation.protectedUserPath(normalized)
            }
            // Protect everything inside Keychains, Mail, Messages, Photos, Safari, Calendars, Contacts, Preferences
            let deepProtected: Set<String> = [
                "Library/Keychains", "Library/Mail", "Library/Messages",
                "Library/Photos", "Library/Safari", "Library/Calendars",
                "Library/Contacts", "Library/Preferences"
            ]
            if deepProtected.contains(rel) &&
                (Self.isDescendantOrEqual(normalized, of: protectedPath) || Self.isDescendantOrEqual(resolvedPath, of: protectedPath)) {
                throw SafetyViolation.protectedUserPath(normalized)
            }
        }

        let downloadsPath = Self.normalize("\(homeDirectory)/Downloads")
        if !allowDirectDownloadsFile &&
            (Self.isDescendantOrEqual(normalized, of: downloadsPath) || Self.isDescendantOrEqual(resolvedPath, of: downloadsPath)) {
            throw SafetyViolation.protectedUserPath(normalized)
        }

        // 5. Never allow deleting a Keep List entry or any parent containing a Keep List entry
        if isPinned(normalized) || isPinned(resolvedPath) {
            throw SafetyViolation.pinnedByKeepList(normalized)
        }
        if containsPinnedChild(normalized) || containsPinnedChild(resolvedPath) {
            throw SafetyViolation.containsPinnedDescendant(normalized)
        }

        return URL(fileURLWithPath: normalized)
    }

    public static func runningApplicationNames(from runningApps: [String]? = nil) -> Set<String> {
        if let provided = runningApps {
            return Set(provided.map { $0.lowercased() })
        }
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/bin/ps")
        task.arguments = ["-eo", "comm="]
        let pipe = Pipe()
        task.standardOutput = pipe
        task.standardError = Pipe()
        do {
            try task.run()
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            task.waitUntilExit()
            let text = String(decoding: data, as: UTF8.self)
            var names: Set<String> = []
            for line in text.split(separator: "\n") {
                let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
                if !trimmed.isEmpty {
                    let base = URL(fileURLWithPath: trimmed).lastPathComponent.lowercased()
                    names.insert(base)
                }
            }
            return names
        } catch {
            return []
        }
    }
}
