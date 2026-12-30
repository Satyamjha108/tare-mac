<div align="center">

<img src="./assets/hero-tare-suite.jpg" alt="Tare Suite, macOS, iPhone, and Android offline storage cleaner" width="100%" />

<br />

<img src="./assets/icon-tare-mac.png" width="54" alt="Tare macOS" />&nbsp;&nbsp;&nbsp;&nbsp;<img src="./assets/icon-tare-pocket.png" width="54" alt="Tare Pocket iOS" />&nbsp;&nbsp;&nbsp;&nbsp;<img src="./assets/icon-tare-droid.png" width="54" alt="Tare Droid Android" />

# Tare Suite

**Subtract the dead weight from your Mac, iPhone, and Android.**

Zero-dependency · 100% offline · Trash-first storage cleaner suite engineered for developers and local-AI users.

<p>
  <a href="https://github.com/Satyamjha108/tare-mac/releases/latest"><img src="https://img.shields.io/badge/v1.1.0-D4962A?style=flat-square&label=release&labelColor=11110E" alt="Latest Release v1.1.0" /></a>
  <a href="./LICENSE"><img src="https://img.shields.io/badge/MIT-5F8F6D?style=flat-square&label=license&labelColor=11110E" alt="MIT License" /></a>
  <a href="https://github.com/Satyamjha108/tare-mac/actions/workflows/ci.yml"><img src="https://img.shields.io/github/actions/workflow/status/Satyamjha108/tare-mac/ci.yml?style=flat-square&label=ci&color=5F8F6D&labelColor=11110E" alt="CI Status" /></a>
  <a href="https://satyamkumar.me/"><img src="https://img.shields.io/badge/satyamkumar.me-11110E?style=flat-square&label=studio&labelColor=201F1A" alt="Studio" /></a>
</p>

<p>
  <img src="https://img.shields.io/badge/macOS-14%2B%20SwiftUI%20%2B%20CLI-181713?style=flat-square&logo=apple&logoColor=D4962A" alt="macOS 14+" />
  <img src="https://img.shields.io/badge/iOS-17%2B%20PhotoKit-181713?style=flat-square&logo=apple&logoColor=EAE6DC" alt="iOS 17+" />
  <img src="https://img.shields.io/badge/Android-8%2B%20Kotlin%20M3-181713?style=flat-square&logo=android&logoColor=5F8F6D" alt="Android 8+" />
  <img src="https://img.shields.io/badge/telemetry-0%20bytes-181713?style=flat-square&logo=shield&logoColor=5F8F6D" alt="Zero Telemetry" />
  <img src="https://img.shields.io/badge/external%20deps-0-181713?style=flat-square" alt="Zero Dependencies" />
</p>

