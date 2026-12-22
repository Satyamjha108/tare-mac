import Foundation

public struct ScannerConfiguration: Sendable {
    public let homeDirectory: URL
    public let applicationsDirectories: [URL]
    public let settings: TareSettings
    public let runningAppNames: Set<String>
    public let minimumItemBytes: Int64

    public init(
        homeDirectory: URL = FileManager.default.homeDirectoryForCurrentUser,
        applicationsDirectories: [URL]? = nil,
        settings: TareSettings = TareSettings(),
        runningAppNames: Set<String>? = nil,
        minimumItemBytes: Int64 = 10 * 1024 * 1024
    ) {
        self.homeDirectory = homeDirectory
        self.applicationsDirectories = applicationsDirectories ?? [
            URL(fileURLWithPath: "/Applications"),
            URL(fileURLWithPath: "/System/Applications"),
            homeDirectory.appendingPathComponent("Applications")
        ]
        self.settings = settings
        self.runningAppNames = runningAppNames ?? SafetyGuard.runningApplicationNames()
        self.minimumItemBytes = minimumItemBytes
    }
}

public actor ScannerEngine {
    public init() {}

    public func runFullScan(
        config: ScannerConfiguration = ScannerConfiguration(),
        onProgress: (@Sendable (String) -> Void)? = nil
    ) async -> ScanReport {
        let start = Date()
        let snapshot = DiskSnapshot.current()
        let safety = SafetyGuard(homeDirectory: config.homeDirectory, keepListPaths: config.settings.keepListPaths)

        onProgress?("Scanning system & developer caches...")
        async let sysCaches = Task.detached(priority: .userInitiated) {
            Self.scanSystemAndAppCaches(config: config, safety: safety)
        }.value

        async let devCaches = Task.detached(priority: .userInitiated) {
            Self.scanDeveloperCaches(config: config, safety: safety)
        }.value

        async let artifacts = Task.detached(priority: .userInitiated) {
            Self.scanProjectArtifacts(config: config, safety: safety)
        }.value

        async let aiScan = Task.detached(priority: .userInitiated) {
            Self.scanAIBloat(config: config, safety: safety)
        }.value

        async let vmScan = Task.detached(priority: .userInitiated) {
            Self.scanVMsAndEmulators(config: config, safety: safety)
        }.value

        async let leftovers = Task.detached(priority: .userInitiated) {
            Self.scanAppLeftovers(config: config, safety: safety)
        }.value

        async let downloads = Task.detached(priority: .userInitiated) {
            Self.scanLargeDownloads(config: config, safety: safety)
        }.value

        let (sysItems, devItems, artItems, aiResult, vmItems, leftoverItems, dlItems) = await (
            sysCaches, devCaches, artifacts, aiScan, vmScan, leftovers, downloads
        )

        onProgress?("Finalizing report...")
        var combined = sysItems + devItems + artItems + aiResult.items + vmItems + leftoverItems + dlItems
        combined.sort { lhs, rhs in
            if lhs.sizeBytes != rhs.sizeBytes { return lhs.sizeBytes > rhs.sizeBytes }
            return lhs.title < rhs.title
        }

        let elapsed = Date().timeIntervalSince(start)
        return ScanReport(
            snapshot: snapshot,
            items: combined,
            ollamaAudit: aiResult.audit,
            scanDurationSeconds: elapsed
        )
    }

    // MARK: - 1. System & App Caches
    public static func scanSystemAndAppCaches(config: ScannerConfiguration, safety: SafetyGuard) -> [ScanItem] {
        let fm = FileManager.default
        let cachesURL = config.homeDirectory.appendingPathComponent("Library/Caches")
        guard let entries = try? fm.contentsOfDirectory(at: cachesURL, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles]) else {
            return []
        }

        // Known developer caches are surfaced under `.devCaches` instead of duplicating here.
        let devCacheNames: Set<String> = ["Homebrew", "pip", "node-gyp", "typescript", "colima", "JetBrains", "CocoaPods", "org.swift.swiftpm"]

        var items: [ScanItem] = []
        for entry in entries {
            if Task.isCancelled { break }
            let name = entry.lastPathComponent
            if devCacheNames.contains(name) { continue }

            // Skip small Apple system caches and keep Apple critical metadata protected
            let isAppleSystem = name.hasPrefix("com.apple.") || name == "GeoServices" || name == "CloudKit"
            let stats = DirectorySizer.measure(at: entry)
            guard stats.sizeBytes >= config.minimumItemBytes else { continue }

            let pinned = safety.isPinned(entry.path)
            let isRunning = Self.matchesRunningProcess(name: name, running: config.runningAppNames)

            // Chrome / Google cache lives nested inside `Google/Chrome`
            if name == "Google" {
                let googleSub = (try? fm.contentsOfDirectory(at: entry, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles])) ?? []
                var handledSub = false
                for sub in googleSub {
                    let subStats = DirectorySizer.measure(at: sub)
                    guard subStats.sizeBytes >= config.minimumItemBytes else { continue }
                    handledSub = true
                    let subPinned = safety.isPinned(sub.path)
                    let subName = sub.lastPathComponent
                    let subRunning = Self.matchesRunningProcess(name: subName, running: config.runningAppNames)
                    var badges: [ItemBadge] = [.regenerable]
                    if subPinned { badges.append(.pinned) }
                    if subRunning { badges.append(.running) }
                    items.append(ScanItem(
                        title: "Google \(subName) Cache",
                        subtitle: TareFormat.abbreviatedPath(sub.path, homeDirectory: config.homeDirectory.path),
                        path: sub.path,
                        sizeBytes: subStats.sizeBytes,
                        fileCount: subStats.fileCount,
                        lastModified: subStats.lastModified,
                        category: .systemCaches,
                        risk: subPinned ? .protected : (subRunning ? .review : .safe),
                        reason: subRunning ? "App appears to be running; close it before clearing for best results." : "Regenerable browser/IDE cache.",
                        badges: badges,
                        isSelected: !subPinned && !subRunning
                    ))
                }
                if handledSub { continue }
            }

            var badges: [ItemBadge] = isAppleSystem ? [] : [.regenerable]
            if pinned { badges.append(.pinned) }
            if isRunning { badges.append(.running) }

            let risk: RiskTier = pinned ? .protected : (isAppleSystem || isRunning ? .review : .safe)
            items.append(ScanItem(
                title: Self.friendlyCacheTitle(name),
                subtitle: TareFormat.abbreviatedPath(entry.path, homeDirectory: config.homeDirectory.path),
                path: entry.path,
                sizeBytes: stats.sizeBytes,
                fileCount: stats.fileCount,
                lastModified: stats.lastModified,
                category: .systemCaches,
                risk: risk,
                reason: isAppleSystem
                    ? "macOS system cache. Safe to review, though macOS manages it automatically."
                    : (isRunning ? "Associated app appears to be running." : "Third-party app cache that regenerates automatically."),
                badges: badges,
                isSelected: risk == .safe
            ))
        }
        return items
    }

    // MARK: - 2. Developer Package Caches
    public static func scanDeveloperCaches(config: ScannerConfiguration, safety: SafetyGuard) -> [ScanItem] {
        let home = config.homeDirectory
        let candidates: [(title: String, relPath: String, risk: RiskTier, reason: String)] = [
            ("Homebrew Download Cache", "Library/Caches/Homebrew", .safe, "Cached bottles and casks. Safe to clear; Homebrew re-downloads on demand."),
            ("JetBrains IDE Caches", "Library/Caches/JetBrains", .safe, "Re-indexable IDE caches (PyCharm, IntelliJ, Toolbox)."),
            ("npm Download Cache", ".npm/_cacache", .safe, "Cached npm package tarballs."),
            ("npx Package Cache", ".npm/_npx", .safe, "Temporary packages downloaded by npx."),
            ("npm Prebuilds", ".npm/_prebuilds", .safe, "Cached native Node prebuilt binaries."),
            ("pnpm Store", ".pnpm-store", .review, "Shared pnpm content-addressable package store."),
            ("Yarn Cache", "Library/Caches/Yarn", .safe, "Cached Yarn package archives."),
            ("Bun Cache", ".bun/install/cache", .safe, "Cached Bun package downloads."),
            ("pip Wheel Cache", "Library/Caches/pip", .safe, "Cached Python wheels and HTTP responses."),
            ("uv Cache", ".cache/uv", .safe, "Cached Python wheels downloaded by uv."),
            ("Gradle Build Cache", ".gradle/caches", .safe, "Cached Gradle dependencies and build outputs."),
            ("Gradle Distributions", ".gradle/wrapper", .review, "Downloaded Gradle wrapper versions (re-downloaded on next build)."),
            ("Maven Local Repository", ".m2/repository", .review, "Cached Maven JARs (re-downloaded on next build)."),
            ("Cargo Crate Registry", ".cargo/registry", .review, "Downloaded Rust crates (re-downloaded on next cargo build)."),
            ("node-gyp Headers", "Library/Caches/node-gyp", .safe, "Cached Node native addon headers."),
            ("TypeScript Cache", "Library/Caches/typescript", .safe, "Cached TypeScript type acquisition files."),
            ("CocoaPods Cache", "Library/Caches/CocoaPods", .safe, "Cached iOS/macOS pod downloads."),
            ("SwiftPM Cache", "Library/Caches/org.swift.swiftpm", .safe, "Cached Swift Package Manager downloads."),
            ("Xcode DerivedData", "Library/Developer/Xcode/DerivedData", .safe, "Rebuildable Xcode build intermediates and indexes."),
            ("Xcode iOS DeviceSupport", "Library/Developer/Xcode/iOS DeviceSupport", .review, "Symbol files for older connected iOS versions."),
            ("Xcode Archives", "Library/Developer/Xcode/Archives", .review, "Exported app archives & dSYMs — keep if you need crash symbolication."),
            ("Colima Download Cache", "Library/Caches/colima", .safe, "Cached Colima VM ISO/images."),
            ("General CLI Cache (~/.cache)", ".cache", .review, "Tool caches (check before deleting if you store Hugging Face weights here).")
        ]

        var items: [ScanItem] = []
        for c in candidates {
            if Task.isCancelled { break }
            let url = home.appendingPathComponent(c.relPath)
            guard FileManager.default.fileExists(atPath: url.path) else { continue }
            let stats = DirectorySizer.measure(at: url)
            guard stats.sizeBytes >= config.minimumItemBytes else { continue }
            let pinned = safety.isPinned(url.path)
            var badges: [ItemBadge] = [.regenerable]
            if pinned { badges.append(.pinned) }
            items.append(ScanItem(
                title: c.title,
                subtitle: TareFormat.abbreviatedPath(url.path, homeDirectory: home.path),
                path: url.path,
                sizeBytes: stats.sizeBytes,
                fileCount: stats.fileCount,
                lastModified: stats.lastModified,
                category: .devCaches,
                risk: pinned ? .protected : c.risk,
                reason: c.reason,
                badges: badges,
                isSelected: !pinned && c.risk == .safe
            ))
        }
        return items
    }

    // MARK: - 3. Project Build Artifacts (Marker-verified!)
    public static func scanProjectArtifacts(config: ScannerConfiguration, safety: SafetyGuard) -> [ScanItem] {
        let fm = FileManager.default
        let home = config.homeDirectory
        var found: [ScanItem] = []
        var visitedPaths = Set<String>()

        for rootPath in config.settings.projectScanRoots {
            let rootURL = URL(fileURLWithPath: rootPath)
            guard fm.fileExists(atPath: rootURL.path) else { continue }
            Self.walkArtifacts(
                at: rootURL,
                depth: 0,
                maxDepth: 5,
                homePath: home.path,
                safety: safety,
                minimumBytes: config.minimumItemBytes,
                visited: &visitedPaths,
                out: &found
            )
        }
        return found
    }

    private static func walkArtifacts(
        at directory: URL,
        depth: Int,
        maxDepth: Int,
        homePath: String,
        safety: SafetyGuard,
        minimumBytes: Int64,
        visited: inout Set<String>,
        out: inout [ScanItem]
    ) {
        if Task.isCancelled || depth > maxDepth { return }
        let fm = FileManager.default
        guard let entries = try? fm.contentsOfDirectory(
            at: directory,
            includingPropertiesForKeys: [.isDirectoryKey, .isSymbolicLinkKey],
            options: []
        ) else { return }

        let siblingNames = Set(entries.map { $0.lastPathComponent })

        for entry in entries {
            if Task.isCancelled { return }
            let name = entry.lastPathComponent
            if name == ".git" || name == ".hg" || name == ".svn" || name.hasSuffix(".app") { continue }
            guard let vals = try? entry.resourceValues(forKeys: [.isDirectoryKey, .isSymbolicLinkKey]),
                  vals.isDirectory == true,
                  vals.isSymbolicLink != true else { continue }

            let stdPath = entry.standardizedFileURL.path
            guard !visited.contains(stdPath) else { continue }

            if let match = Self.artifactMatch(name: name, parentURL: directory, siblingNames: siblingNames) {
                visited.insert(stdPath)
                let stats = DirectorySizer.measure(at: entry)
                guard stats.sizeBytes >= minimumBytes else { continue }
                let pinned = safety.isPinned(stdPath)
                let projectName = directory.lastPathComponent
                var badges: [ItemBadge] = [.regenerable]
                if pinned { badges.append(.pinned) }
                out.append(ScanItem(
                    title: "\(projectName) / \(name)",
                    subtitle: TareFormat.abbreviatedPath(stdPath, homeDirectory: homePath),
                    path: stdPath,
                    sizeBytes: stats.sizeBytes,
                    fileCount: stats.fileCount,
                    lastModified: stats.lastModified,
                    category: .projectArtifacts,
                    risk: pinned ? .protected : .review,
                    reason: match,
                    badges: badges,
                    isSelected: false
                ))
                // Do not descend inside a matched artifact directory.
                continue
            }

            if depth < maxDepth {
                Self.walkArtifacts(
                    at: entry,
                    depth: depth + 1,
                    maxDepth: maxDepth,
                    homePath: homePath,
                    safety: safety,
                    minimumBytes: minimumBytes,
                    visited: &visited,
                    out: &out
                )
            }
        }
    }

    private static func artifactMatch(name: String, parentURL: URL, siblingNames: Set<String>) -> String? {
        switch name {
        case "node_modules":
            if siblingNames.contains("package.json") {
                return "Node.js dependencies (restore anytime with npm/pnpm/yarn install)."
            }
        case "target":
            if siblingNames.contains("Cargo.toml") || siblingNames.contains("pom.xml") {
                return "Rust/Maven build output (rebuildable via cargo build / mvn package)."
            }
        case ".venv", "venv", ".venv_test":
            let cfg = parentURL.appendingPathComponent(name).appendingPathComponent("pyvenv.cfg")
            if FileManager.default.fileExists(atPath: cfg.path) {
                return "Python virtual environment (verified via pyvenv.cfg; rebuild from requirements/pyproject)."
            }
        case "__pycache__":
            return "Compiled Python bytecode cache."
        case ".next":
            if siblingNames.contains("package.json") { return "Next.js build cache." }
        case ".turbo":
            if siblingNames.contains("package.json") { return "Turborepo local build cache." }
        case ".dart_tool":
            if siblingNames.contains("pubspec.yaml") { return "Dart/Flutter build cache." }
        case "Pods":
            if siblingNames.contains("Podfile") { return "CocoaPods dependencies (restore with pod install)." }
        case "build":
            if siblingNames.contains("build.gradle") || siblingNames.contains("build.gradle.kts") || siblingNames.contains("pubspec.yaml") {
                return "Gradle/Flutter build output directory."
            }
        default:
            break
        }
        return nil
    }

    // MARK: - 4. Local AI Models & Bloat
    public static func scanAIBloat(config: ScannerConfiguration, safety: SafetyGuard) -> (items: [ScanItem], audit: OllamaAuditReport) {
        let home = config.homeDirectory
        var items: [ScanItem] = []

        let ollamaRoot = OllamaAuditor.defaultRoot(homeDirectory: home)
        let audit = OllamaAuditor.audit(modelsRoot: ollamaRoot)

        for manifest in audit.manifests {
            let pinned = safety.isPinned(manifest.manifestPath)
            if manifest.isHiddenInternal && manifest.uniqueBytes > 0 {
                items.append(ScanItem(
                    id: "ollama:manifest:\(manifest.manifestPath)",
                    title: "Ollama: \(manifest.displayName)",
                    subtitle: "\(manifest.uniqueBlobCount) unique blobs (\(manifest.sharedBlobCount) shared, untouched)",
                    path: manifest.manifestPath,
                    sizeBytes: manifest.uniqueBytes,
                    fileCount: manifest.uniqueBlobCount,
                    lastModified: manifest.lastModified,
                    category: .aiModels,
                    risk: pinned ? .protected : .review,
                    reason: "Hidden internal Ollama runner manifest with zero overlap with your visible models. Deleting removes only its unique blobs.",
                    badges: pinned ? [.duplicate, .pinned] : [.duplicate, .orphaned],
                    deletionKind: .ollamaManifest,
                    isSelected: false
                ))
            } else if !manifest.isHiddenInternal {
                items.append(ScanItem(
                    id: "ollama:active:\(manifest.manifestPath)",
                    title: "Ollama Model: \(manifest.displayName)",
                    subtitle: "\(manifest.blobCount) blobs · \(manifest.format ?? "model")",
                    path: manifest.manifestPath,
                    sizeBytes: manifest.totalBytes,
                    fileCount: manifest.blobCount,
                    lastModified: manifest.lastModified,
                    category: .aiModels,
                    risk: .protected,
                    reason: "Active Ollama model shown in `ollama list`. Protected from cleanup.",
                    badges: [.activeApp],
                    deletionKind: .ollamaManifest,
                    isSelected: false
                ))
            }
        }

        // Group orphan blobs > 1 MB (or any individual huge orphan blob)
        for blob in audit.orphanBlobs where blob.sizeBytes >= 1024 * 1024 {
            let pinned = safety.isPinned(blob.path)
            items.append(ScanItem(
                id: "ollama:orphan:\(blob.path)",
                title: "Ollama Orphan Blob",
                subtitle: String(blob.name.prefix(24)) + "...",
                path: blob.path,
                sizeBytes: blob.sizeBytes,
                fileCount: 1,
                lastModified: blob.lastModified,
                category: .aiModels,
                risk: pinned ? .protected : .safe,
                reason: "Unreferenced by every Ollama manifest on disk.",
                badges: pinned ? [.orphaned, .pinned] : [.orphaned],
                deletionKind: .ollamaOrphanBlob,
                isSelected: !pinned
            ))
        }

        // LM Studio breakdown (clearly separates models from runtime bloat!)
        let lmRoot = home.appendingPathComponent(".lmstudio")
        if FileManager.default.fileExists(atPath: lmRoot.path) {
            let lmParts: [(label: String, sub: String, risk: RiskTier, reason: String)] = [
                ("LM Studio Extensions", "extensions", .review, "Downloaded inference runtimes (MLX/llama.cpp engines)."),
                ("LM Studio Internal Cache", ".internal", .review, "Internal LM Studio runtime & cache state."),
                ("LM Studio Models", "models", .review, "Downloaded GGUF/MLX model weights.")
            ]
            for part in lmParts {
                let url = lmRoot.appendingPathComponent(part.sub)
                guard FileManager.default.fileExists(atPath: url.path) else { continue }
                let stats = DirectorySizer.measure(at: url)
                guard stats.sizeBytes >= config.minimumItemBytes else { continue }
                let pinned = safety.isPinned(url.path)
                items.append(ScanItem(
                    title: part.label,
                    subtitle: TareFormat.abbreviatedPath(url.path, homeDirectory: home.path),
                    path: url.path,
                    sizeBytes: stats.sizeBytes,
                    fileCount: stats.fileCount,
                    lastModified: stats.lastModified,
                    category: .aiModels,
                    risk: pinned ? .protected : part.risk,
                    reason: part.reason,
                    badges: pinned ? [.pinned] : [],
                    isSelected: false
                ))
            }
        }

        // Hugging Face cache
        let hfURL = home.appendingPathComponent(".cache/huggingface/hub")
        if FileManager.default.fileExists(atPath: hfURL.path) {
            let stats = DirectorySizer.measure(at: hfURL)
            if stats.sizeBytes >= config.minimumItemBytes {
                let pinned = safety.isPinned(hfURL.path)
                items.append(ScanItem(
                    title: "Hugging Face Hub Cache",
                    subtitle: TareFormat.abbreviatedPath(hfURL.path, homeDirectory: home.path),
                    path: hfURL.path,
                    sizeBytes: stats.sizeBytes,
                    fileCount: stats.fileCount,
                    lastModified: stats.lastModified,
                    category: .aiModels,
                    risk: pinned ? .protected : .review,
                    reason: "Cached Transformers/Diffusion model weights.",
                    badges: pinned ? [.pinned] : [.regenerable],
                    isSelected: false
                ))
            }
        }

        return (items, audit)
    }

    // MARK: - 5. VMs & Emulators (Active vs Orphaned!)
    public static func scanVMsAndEmulators(config: ScannerConfiguration, safety: SafetyGuard) -> [ScanItem] {
        let fm = FileManager.default
        let home = config.homeDirectory
        let installedApps = Self.installedAppNamesAndBundleIDs(in: config.applicationsDirectories)
        var items: [ScanItem] = []

        // Known emulator / container VM descriptors
        let descriptors: [(title: String, relPath: String, matchTokens: [String], isLogOrCache: Bool)] = [
            ("MuMu Player VM Data", "Library/Application Support/com.netease.mumu.nemux/vms", ["mumu", "nemux"], false),
            ("MuMu Player Logs", "Library/Application Support/com.netease.mumu.nemux/logs", ["mumu", "nemux"], true),
            ("MuMu Player Global (Old Data)", "Library/Application Support/com.netease.mumu.nemux-global", ["mumuplayerpro", "nemux-global"], false),
            ("Avo Android Emulator", "Library/Application Support/Avo", ["avo"], false),
            ("Colima Docker VM", ".colima/_lima", ["colima"], false),
            ("Docker Desktop Disk", "Library/Containers/com.docker.docker/Data/vms", ["docker"], false),
            ("Android Emulator AVDs", ".android/avd", ["android studio"], false),
            ("BlueStacks VM Data", "Library/Application Support/BlueStacks", ["bluestacks"], false),
            ("Genymotion VMs", ".Genymobile/Genymotion/deployed", ["genymotion"], false),
            ("OrbStack Data", ".orbstack", ["orbstack"], false),
            ("UTM Virtual Machines", "Library/Containers/com.utmapp.UTM/Data/Documents", ["utm"], false)
        ]

        for d in descriptors {
            let url = home.appendingPathComponent(d.relPath)
            guard fm.fileExists(atPath: url.path) else { continue }
            let stats = DirectorySizer.measure(at: url)
            let minBytes: Int64 = d.isLogOrCache ? 1_000_000 : config.minimumItemBytes
            guard stats.sizeBytes >= minBytes else { continue }

            let pinned = safety.isPinned(url.path)
            let appInstalled = d.matchTokens.contains { token in
                installedApps.contains { $0.contains(token) }
            }

            var badges: [ItemBadge] = d.isLogOrCache ? [.regenerable] : [.sparseVM]
            if pinned { badges.append(.pinned) }
            if !appInstalled && !d.isLogOrCache {
                badges.append(.appRemoved)
                badges.append(.orphaned)
            } else if appInstalled && !d.isLogOrCache {
                badges.append(.activeApp)
            }

            let risk: RiskTier
            if pinned {
                risk = .protected
            } else if d.isLogOrCache {
                risk = .safe
            } else {
                risk = .review
            }

            let reason: String
            if d.isLogOrCache {
                reason = "Emulator diagnostic logs — safe to clear without touching VM game/app data."
            } else if !appInstalled {
                reason = "Parent app does not appear to be installed in /Applications. Likely orphaned VM data."
            } else {
                reason = "Active VM/emulator data (contains installed apps, game saves, or container images)."
            }

            items.append(ScanItem(
                title: d.title,
                subtitle: TareFormat.abbreviatedPath(url.path, homeDirectory: home.path),
                path: url.path,
                sizeBytes: stats.sizeBytes,
                fileCount: stats.fileCount,
                lastModified: stats.lastModified,
                category: .vmsAndEmulators,
                risk: risk,
                reason: reason,
                badges: badges,
                isSelected: risk == .safe
            ))
        }
        return items
    }

    // MARK: - 6. Uninstalled App Leftovers (Conservative High-Confidence Matching)
    public static func scanAppLeftovers(config: ScannerConfiguration, safety: SafetyGuard) -> [ScanItem] {
        let fm = FileManager.default
        let home = config.homeDirectory
        let appSupport = home.appendingPathComponent("Library/Application Support")
        guard let entries = try? fm.contentsOfDirectory(at: appSupport, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles]) else {
            return []
        }

        let installedTokens = Self.installedAppNamesAndBundleIDs(in: config.applicationsDirectories)
        let ignorePrefixes: Set<String> = [
            "com.apple.", "Apple", "AddressBook", "CallHistory", "CloudDocs", "CrashReporter",
            "DiskImages", "Dock", "FaceTime", "FileProvider", "iCloud", "Knowledge", "MobileSync",
            "NotificationCenter", "SyncServices", "Tare", "Google", "JetBrains", "Microsoft",
            "Code", "Cursor", "Antigravity", "com.netease.mumu.nemux", "Avo", "cloud-code",
            "com.docker", "GitKraken", "FluidAudio", "CEF", "Caches", "Wallpaper"
        ]

        var items: [ScanItem] = []
        for entry in entries {
            if Task.isCancelled { break }
            let name = entry.lastPathComponent
            // Skip known system / already-categorized folders
            if ignorePrefixes.contains(where: { name == $0 || name.hasPrefix($0) }) { continue }
            // Only flag reverse-DNS bundle-style folders for higher confidence (avoids false positives on CLI tools)
            let looksLikeBundleID = name.split(separator: ".").count >= 3
            guard looksLikeBundleID else { continue }

            let lower = name.lowercased()
            let parts = lower.split(separator: ".").map(String.init)
            let lastToken = parts.last ?? lower
            let isInstalled = installedTokens.contains { installed in
                installed == lower || installed.contains(lower) || (lastToken.count >= 4 && installed.contains(lastToken))
            }
            guard !isInstalled else { continue }

            let stats = DirectorySizer.measure(at: entry)
            guard stats.sizeBytes >= 50 * 1024 * 1024 else { continue }
            let pinned = safety.isPinned(entry.path)
            items.append(ScanItem(
                title: name,
                subtitle: TareFormat.abbreviatedPath(entry.path, homeDirectory: home.path),
                path: entry.path,
                sizeBytes: stats.sizeBytes,
                fileCount: stats.fileCount,
                lastModified: stats.lastModified,
                category: .appLeftovers,
                risk: pinned ? .protected : .review,
                reason: "Bundle-ID folder in Application Support with no matching app found in /Applications.",
                badges: pinned ? [.appRemoved, .pinned] : [.appRemoved, .orphaned],
                isSelected: false
            ))
        }
        return items
    }

    // MARK: - 7. Large Downloads (Always Review & Unchecked!)
    public static func scanLargeDownloads(config: ScannerConfiguration, safety: SafetyGuard) -> [ScanItem] {
        let fm = FileManager.default
        let downloadsURL = config.homeDirectory.appendingPathComponent("Downloads")
        guard let entries = try? fm.contentsOfDirectory(
            at: downloadsURL,
            includingPropertiesForKeys: [.isRegularFileKey, .isSymbolicLinkKey, .totalFileAllocatedSizeKey, .fileAllocatedSizeKey, .fileSizeKey, .contentModificationDateKey],
            options: [.skipsHiddenFiles]
        ) else {
            return []
        }

        let threshold = max(1, config.settings.largeDownloadThresholdBytes)
        var items: [ScanItem] = []
        for entry in entries {
            guard let vals = try? entry.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey, .totalFileAllocatedSizeKey, .fileAllocatedSizeKey, .fileSizeKey, .contentModificationDateKey]),
                  vals.isRegularFile == true,
                  vals.isSymbolicLink != true else { continue }
            let size = Int64(vals.totalFileAllocatedSize ?? vals.fileAllocatedSize ?? vals.fileSize ?? 0)
            guard size >= threshold else { continue }
            let pinned = safety.isPinned(entry.path)
            items.append(ScanItem(
                title: entry.lastPathComponent,
                subtitle: TareFormat.abbreviatedPath(entry.path, homeDirectory: config.homeDirectory.path),
                path: entry.path,
                sizeBytes: size,
                fileCount: 1,
                lastModified: vals.contentModificationDate,
                category: .downloads,
                risk: pinned ? .protected : .review,
                reason: "Large file in ~/Downloads. Always unchecked by default — review before removing.",
                badges: pinned ? [.pinned] : [],
                isSelected: false
            ))
        }
        return items
    }

    // MARK: - Helpers
    private static func friendlyCacheTitle(_ raw: String) -> String {
        switch raw {
        case "com.spotify.client": return "Spotify Cache"
        case "com.google.GeminiMacOS": return "Gemini Desktop Cache"
        case "ai.opencode.desktop": return "OpenCode Desktop Cache"
        case "puccinialin": return "Puccinialin Cache"
        case "copilot": return "Copilot Cache"
        case "antigravity": return "Antigravity Cache"
        case "GeoServices": return "Apple Maps GeoServices Cache"
        default:
            if raw.hasPrefix("com.apple.") {
                return raw.replacingOccurrences(of: "com.apple.", with: "Apple ")
            }
            return raw
        }
    }

    private static func matchesRunningProcess(name: String, running: Set<String>) -> Bool {
        let lower = name.lowercased()
        let keyTokens: [(cacheKey: String, processTokens: [String])] = [
            ("chrome", ["google chrome", "chrome"]),
            ("spotify", ["spotify"]),
            ("jetbrains", ["pycharm", "idea", "webstorm", "goland", "clion", "rider"]),
            ("lmstudio", ["lm studio"]),
            ("gemini", ["gemini"]),
            ("mumu", ["mumu", "nemux"]),
            ("opencode", ["opencode"]),
            ("code", ["electron", "code"])
        ]
        for pair in keyTokens where lower.contains(pair.cacheKey) {
            if pair.processTokens.contains(where: { tok in running.contains(where: { $0.contains(tok) }) }) {
                return true
            }
        }
        return false
    }

    public static func installedAppNamesAndBundleIDs(in directories: [URL]) -> Set<String> {
        let fm = FileManager.default
        var tokens = Set<String>()
        for dir in directories {
            guard let entries = try? fm.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles]) else { continue }
            for entry in entries where entry.pathExtension == "app" {
                let appName = entry.deletingPathExtension().lastPathComponent.lowercased()
                tokens.insert(appName)
                tokens.insert(appName.replacingOccurrences(of: " ", with: ""))
                let plistURL = entry.appendingPathComponent("Contents/Info.plist")
                if let data = try? Data(contentsOf: plistURL),
                   let plist = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any] {
                    if let bundleID = plist["CFBundleIdentifier"] as? String {
                        tokens.insert(bundleID.lowercased())
                    }
                    if let cfName = plist["CFBundleName"] as? String {
                        tokens.insert(cfName.lowercased())
                    }
                }
            }
        }
        // Include Homebrew CLI formulae that own VM folders (e.g., colima)
        for cli in ["/opt/homebrew/bin/colima", "/usr/local/bin/colima"] where fm.fileExists(atPath: cli) {
            tokens.insert("colima")
        }
        return tokens
    }
}
