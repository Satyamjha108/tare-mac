import Foundation
import Testing
@testable import TareCore

@Suite("TareCore Safety, Auditor & Cleaner Tests")
struct TareCoreTests {
    private func makeTempRoot() throws -> URL {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("tare-tests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        return root
    }

    // MARK: - SafetyGuard Tests

    @Test("Blocks system roots and critical user directories")
    func safetyGuardBlocksSystemAndUserRoots() throws {
        let tempRoot = try makeTempRoot()
        defer { try? FileManager.default.removeItem(at: tempRoot) }
        let guardObj = SafetyGuard(homeDirectory: tempRoot)

        for sysPath in ["/", "/System", "/usr", "/bin", "/Library", "/Applications", "/etc"] {
            #expect(throws: (any Error).self) {
                try guardObj.validateDeletion(of: sysPath)
            }
        }

        for rel in ["", "Documents", "Desktop", "Pictures", "Library", "Library/Keychains", "Library/Mail", "Library/Safari", "Downloads"] {
            let p = rel.isEmpty ? tempRoot.path : tempRoot.appendingPathComponent(rel).path
            #expect(throws: (any Error).self) {
                try guardObj.validateDeletion(of: p)
            }
        }
    }

    @Test("Blocks credential vaults, .env files, and path traversal")
    func safetyGuardBlocksSecretsAndTraversal() throws {
        let tempRoot = try makeTempRoot()
        defer { try? FileManager.default.removeItem(at: tempRoot) }
        let guardObj = SafetyGuard(homeDirectory: tempRoot)

        let secretPaths = [
            tempRoot.appendingPathComponent(".ssh/id_ed25519").path,
            tempRoot.appendingPathComponent(".gnupg/secring.gpg").path,
            tempRoot.appendingPathComponent(".aws/credentials").path,
            tempRoot.appendingPathComponent("Projects/app/.env").path,
            tempRoot.appendingPathComponent("Projects/app/.env.local").path,
            tempRoot.appendingPathComponent("Library/Caches/../../.ssh").path
        ]

        for p in secretPaths {
            #expect(throws: (any Error).self) {
                try guardObj.validateDeletion(of: p)
            }
        }
    }

    @Test("Blocks symlinks escaping home boundary")
    func safetyGuardBlocksSymlinkEscape() throws {
        let tempRoot = try makeTempRoot()
        defer { try? FileManager.default.removeItem(at: tempRoot) }
        let link = tempRoot.appendingPathComponent("Library/Caches/evil-link")
        try FileManager.default.createDirectory(at: link.deletingLastPathComponent(), withIntermediateDirectories: true)
        try FileManager.default.createSymbolicLink(atPath: link.path, withDestinationPath: "/System")

        let guardObj = SafetyGuard(homeDirectory: tempRoot)
        #expect(throws: SafetyViolation.symlinkEscape(link.path)) {
            try guardObj.validateDeletion(of: link.path)
        }
    }

    @Test("Protects Keep List items, descendants, and parent folders")
    func safetyGuardProtectsKeepListAndParents() throws {
        let tempRoot = try makeTempRoot()
        defer { try? FileManager.default.removeItem(at: tempRoot) }
        let vmPath = tempRoot.appendingPathComponent("Library/Application Support/com.netease.mumu.nemux/vms").path
        let parentPath = tempRoot.appendingPathComponent("Library/Application Support/com.netease.mumu.nemux").path
        let childPath = tempRoot.appendingPathComponent("Library/Application Support/com.netease.mumu.nemux/vms/0/data.qcow2").path
        let safeCache = tempRoot.appendingPathComponent("Library/Caches/SomeApp").path

        let guardObj = SafetyGuard(homeDirectory: tempRoot, keepListPaths: [vmPath])

        #expect(throws: SafetyViolation.pinnedByKeepList(vmPath)) {
            try guardObj.validateDeletion(of: vmPath)
        }
        #expect(throws: (any Error).self) {
            try guardObj.validateDeletion(of: childPath)
        }
        #expect(throws: SafetyViolation.containsPinnedDescendant(parentPath)) {
            try guardObj.validateDeletion(of: parentPath)
        }
        let validated = try guardObj.validateDeletion(of: safeCache)
        #expect(validated.path == SafetyGuard.normalize(safeCache))
    }

    @Test("Enforces direct Downloads file policy")
    func safetyGuardEnforcesDownloadsPolicy() throws {
        let tempRoot = try makeTempRoot()
        defer { try? FileManager.default.removeItem(at: tempRoot) }
        let guardObj = SafetyGuard(homeDirectory: tempRoot)
        let video = tempRoot.appendingPathComponent("Downloads/wallpaper.mp4").path

        #expect(throws: (any Error).self) {
            try guardObj.validateDeletion(of: video, allowDirectDownloadsFile: false)
        }
        let validated = try guardObj.validateDeletion(of: video, allowDirectDownloadsFile: true)
        #expect(validated.path == SafetyGuard.normalize(video))
    }

    // MARK: - OllamaAuditor & Safe Cleanup Tests

    @Test("Detects hidden Ollama duplicate and strictly preserves shared blobs")
    func ollamaAuditorPreservesSharedBlobsAndDetectsHiddenDuplicate() throws {
        let tempRoot = try makeTempRoot()
        defer { try? FileManager.default.removeItem(at: tempRoot) }
        let models = tempRoot.appendingPathComponent(".ollama/models")
        let manifests = models.appendingPathComponent("manifests/registry.ollama.ai/library")
        let blobs = models.appendingPathComponent("blobs")
        let activeDir = manifests.appendingPathComponent("qwen3.5")
        let hiddenDir = manifests.appendingPathComponent("llamacpp")

        try FileManager.default.createDirectory(at: activeDir, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: hiddenDir, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: blobs, withIntermediateDirectories: true)

        let sharedHash = "sha256:1111111111111111111111111111111111111111111111111111111111111111"
        let activeOnlyHash = "sha256:2222222222222222222222222222222222222222222222222222222222222222"
        let hiddenOnlyHash = "sha256:3333333333333333333333333333333333333333333333333333333333333333"
        let orphanHash = "sha256:4444444444444444444444444444444444444444444444444444444444444444"
        let hiddenManifestName = String(repeating: "a", count: 64)

        try Data(repeating: 0x01, count: 4096).write(to: blobs.appendingPathComponent(sharedHash.replacingOccurrences(of: ":", with: "-")))
        try Data(repeating: 0x02, count: 8192).write(to: blobs.appendingPathComponent(activeOnlyHash.replacingOccurrences(of: ":", with: "-")))
        try Data(repeating: 0x03, count: 16384).write(to: blobs.appendingPathComponent(hiddenOnlyHash.replacingOccurrences(of: ":", with: "-")))
        try Data(repeating: 0x04, count: 2048).write(to: blobs.appendingPathComponent(orphanHash.replacingOccurrences(of: ":", with: "-")))
        try Data("{}".utf8).write(to: blobs.appendingPathComponent("sha256-\(hiddenManifestName)"))

        let activeJSON = """
        {"schemaVersion":2,"layers":[{"digest":"\(sharedHash)"},{"digest":"\(activeOnlyHash)"}]}
        """
        let hiddenJSON = """
        {"schemaVersion":2,"runner":"llamacpp","format":"gguf","layers":[{"digest":"\(sharedHash)"},{"digest":"\(hiddenOnlyHash)","from":"qwen3.5:9b"}]}
        """
        let activeManifestURL = activeDir.appendingPathComponent("9b-mlx")
        let hiddenManifestURL = hiddenDir.appendingPathComponent(hiddenManifestName)
        try Data(activeJSON.utf8).write(to: activeManifestURL)
        try Data(hiddenJSON.utf8).write(to: hiddenManifestURL)

        let audit = OllamaAuditor.audit(modelsRoot: models)
        #expect(audit.manifests.count == 2)
        #expect(audit.orphanBlobs.contains { $0.name == orphanHash.replacingOccurrences(of: ":", with: "-") })

        let hiddenReport = try #require(audit.manifests.first { $0.isHiddenInternal })
        #expect(hiddenReport.uniqueBlobCount == 1)
        #expect(hiddenReport.sharedBlobCount == 1)

        // Clean hidden manifest using CleanerEngine and verify shared + active-only blobs survive.
        let safety = SafetyGuard(homeDirectory: tempRoot)
        let cleaner = CleanerEngine(safety: safety)
        let item = ScanItem(
            title: "Hidden dup",
            subtitle: "",
            path: hiddenManifestURL.path,
            sizeBytes: hiddenReport.uniqueBytes,
            category: .aiModels,
            risk: .review,
            reason: "dup",
            deletionKind: .ollamaManifest,
            isSelected: true
        )
        let result = cleaner.clean(items: [item], mode: .permanent, dryRun: false)
        #expect(result.cleanedItems.count == 1)
        #expect(result.failures.isEmpty)

        #expect(!FileManager.default.fileExists(atPath: hiddenManifestURL.path))
        #expect(!FileManager.default.fileExists(atPath: blobs.appendingPathComponent(hiddenOnlyHash.replacingOccurrences(of: ":", with: "-")).path))
        #expect(FileManager.default.fileExists(atPath: activeManifestURL.path))
        #expect(FileManager.default.fileExists(atPath: blobs.appendingPathComponent(sharedHash.replacingOccurrences(of: ":", with: "-")).path))
        #expect(FileManager.default.fileExists(atPath: blobs.appendingPathComponent(activeOnlyHash.replacingOccurrences(of: ":", with: "-")).path))
    }

    // MARK: - DirectorySizer & Symlink Loop Test

    @Test("DirectorySizer ignores symlink loops and counts real files")
    func directorySizerIgnoresSymlinkLoops() throws {
        let tempRoot = try makeTempRoot()
        defer { try? FileManager.default.removeItem(at: tempRoot) }
        let dir = tempRoot.appendingPathComponent("loop-dir")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        try Data(repeating: 0xAA, count: 4096).write(to: dir.appendingPathComponent("file.bin"))
        try FileManager.default.createSymbolicLink(atPath: dir.appendingPathComponent("self").path, withDestinationPath: dir.path)

        let stats = DirectorySizer.measure(at: dir)
        #expect(stats.fileCount == 1)
        #expect(stats.sizeBytes > 0)
    }

    // MARK: - ScannerEngine Marker Tests

    @Test("Artifact scanner requires marker files before flagging folders")
    func projectArtifactScannerUsesMarkerVerification() throws {
        let tempRoot = try makeTempRoot()
        defer { try? FileManager.default.removeItem(at: tempRoot) }
        let projects = tempRoot.appendingPathComponent("Projects")
        let rustProj = projects.appendingPathComponent("real-rust")
        let fakeTarget = projects.appendingPathComponent("not-rust/target")
        let pyProj = projects.appendingPathComponent("real-py")
        let fakeVenv = projects.appendingPathComponent("not-py/.venv")

        try FileManager.default.createDirectory(at: rustProj.appendingPathComponent("target"), withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: fakeTarget, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: pyProj.appendingPathComponent(".venv"), withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: fakeVenv, withIntermediateDirectories: true)

        try Data("[package]\nname='x'".utf8).write(to: rustProj.appendingPathComponent("Cargo.toml"))
        try Data(repeating: 1, count: 1024).write(to: rustProj.appendingPathComponent("target/bin"))
        try Data(repeating: 1, count: 1024).write(to: fakeTarget.appendingPathComponent("notes.txt"))
        try Data("home = /usr/bin".utf8).write(to: pyProj.appendingPathComponent(".venv/pyvenv.cfg"))
        try Data(repeating: 1, count: 1024).write(to: pyProj.appendingPathComponent(".venv/lib"))
        try Data(repeating: 1, count: 1024).write(to: fakeVenv.appendingPathComponent("keep.txt"))

        let settings = TareSettings(projectScanRoots: [projects.path])
        let config = ScannerConfiguration(homeDirectory: tempRoot, settings: settings, runningAppNames: [], minimumItemBytes: 1)
        let safety = SafetyGuard(homeDirectory: tempRoot)
        let items = ScannerEngine.scanProjectArtifacts(config: config, safety: safety)

        let titles = Set(items.map(\.title))
        #expect(titles.contains("real-rust / target"))
        #expect(!titles.contains("not-rust / target"))
        #expect(titles.contains("real-py / .venv"))
        #expect(!titles.contains("not-py / .venv"))
    }

    // MARK: - CleanerEngine Dry Run & History Tests

    @Test("Dry run preserves files on disk and records history without inflating freed bytes")
    func cleanerDryRunDoesNotDeleteAndLogsHistory() throws {
        let tempRoot = try makeTempRoot()
        defer { try? FileManager.default.removeItem(at: tempRoot) }
        let cache = tempRoot.appendingPathComponent("Library/Caches/TestApp")
        try FileManager.default.createDirectory(at: cache, withIntermediateDirectories: true)
        try Data(repeating: 0x55, count: 8192).write(to: cache.appendingPathComponent("data.cache"))

        let store = TareStore(supportDirectory: tempRoot.appendingPathComponent("TareStore"))
        let safety = SafetyGuard(homeDirectory: tempRoot)
        let cleaner = CleanerEngine(safety: safety, store: store)

        let item = ScanItem(
            title: "TestApp Cache",
            subtitle: "",
            path: cache.path,
            sizeBytes: 8192,
            category: .systemCaches,
            risk: .safe,
            reason: "test",
            isSelected: true
        )

        let dryReport = cleaner.clean(items: [item], mode: .permanent, dryRun: true)
        #expect(dryReport.cleanedItems.count == 1)
        #expect(FileManager.default.fileExists(atPath: cache.path))
        #expect(store.loadHistory().count == 1)
        #expect(store.loadHistory()[0].wasDryRun)
        #expect(store.totalHistoricalBytesFreed() == 0)
    }

    @Test("Cleaner refuses Keep List pinned items even if marked safe")
    func cleanerRefusesProtectedItems() throws {
        let tempRoot = try makeTempRoot()
        defer { try? FileManager.default.removeItem(at: tempRoot) }
        let folder = tempRoot.appendingPathComponent("Library/Caches/PinnedApp")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try Data(repeating: 0x22, count: 1024).write(to: folder.appendingPathComponent("a.bin"))

        let safety = SafetyGuard(homeDirectory: tempRoot, keepListPaths: [folder.path])
        let cleaner = CleanerEngine(safety: safety)
        let item = ScanItem(
            title: "PinnedApp",
            subtitle: "",
            path: folder.path,
            sizeBytes: 1024,
            category: .systemCaches,
            risk: .safe,
            reason: "test",
            isSelected: true
        )

        let report = cleaner.clean(items: [item], mode: .permanent, dryRun: false)
        #expect(report.cleanedItems.isEmpty)
        #expect(report.failures.count == 1)
        #expect(FileManager.default.fileExists(atPath: folder.path))
    }
}