**[Live Website](https://satyamkumar.me/tare-mac/)** · **[Download v1.1.0](https://github.com/Satyamjha108/tare-mac/releases/latest)** · **[Homebrew Tap](https://github.com/Satyamjha108/homebrew-tap)** · **[Security Policy](./SECURITY.md)** · **[Benchmarks](./docs/BENCHMARK.md)**

</div>

---

## One Philosophy. Three Native Apps.

Most storage cleaners charge **\$40+/yr** and stop at browser caches. **Tare** catches the real modern bloat, hidden Ollama duplicate GGUF manifests, LM Studio runtime bloat, orphaned Android emulators, stopped Colima/Docker disks, and marker-verified `target/` / `.venv/` / `node_modules/` artifacts, with **Trash-first safety** and **zero outbound network access**.

<table>
  <tr>
    <td width="33.3%" align="center" valign="top">
      <img src="./assets/icon-tare-mac.png" width="64" alt="Tare for macOS" /><br />
      <strong>Tare</strong><br />
      <sub>macOS 14+ · SwiftUI + CLI</sub>
      <p align="left">
        <sub>
          • Ollama manifest-graph duplicate auditor<br />
          • LM Studio <code>.internal</code> / <code>extensions</code> split<br />
          • Orphaned vs active VM/emulator detection<br />
          • Interactive radial <strong>Space Lens</strong> sunburst<br />
          • Linked <code>tare</code> CLI + Menu Bar monitor
        </sub>
      </p>
      <a href="https://github.com/Satyamjha108/tare-mac/releases/latest"><strong>Get DMG ↗</strong></a>
    </td>
    <td width="33.3%" align="center" valign="top">
      <img src="./assets/icon-tare-pocket.png" width="64" alt="Tare Pocket for iPhone" /><br />
      <strong>Tare Pocket</strong><br />
      <sub>iPhone · iOS 17+ · SwiftUI</sub>
      <p align="left">
        <sub>
          • Real APFS free vs used radial ring<br />
          • Large videos &amp; screen recordings<br />
          • Screenshots &amp; burst captures<br />
          • Exact size+dimension duplicate candidates<br />
          • Moves to <strong>Recently Deleted</strong> (30-day undo)
        </sub>
      </p>
      <a href="https://github.com/Satyamjha108/tare-mac/releases/latest"><strong>Get iOS .ipa ↗</strong></a>
    </td>
    <td width="33.3%" align="center" valign="top">
      <img src="./assets/icon-tare-droid.png" width="64" alt="Tare Droid for Android" /><br />
      <strong>Tare Droid</strong><br />
      <sub>Android 8+ · Kotlin + Material 3</sub>
      <p align="left">
        <sub>
          • Real <code>StatFs</code> gauge + filter chips<br />
          • Leftover <code>.apk</code> installers &amp; downloads<br />
          • Exact <strong>SHA-256 duplicate</strong> photo check<br />
          • Android 11+ reversible Trash request<br />
          • <strong>Zero <code>INTERNET</code> permission</strong>
        </sub>
      </p>
      <a href="https://github.com/Satyamjha108/tare-mac/releases/latest"><strong>Get APK ↗</strong></a>
    </td>
  </tr>
</table>

---

## Visual Preview

<p align="center">
  <img src="./assets/mockup-macos-dashboard.jpg" alt="Tare macOS plate-style review dashboard and radial sunburst Space Lens" width="100%" />
</p>

<p align="center">
  <img src="./assets/mockup-mobile-duo.jpg" alt="Tare Pocket (iPhone) and Tare Droid (Android) side-by-side" width="100%" />
</p>

> **Mobile Sandbox Transparency:** iOS and Android strictly forbid third-party apps from wiping other apps' private caches or OS files. **Tare Pocket** and **Tare Droid** never use fake "RAM booster" tricks or creepy Accessibility permissions, they stick to official OS APIs (`PhotoKit`, `MediaStore`, `StatFs`, `createTrashRequest`).

---

## Scan Ledger (Fresh Read-Only Run)

```text
$ tare scan
Tare Storage Scan (0.91s)
Disk: 132.75 GB used / 327.63 GB free of 460.38 GB
Reclaimable: 12.69 GB  (Safe: 1.77 GB · Review: 10.92 GB · Protected: 9.47 GB)

[PROTECTED]  8.29 GB     Ollama Model: qwen3.5:9b-mlx (770 blobs, untouched)
[REVIEW]     8.15 GB     MuMu Player VM Data (active app preserved)
[SAFE]       1.74 GB     Gradle Build Cache (2h ago)
[REVIEW]     345.3 MB    General CLI Cache (~/.cache)
[REVIEW]     284.7 MB    LM Studio Extensions
```

<sub>Source: <code>tare scan</code>, run 2026-12-30 on an Apple Silicon Mac (460.38 GB APFS volume). Nothing leaves the Trash without your click.</sub>

---

## Real-World Validation: ~70 GiB Reclaimed on Our Oldest Test Mac

> About 70 GiB reclaimed on our oldest test Mac. Typical result on developer machines: 10 to 40 GiB. Your number depends entirely on what you have cached.

| Culprit Found on Apple Silicon Mac | Reclaimed | Why Generic Cleaners Miss It |
| --- | ---: | --- |
| LM Studio `.internal` + `extensions` bloat | **~23 GiB** | Hidden inside dot-dirs next to a 5.6 GiB model |
| Dev & app caches (Homebrew, JetBrains, Chrome, npm, Gradle, Cargo, pip) | **~15.2 GiB** | Scattered across `~/Library/Caches` & dotfiles |
| Orphaned Avo Android emulator VM (app removed) | **9.5 GiB** | Sparse `28G` image using `7.7G` allocated APFS bytes |
| Project artifacts (`target/`, `.venv/`, `node_modules/`, `build/`) | **7.5 GiB** | Deep inside repo trees |
| Hidden Ollama `llamacpp` GGUF copy duplicating `qwen3.5:9b-mlx` | **6.15 GiB** | Invisible to `ollama list`! |
| Stopped Colima Docker VM disk | **5.3 GiB** | Never shrinks automatically |
| Leftover MuMu Global data (active 8.2 GiB VM **untouched**!) | **1.8 GiB** | Must distinguish removed vs active emulator app |

---

## Install

### Homebrew (macOS, Recommended)

```bash
# GUI App + automatically linked `tare` CLI
brew install --cask satyamjha108/tap/tare

# Standalone CLI only
brew install satyamjha108/tap/tare-cli
```

> If Homebrew prompts to trust the third-party tap first, run `brew trust satyamjha108/tap`.  
> Ad-hoc signed: Developer ID notarization is an external dependency ($99/yr Apple Developer Program), tracked for future signed builds. On first launch, run `xattr -cr "/Applications/Tare.app"`.

### Direct Downloads (`v1.1.0`)

Every release ships with verified `SHA256SUMS.txt` on the **[Releases Page](https://github.com/Satyamjha108/tare-mac/releases/latest)**:

- **macOS:** `Tare-1.1.0.dmg` (Apple Silicon, macOS 14+) + `tare-cli-1.1.0-macos.tar.gz`
- **iPhone:** `TarePocket-1.1.0-ios-unsigned.ipa` (sideload via AltStore, Sideloadly, or TrollStore)
- **Android:** `TareDroid-1.1.0.apk` (Android 8+, sideload directly)

### Build from Source (Zero Xcode Required on macOS!)

```bash
git clone https://github.com/Satyamjha108/tare-mac.git
cd tare-mac

swift test                  # 10/10 Swift Testing checks (~0.01s)
./scripts/build-app.sh      # Builds dist/Tare.app (4.2 MB) + dist/tare
./scripts/build-dmg.sh      # Packages dist/Tare-1.1.0.dmg + SHA256SUMS.txt
open dist/Tare.app
```

---

## CLI Power Usage

```bash
tare scan                       # Enumerate a typical home folder (0.35s warm cache on our test Mac; external volumes scan slower)
tare scan --json                # Machine-readable JSON output
tare scan --category aiModels   # Filter by category
tare audit-ollama               # Diff visible models vs hidden runner duplicates
tare clean --safe --dry-run     # Preview Safe-tier cleanup
tare clean --safe               # Move Safe-tier items to Trash (reversible)
tare keep add ~/Downloads       # Pin folder & block parent deletions
```

---

## Security & Privacy Guarantees

- **Zero network access & zero telemetry**, CI greps every source file on every push for `URLSession`, telemetry SDKs, `sudo`, and Android `INTERNET` permission.
- **Zero external dependencies**, pure Apple SDK & minimal AndroidX Material 3.
- **No root daemon**, runs strictly as the logged-in user.
- **Immutable `SafetyGuard` blocklist**, protects system roots, `~/Documents`, `Keychains`, `.ssh`, `.gnupg`, `.aws`, `.kube`, `.env*`, traversal (`..`), and symlink escapes.
- **Ollama zero-overlap blob proof**, re-parses every manifest immediately before removal so active models can never lose a shared weight layer.
- **Keep List parent protection**, pinning `~/A/B` blocks deleting `~/A/B`, its contents, and `~/A`.
- **Trash-first everywhere**, macOS `FileManager.trashItem`, iOS `Recently Deleted`, Android 11+ `createTrashRequest`.

Read [SECURITY.md](./SECURITY.md) for the full threat model and vulnerability reporting process.

---

## Benchmark Summary (Top 9 Mac Cleaners Evaluated)

Full teardown in [docs/BENCHMARK.md](./docs/BENCHMARK.md) · Landing-page teardown in [docs/SITE_BENCHMARK.md](./docs/SITE_BENCHMARK.md) · Architecture in [docs/ARCHITECTURE.md](./docs/ARCHITECTURE.md).

| Capability | **Tare Suite** | PureMac | Mole | DaisyDisk | CleanMyMac |
| --- | :---: | :---: | :---: | :---: | :---: |
| Price / License | **Free · MIT** | Free · MIT | Free · MIT | Paid | \$40+/yr |
| Ollama duplicate GGUF proof | **✓** | - |, | - |, |
| Active vs. orphaned emulator split | **✓** | - |, | - |, |
| Native GUI + companion CLI | **✓ Both** | GUI | CLI | GUI | GUI |
| Radial sunburst Space Lens | **✓** | - | TUI | ✓ | Paid |
| iOS & Android sibling apps | **✓ Pocket + Droid** | - |, | - | Separate |
| CI-enforced zero telemetry | **✓** | ✓ | ✓ | Local | Closed |

---

<div align="center">
  <sub>MIT © 2026 <a href="https://satyamkumar.me">Satyam Kumar</a> · Built with SwiftUI, Kotlin, and zero bloat.</sub>
</div>

---

More from the studio · [Mac Digital Wellbeing](https://github.com/Satyamjha108/mac-digital-wellbeing) · [Tare Suite](https://github.com/Satyamjha108/tare-mac) · [Phone Link for Mac](https://github.com/Satyamjha108/phone-link-mac) · [MacLink Hotspot](https://github.com/Satyamjha108/maclink-hotspot) · [satyamkumar.me](https://satyamkumar.me/)
