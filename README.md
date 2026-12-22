<div align="center">

<img src="./assets/hero-tare-suite.jpg" alt="Tare Suite — macOS, iPhone, and Android offline storage cleaner" width="100%" />

<br />

<img src="./assets/icon-tare-mac.png" width="54" alt="Tare macOS" />&nbsp;&nbsp;&nbsp;&nbsp;<img src="./assets/icon-tare-pocket.png" width="54" alt="Tare Pocket iOS" />&nbsp;&nbsp;&nbsp;&nbsp;<img src="./assets/icon-tare-droid.png" width="54" alt="Tare Droid Android" />

# Tare Suite

**Subtract the dead weight from your Mac, iPhone, and Android.**

Zero-dependency · 100% offline · Trash-first storage cleaner suite engineered for developers and local-AI users.

<p>
  <a href="https://satyamkumar.me/tare-mac/"><img src="https://img.shields.io/badge/Website-satyamkumar.me%2Ftare--mac-26d99e?style=for-the-badge&logo=safari&logoColor=white" alt="Website" /></a>
  <a href="https://github.com/Satyamjha108/tare-mac/releases/latest"><img src="https://img.shields.io/github/v/release/Satyamjha108/tare-mac?style=for-the-badge&color=38bdf8&label=Release" alt="Latest Release" /></a>
  <a href="https://github.com/Satyamjha108/tare-mac/actions/workflows/ci.yml"><img src="https://img.shields.io/github/actions/workflow/status/Satyamjha108/tare-mac/ci.yml?style=for-the-badge&label=CI%20(3%20Platforms)" alt="CI Status" /></a>
  <a href="./LICENSE"><img src="https://img.shields.io/badge/License-MIT-7363fc?style=for-the-badge" alt="MIT License" /></a>
</p>

<p>
  <img src="https://img.shields.io/badge/macOS-14%2B%20SwiftUI%20%2B%20CLI-0f172a?style=flat-square&logo=apple&logoColor=26d99e" alt="macOS 14+" />
  <img src="https://img.shields.io/badge/iOS-17%2B%20PhotoKit-0f172a?style=flat-square&logo=apple&logoColor=38c2fc" alt="iOS 17+" />
  <img src="https://img.shields.io/badge/Android-8%2B%20Kotlin%20M3-0f172a?style=flat-square&logo=android&logoColor=84f26b" alt="Android 8+" />
  <img src="https://img.shields.io/badge/Telemetry-0%20Bytes-0f172a?style=flat-square&logo=shield&logoColor=26d99e" alt="Zero Telemetry" />
  <img src="https://img.shields.io/badge/External%20Deps-0-0f172a?style=flat-square" alt="Zero Dependencies" />
</p>

