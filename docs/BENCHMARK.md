# Benchmark & Ranked Teardown of macOS Storage Cleaners

Before writing a single line of Tare, we analyzed the top open-source and commercial macOS disk cleaners across six dimensions:

1. **Developer & AI Bloat Awareness** (Ollama, LM Studio, Rust `target/`, `.venv/`, `node_modules/`, Gradle, Colima, Android emulators)
2. **Safety & Reversibility** (Trash-first, blocklists, symlink guards, Keep List)
3. **UX & Visualization** (radial maps, clarity of safe vs review items, frictionless navigation)
4. **Footprint & Performance** (native speed, memory, no Electron tax)
5. **Privacy & Trust** (offline-only, no root daemon, auditable source)
6. **Licensing & Availability** (free/MIT vs subscription)

## Rankings

| Rank | App / Tool | Stack / License | What It Nails | Key Gaps Tare Solves | Score |
| ---: | --- | --- | --- | --- | ---: |
| **1** | **PureMac** | SwiftUI (MIT) | Developer-focused, Trash-first, zero telemetry | No Ollama hidden-runner manifest graph audit; no emulator active-vs-orphan split | 8.8 / 10 |
| **2** | **Mole (`mo`)** | Go + Shell (MIT) | Fast CLI sweeps, Homebrew native, interactive TUI | No native GUI or interactive radial Space Lens | 8.5 / 10 |
| **3** | **DaisyDisk** | Swift/AppKit (Paid) | Gold-standard radial sunburst visualization | Paid; blind to semantic dev/AI/VM junk | 8.3 / 10 |
| **4** | **OpenClean** | Native GUI (GPLv3) | Safe vs Review tiers, history log, Space Lens | Missing deep Ollama duplicate manifest proof & emulator app-presence detection | 8.0 / 10 |
| **5** | **CleanMyMac** | Native (Subscription) | Polished dashboard UX, guided Smart Scan | Yearly subscription, closed source, misses dev/AI/VM bloat | 7.4 / 10 |
| **6** | **OmniDiskSweeper** | Cocoa (Free) | Transparent descending byte-sorted list | No visualization or smart safety classification | 7.0 / 10 |
| **7** | **GrandPerspective** | Cocoa (GPL) | Lightweight treemap visualizer | Dated UX, manual discovery only | 6.8 / 10 |
| **8** | **Pearcleaner** | SwiftUI (Source-available) | Uninstalled app leftover matching | App-uninstaller scope only; development paused | 6.5 / 10 |
| **9** | **OnyX** | Cocoa (Free) | Deep macOS maintenance transparency | System utility, not a modern disk/AI/dev cleaner | 6.3 / 10 |

## Design Takeaways Synthesized Into Tare

- From **PureMac**: zero-telemetry native SwiftUI, Trash-first defaults, developer cache coverage.
- From **Mole**: a first-class companion CLI (`tare`) sharing the exact same core engine.
- From **DaisyDisk + OmniDiskSweeper**: an interactive native `Canvas` sunburst map paired side-by-side with a descending byte-sorted list using real APFS allocated bytes (`totalFileAllocatedSizeKey`).
- From **OpenClean + CleanMyMac**: crisp `Safe` / `Review` / `Protected` trust tiers, live reclaimable ring gauge, and cleanup history.
- **Original to Tare**:
  - **Ollama Manifest-Graph Auditor**: detects hidden internal runner copies (e.g., `llamacpp/<sha256>` GGUF duplicates of active MLX models) and proves zero blob overlap immediately before deletion.
  - **Emulator Active-vs-Orphan Split**: separates VM disks (`data.qcow2`, `userdata.img`) from disposable logs/caches, and checks whether the parent `.app` is still installed in `/Applications`.
  - **Marker-Verified Artifact Scanner**: requires `Cargo.toml` / `pyvenv.cfg` / `package.json` before flagging `target/`, `.venv/`, or `node_modules/`.
