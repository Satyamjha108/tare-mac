import Foundation
import TareCore

@main
struct TareCLI {
    static func main() async {
        let args = Array(CommandLine.arguments.dropFirst())
        guard let command = args.first else {
            printUsage()
            return
        }

        let store = TareStore()
        var settings = store.loadSettings()

        switch command {
        case "scan":
            await runScan(args: Array(args.dropFirst()), settings: settings)
        case "audit-ollama":
            runOllamaAudit(args: Array(args.dropFirst()))
        case "clean":
            await runClean(args: Array(args.dropFirst()), settings: settings, store: store)
        case "keep":
            runKeep(args: Array(args.dropFirst()), settings: &settings, store: store)
        case "-h", "--help", "help":
            printUsage()
        case "-v", "--version", "version":
            print("tare 1.0.0")
        default:
            fputs("Unknown command: \(command)\n\n", stderr)
            printUsage()
            exit(1)
        }
    }

    private static func printUsage() {
        print("""
        tare — Subtract the dead weight from your Mac (v1.0.0)

        USAGE:
          tare scan [--json] [--category <id>]
          tare audit-ollama [--json]
          tare clean --safe [--dry-run] [--permanent]
          tare keep list | add <path> | remove <path>
          tare version

        CATEGORIES:
          systemCaches, devCaches, projectArtifacts, aiModels,
          vmsAndEmulators, appLeftovers, downloads

        SAFETY:
          • Zero telemetry, zero network access, zero root daemon.
          • Trash-first by default; permanent deletion requires --permanent.
          • Immutable blocklist protects system roots, user data, and credentials.
        """)
    }

    private static func runScan(args: [String], settings: TareSettings) async {
        let asJSON = args.contains("--json")
        var filterCategory: ScanCategory?
        if let idx = args.firstIndex(of: "--category"), idx + 1 < args.count {
            let raw = args[idx + 1]
            guard let cat = ScanCategory(rawValue: raw) else {
                fputs("Invalid category: \(raw)\n", stderr)
                exit(1)
            }
            filterCategory = cat
        }

        let engine = ScannerEngine()
        let report = await engine.runFullScan(config: ScannerConfiguration(settings: settings))
        let items = filterCategory == nil ? report.items : report.items.filter { $0.category == filterCategory }

        if asJSON {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            encoder.dateEncodingStrategy = .iso8601
            let filteredReport = ScanReport(
                snapshot: report.snapshot,
                items: items,
                ollamaAudit: report.ollamaAudit,
                scanDurationSeconds: report.scanDurationSeconds,
                scannedAt: report.scannedAt
            )
            if let data = try? encoder.encode(filteredReport) {
                print(String(decoding: data, as: UTF8.self))
            }
            return
        }

        print("Tare Storage Scan (\(String(format: "%.2f", report.scanDurationSeconds))s)")
        print("Disk: \(TareFormat.bytes(report.snapshot.usedBytes)) used / \(TareFormat.bytes(report.snapshot.availableBytes)) free of \(TareFormat.bytes(report.snapshot.totalBytes))")
        print("Reclaimable: \(TareFormat.bytes(report.totalReclaimableBytes))  (Safe: \(TareFormat.bytes(report.safeBytes)) · Review: \(TareFormat.bytes(report.reviewBytes)) · Protected: \(TareFormat.bytes(report.protectedBytes)))")
        print("")

        if items.isEmpty {
            print("Nothing significant found — your Mac is clean!")
            return
        }

        for item in items {
            let tag: String
            switch item.risk {
            case .safe: tag = "[SAFE]     "
            case .review: tag = "[REVIEW]   "
            case .protected: tag = "[PROTECTED]"
            }
            let size = TareFormat.bytes(item.sizeBytes).padding(toLength: 10, withPad: " ", startingAt: 0)
            let age = TareFormat.shortRelativeDate(item.lastModified)
            print("\(tag)  \(size)  \(item.title)  (\(item.category.shortTitle), \(age))")
            print("             \(item.subtitle)")
        }
    }