**[Live Website](https://satyamkumar.me/tare-mac/)** · **[Download v1.1.0](https://github.com/Satyamjha108/tare-mac/releases/latest)** · **[Homebrew Tap](https://github.com/Satyamjha108/homebrew-tap)** · **[Security Policy](./SECURITY.md)** · **[Benchmarks](./docs/BENCHMARK.md)**

</div>

---

## One Philosophy. Three Native Apps.

Most storage cleaners charge **\$40+/yr** and stop at browser caches. **Tare** catches the real modern bloat — hidden Ollama duplicate GGUF manifests, LM Studio runtime bloat, orphaned Android emulators, stopped Colima/Docker disks, and marker-verified `target/` / `.venv/` / `node_modules/` artifacts — with **Trash-first safety** and **zero outbound network access**.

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
  <img src="./assets/mockup-macos-dashboard.jpg" alt="Tare macOS Liquid Glass dashboard and DaisyDisk-style sunburst Space Lens" width="100%" />
</p>

<p align="center">
  <img src="./assets/mockup-mobile-duo.jpg" alt="Tare Pocket (iPhone) and Tare Droid (Android) side-by-side" width="100%" />
</p>

> **Mobile Sandbox Transparency:** iOS and Android strictly forbid third-party apps from wiping other apps' private caches or OS files. **Tare Pocket** and **Tare Droid** never use fake "RAM booster" tricks or creepy Accessibility permissions — they stick to official OS APIs (`PhotoKit`, `MediaStore`, `StatFs`, `createTrashRequest`).

---

## Real-World Validation: ~70 GiB Reclaimed in One Teardown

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

### Homebrew (macOS — Recommended)

```bash
# GUI App + automatically linked `tare` CLI
brew install --cask satyamjha108/tap/tare

# Standalone CLI only
brew install satyamjha108/tap/tare-cli
```

> If Homebrew prompts to trust the third-party tap first, run `brew trust satyamjha108/tap`.  
> If Gatekeeper flags the ad-hoc signature on first launch, run `xattr -cr "/Applications/Tare.app"`.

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
./scripts/build-dmg.sh      # Packages dist/Tare-1.0.0.dmg + SHA256SUMS.txt
open dist/Tare.app
```

---

## CLI Power Usage

```bash
tare scan                       # Full read-only scan (0.35s)
tare scan --json                # Machine-readable JSON output
tare scan --category aiModels   # Filter by category
tare audit-ollama               # Diff visible models vs hidden runner duplicates
tare clean --safe --dry-run     # Preview Safe-tier cleanup
tare clean --safe               # Move Safe-tier items to Trash (reversible)
tare keep add ~/Downloads       # Pin folder & block parent deletions
```

---

## Security & Privacy Guarantees

- **Zero network access & zero telemetry** — CI greps every source file on every push for `URLSession`, telemetry SDKs, `sudo`, and Android `INTERNET` permission.
- **Zero external dependencies** — pure Apple SDK & minimal AndroidX Material 3.
- **No root daemon** — runs strictly as the logged-in user.
- **Immutable `SafetyGuard` blocklist** — protects system roots, `~/Documents`, `Keychains`, `.ssh`, `.gnupg`, `.aws`, `.kube`, `.env*`, traversal (`..`), and symlink escapes.
- **Ollama zero-overlap blob proof** — re-parses every manifest immediately before removal so active models can never lose a shared weight layer.
- **Keep List parent protection** — pinning `~/A/B` blocks deleting `~/A/B`, its contents, and `~/A`.
- **Trash-first everywhere** — macOS `FileManager.trashItem`, iOS `Recently Deleted`, Android 11+ `createTrashRequest`.

Read [SECURITY.md](./SECURITY.md) for the full threat model and vulnerability reporting process.

---

## Benchmark Summary (Top 9 Mac Cleaners Evaluated)

Full teardown in [docs/BENCHMARK.md](./docs/BENCHMARK.md) · Landing-page teardown in [docs/SITE_BENCHMARK.md](./docs/SITE_BENCHMARK.md) · Architecture in [docs/ARCHITECTURE.md](./docs/ARCHITECTURE.md).

| Capability | **Tare Suite** | PureMac | Mole | DaisyDisk | CleanMyMac |
| --- | :---: | :---: | :---: | :---: | :---: |
| Price / License | **Free · MIT** | Free · MIT | Free · MIT | Paid | \$40+/yr |
| Ollama duplicate GGUF proof | **✓** | — | — | — | — |
| Active vs. orphaned emulator split | **✓** | — | — | — | — |
| Native GUI + companion CLI | **✓ Both** | GUI | CLI | GUI | GUI |
| Radial sunburst Space Lens | **✓** | — | TUI | ✓ | Paid |
| iOS & Android sibling apps | **✓ Pocket + Droid** | — | — | — | Separate |
| CI-enforced zero telemetry | **✓** | ✓ | ✓ | Local | Closed |

---

<div align="center">
  <sub>MIT © 2026 <a href="https://satyamkumar.me">Satyam Kumar</a> · Built with SwiftUI, Kotlin, and zero bloat.</sub>
</div>
