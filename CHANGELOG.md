# Changelog

All notable changes to Tare are documented in this file.

## [1.0.0] — 2026-12-23

### Added
- **TareCore** (zero-dependency Swift library):
  - `SafetyGuard` with immutable system/user/secret blocklist, symlink-escape & traversal defense, Keep List parent protection, and running-process awareness.
  - `DirectorySizer` using real APFS allocated bytes (`totalFileAllocatedSizeKey`) without following symlinks, plus depth-limited `SpaceLensNode` builder.
  - `OllamaAuditor` diffing visible models against hidden internal runner manifests and unreferenced orphan blobs with disjoint-reference proof.
  - `ScannerEngine` running 7 concurrent scanners: System & App Caches, Developer Caches, Marker-Verified Project Artifacts, Local AI Bloat, Active vs Orphaned VMs & Emulators, Conservative App Leftovers, and Large Downloads.
  - `CleanerEngine` with Trash-first deletion, dry-run mode, TOCTOU re-validation, and persistent cleanup history.
- **TareApp** (native SwiftUI macOS app):
  - Obsidian dark-glass UI with Overview radial APFS gauge, Smart Clean grouped checklist + floating action bar, AI Auditor, interactive DaisyDisk-inspired `Canvas` Sunburst Space Lens + OmniDiskSweeper list, Keep List & History settings, and `MenuBarExtra` monitor.
- **tare** companion CLI (`scan`, `audit-ollama`, `clean --safe [--dry-run]`, `keep`).
- Packaging scripts (`generate-icon.swift`, `build-app.sh`, `build-dmg.sh`) and GitHub Actions CI + release workflows.
