# Tare

**Subtract the dead weight from your Mac.**

A fast, zero-dependency, 100% offline **native SwiftUI macOS storage cleaner + companion CLI** engineered for developers and local-AI users.

Most Mac cleaners charge a subscription and stop at browser caches. **Tare** catches the real modern bloat — hidden Ollama duplicate GGUF manifests, LM Studio runtime bloat, orphaned Android emulator VMs, stopped Colima/Docker disks, marker-verified `target/` / `.venv/` / `node_modules/` artifacts, and developer package caches — with **Trash-first safety** and **zero telemetry**.

---

## The Tare Suite (macOS · iPhone · Android)

Each platform has its **own sibling name, custom icon, accent palette, and honest OS-native capabilities** — zero telemetry, zero ads, zero network access across all three.

| Platform | App Name | Folder | Icon Palette | What It Cleans |
| --- | --- | --- | --- | --- |
| **macOS** | **Tare** | `/` | Obsidian · Emerald → Cyan | Dev caches, Ollama duplicate/orphan blobs, LM Studio bloat, orphaned VMs/emulators, marker-verified project artifacts, Space Lens sunburst, `tare` CLI |
| **iPhone (iOS)** | **Tare Pocket** | `ios-app/` | Obsidian · Sky Cyan → Indigo | PhotoKit scanner: large videos, screenshots, bursts, screen recordings & duplicate candidates → **Recently Deleted** (30-day undo) |
| **Android** | **Tare Droid** | `android-app/` | Obsidian · Lime → Emerald-Teal | `StatFs` gauge, large videos, screenshots, downloads, leftover `.apk` installers & **exact SHA-256 duplicate photos**, Android 11+ reversible Trash, one-tap System App Storage settings |

> **Note on mobile sandboxes:** iOS and Android forbid third-party apps from wiping other apps' private caches or OS files. Tare Pocket and Tare Droid use only official, least-privilege APIs (`PhotoKit`, `MediaStore`, `StatFs`, `createTrashRequest`) with **zero `INTERNET` permission** on Android.

---

## Why Tare Exists (Real-World Validation)

Built directly from a real macOS storage teardown that reclaimed **~70 GiB** on an Apple Silicon Mac (reducing files from **1.6M → 788k**):

- **~23 GiB** LM Studio `.internal` + `extensions` runtime bloat
- **6.15 GiB** hidden Ollama `llamacpp` GGUF copy duplicating an active `qwen3.5:9b-mlx` model
- **9.5 GiB** orphaned Android emulator VM (parent app removed)
- **5.3 GiB** stopped Colima VM disk
- **1.8 GiB** leftover MuMu Player Global data (without touching the active 8.2 GiB MuMu VM!)
- **7.5 GiB** regenerable project artifacts (`target/`, `.venv/`, `node_modules/`, Android `build/`)
- **~15 GiB** developer & app caches (Homebrew, JetBrains, Chrome, npm, Gradle, Cargo, pip)

---

## Features

- **Overview & Radial APFS Gauge** — Live `/System/Volumes/Data` capacity ring, reclaimable overlay arc, category breakdown, and all-time freed metric.
- **Smart Clean** — 7 concurrent scanners grouped with `SAFE` / `REVIEW` / `PROTECTED` badges, orphan & app-removed detection, live search, Reveal in Finder, one-click Pin to Keep List, Dry Run preview, and floating action bar.
- **AI Auditor** *(signature feature)* — Parses `~/.ollama/models/manifests` and builds a full blob reference graph to separate active models from hidden internal runner duplicates and unreferenced orphan blobs. Also breaks down LM Studio (`extensions`, `.internal`, `models`) and Hugging Face caches.
- **Space Lens** — Interactive native SwiftUI `Canvas` sunburst radial map (DaisyDisk-style) paired side-by-side with a descending byte-sorted list (OmniDiskSweeper-style) using **real APFS allocated bytes**.
- **Active vs. Orphaned VM Detection** — Separates disposable emulator logs/caches from VM disks (`data.qcow2`, `userdata.img`) and checks whether the parent `.app` is still installed in `/Applications`.
- **Keep List & History** — Pin folders/VMs (e.g., `~/Downloads` or active MuMu VM data) so neither the item nor its parent directory can ever be deleted. Logs every cleanup run locally.
- **Menu Bar Extra** — Quick glance at free space, reclaimable total, and one-click scan.
- **Companion CLI (`tare`)** — Shares the exact same `TareCore` engine for terminal & automation workflows.

---

## Security & Privacy Guarantees

- **Zero network access & zero telemetry** — strictly offline.
- **Zero external dependencies** — pure Apple SDK (`Foundation`, `SwiftUI`, `AppKit`, `CoreGraphics`).
- **No root daemon** — runs solely as the current user.
- **Immutable blocklist (`SafetyGuard`)** — protects system roots, user critical folders, `.ssh`, `.gnupg`, `.aws`, `.kube`, `.env*`, Keychains, Mail, Messages, and Safari data.
- **Symlink escape & `..` traversal guards** + **Keep List parent protection**.
- **Trash-first by default** — permanent deletion is opt-in only.
- **Marker-verified artifact scanning** — `target/` requires `Cargo.toml`/`pom.xml`, `.venv/` requires `pyvenv.cfg`, `node_modules/` requires `package.json`.

See [SECURITY.md](SECURITY.md) for the full threat model and vulnerability reporting instructions.

---

## Benchmark Summary

Tare synthesizes the strongest ideas from the top 9 macOS cleaners we evaluated — see the full ranked teardown in [docs/BENCHMARK.md](docs/BENCHMARK.md) and system diagram in [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md).

| Tool | Best Idea Adopted into Tare |
| --- | --- |
| **PureMac** | Native zero-telemetry SwiftUI + Trash-first developer focus |
| **Mole** | Companion CLI (`tare`) alongside the GUI |
| **DaisyDisk** | Interactive radial sunburst Space Lens |
| **OmniDiskSweeper** | Real APFS allocated byte list, sorted descending |
| **OpenClean / CleanMyMac** | Clear `Safe` / `Review` / `Protected` tiers + cleanup history |

---

## Install

### Homebrew (Recommended)

Install the native SwiftUI app (also links the `tare` CLI automatically):

```bash
brew install --cask satyamjha108/tap/tare
```

Or install the standalone CLI only:

```bash
brew install satyamjha108/tap/tare-cli
```

> **Note:** Tare is ad-hoc signed. If macOS Gatekeeper blocks the first launch, run:
> ```bash
> xattr -cr "/Applications/Tare.app"
> ```

### Build from Source

Requires **macOS 14+** and **Swift 5.9+** (Xcode or Command Line Tools — full Xcode is **not** required!).

```bash
git clone https://github.com/Satyamjha108/tare-mac.git
cd tare-mac

# Run tests
swift test

# Build Tare.app & tare CLI into dist/
./scripts/build-app.sh

# Launch the GUI app
open dist/Tare.app

# Or build a DMG + SHA256SUMS.txt
./scripts/build-dmg.sh
```

## CLI Usage

```bash
tare scan                       # Full read-only scan
tare scan --json                # Machine-readable JSON output
tare scan --category aiModels   # Filter by category
tare audit-ollama               # Inspect Ollama manifest/blob graph
tare clean --safe --dry-run     # Preview Safe-tier cleanup
tare clean --safe               # Move Safe-tier items to Trash
tare keep add ~/Downloads       # Pin path to Keep List
tare keep list                  # View pinned paths
```

---

## License

MIT © 2026 [Satyam Kumar](https://github.com/Satyamjha108)
