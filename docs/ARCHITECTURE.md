# Tare Architecture

Tare splits cleanly into a **zero-dependency core library** shared by both the native **SwiftUI macOS app** and the **companion CLI**, ensuring identical safety guarantees across GUI and terminal workflows.

```mermaid
flowchart TD
    GUI["TareApp (SwiftUI + MenuBarExtra)"] --> Core["TareCore (Zero-Dependency Library)"]
    CLI["tare (Companion CLI)"] --> Core

    Core --> Scanner["ScannerEngine (Concurrent Actor)"]
    Core --> Ollama["OllamaAuditor (Manifest Graph)"]
    Core --> Sizer["DirectorySizer (APFS Allocated Bytes)"]
    Core --> Safety["SafetyGuard (Immutable Blocklist + Keep List)"]
    Core --> Cleaner["CleanerEngine (Trash-First + TOCTOU Guard)"]
    Core --> Store["TareStore (Settings & Cleanup History)"]

    Scanner --> Caches["System & App Caches"]
    Scanner --> DevCaches["Developer Caches"]
    Scanner --> Artifacts["Marker-Verified Project Artifacts"]
    Scanner --> AI["AI Models & Bloat"]
    Scanner --> VMs["Active vs Orphaned VMs & Emulators"]
    Scanner --> Leftovers["App Leftovers"]
    Scanner --> Downloads["Large Downloads (Unchecked)"]

    Cleaner --> Safety
    Cleaner --> Ollama
    Cleaner --> Store
```

## Key Modules

| Module | Responsibility |
| --- | --- |
| `Models.swift` | `Sendable` / `Codable` domain types (`RiskTier`, `ScanCategory`, `ScanItem`, `DiskSnapshot`, `OllamaAuditReport`, `SpaceLensNode`, `CleanupHistoryEntry`). |
| `SafetyGuard.swift` | Immutable system/user/secret blocklist, literal `..` rejection, symlink-escape detection, Keep List + parent-directory protection, running process check. |
| `DirectorySizer.swift` | Non-recursive iterative walker using `totalFileAllocatedSizeKey` (real APFS disk usage, immune to sparse-file inflation and symlink loops) + depth-limited `SpaceLensNode` builder. |
| `OllamaAuditor.swift` | Parses every manifest under `~/.ollama/models/manifests`, diffs visible models against hidden runner manifests, computes unique vs shared blobs, and identifies unreferenced orphan blobs. |
| `ScannerEngine.swift` | Swift `actor` running 7 concurrent scanners with cancellation support and conservative marker verification. |
| `CleanerEngine.swift` | Re-validates every item through `SafetyGuard` (and re-audits Ollama manifests for disjointness) immediately before deletion. Uses `FileManager.trashItem` by default. |
| `Persistence.swift` | Atomic JSON persistence for `settings.json` and `history.json` under `~/Library/Application Support/Tare/`. |

## Why Real APFS Allocated Size Matters

Android emulator disks (`userdata.img`, `data.qcow2`) are commonly sparse files whose apparent size (`ls -lh`) can be 28+ GB while occupying only ~7 GB of actual flash blocks. `DirectorySizer` uses `URLResourceKey.totalFileAllocatedSizeKey` so Tare reports true reclaimable disk space.