    private static func runOllamaAudit(args: [String]) {
        let audit = OllamaAuditor.audit()
        if args.contains("--json") {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            encoder.dateEncodingStrategy = .iso8601
            if let data = try? encoder.encode(audit) {
                print(String(decoding: data, as: UTF8.self))
            }
            return
        }

        print("Ollama Audit: \(audit.ollamaRoot)")
        print("Total blobs on disk: \(TareFormat.bytes(audit.totalDiskBytes))")
        print("Active models: \(TareFormat.bytes(audit.activeModelBytes)) | Hidden duplicates: \(TareFormat.bytes(audit.hiddenDuplicateBytes)) | Orphan blobs: \(TareFormat.bytes(audit.orphanBlobBytes))")
        print("")
        if audit.manifests.isEmpty && audit.orphanBlobs.isEmpty {
            print("No Ollama models found.")
            return
        }
        for m in audit.manifests {
            let kind = m.isHiddenInternal ? "[HIDDEN/DUP]" : "[ACTIVE]    "
            let size = TareFormat.bytes(m.totalBytes).padding(toLength: 10, withPad: " ", startingAt: 0)
            print("\(kind)  \(size)  \(m.displayName)  (\(m.uniqueBlobCount) unique / \(m.sharedBlobCount) shared blobs)")
        }
        if !audit.orphanBlobs.isEmpty {
            print("\nOrphan blobs (\(audit.orphanBlobs.count)): \(TareFormat.bytes(audit.orphanBlobBytes))")
            for b in audit.orphanBlobs.prefix(10) {
                print("  \(TareFormat.bytes(b.sizeBytes))  \(b.name)")
            }
        }
    }

    private static func runClean(args: [String], settings: TareSettings, store: TareStore) async {
        guard args.contains("--safe") else {
            fputs("Safety guard: pass --safe to clean Safe-tier items (add --dry-run to preview).\n", stderr)
            exit(1)
        }
        let dryRun = args.contains("--dry-run")
        let mode: DeletionMode = args.contains("--permanent") ? .permanent : .trash

        let scanner = ScannerEngine()
        let report = await scanner.runFullScan(config: ScannerConfiguration(settings: settings))
        let targets = report.items.filter { $0.risk == .safe && $0.isSelectable }

        if targets.isEmpty {
            print("No Safe-tier items to clean.")
            return
        }

        let safety = SafetyGuard(keepListPaths: settings.keepListPaths)
        let cleaner = CleanerEngine(safety: safety, store: store)
        let result = cleaner.clean(items: targets, mode: mode, dryRun: dryRun)

        let prefix = dryRun ? "[DRY RUN] Would free" : "Freed"
        print("\(prefix) \(TareFormat.bytes(result.freedBytes)) across \(result.cleanedItems.count) item(s) (\(mode.label)).")
        for item in result.cleanedItems {
            print("  • \(TareFormat.bytes(item.sizeBytes)) — \(item.title)")
        }
        if !result.failures.isEmpty {
            print("\nSkipped/Failed (\(result.failures.count)):")
            for f in result.failures {
                print("  ! \(f.title): \(f.reason)")
            }
        }
    }

    private static func runKeep(args: [String], settings: inout TareSettings, store: TareStore) {
        let sub = args.first ?? "list"
        switch sub {
        case "list":
            if settings.keepListPaths.isEmpty {
                print("Keep List is empty.")
            } else {
                print("Protected Keep List paths:")
                for p in settings.keepListPaths {
                    print("  • \(p)")
                }
            }
        case "add":
            guard args.count >= 2 else {
                fputs("Usage: tare keep add <path>\n", stderr)
                exit(1)
            }
            let normalized = SafetyGuard.normalize(args[1])
            if !settings.keepListPaths.contains(normalized) {
                settings.keepListPaths.append(normalized)
                settings.keepListPaths.sort()
                try? store.saveSettings(settings)
            }
            print("Pinned: \(normalized)")
        case "remove":
            guard args.count >= 2 else {
                fputs("Usage: tare keep remove <path>\n", stderr)
                exit(1)
            }
            let normalized = SafetyGuard.normalize(args[1])
            settings.keepListPaths.removeAll { $0 == normalized }
            try? store.saveSettings(settings)
            print("Unpinned: \(normalized)")
        default:
            fputs("Unknown keep subcommand: \(sub)\n", stderr)
            exit(1)
        }
    }
}
