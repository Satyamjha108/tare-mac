# AGENTS.md — Tare Suite (`Satyamjha108/tare-mac`)

Workspace rules and verified build commands for the **Tare Suite** (`Tare` macOS app + `tare` CLI + `Tare Pocket` iOS + `Tare Droid` Android).

## Core Identifiers & Structure
- **macOS (`/`):** `Tare` (`com.satyamjha.tare`), zero external deps, macOS 14+, Swift 5.9+/6 (`Package.swift`).
  - `Sources/TareCore/` — `Models`, `Formatting`, `SafetyGuard`, `Persistence`, `DirectorySizer`, `OllamaAuditor`, `ScannerEngine`, `CleanerEngine`
  - `Sources/TareApp/` — SwiftUI obsidian dark-glass dashboard + `MenuBarExtra`
  - `Sources/TareCLI/` — `tare` CLI (`scan`, `audit-ollama`, `clean`, `keep`)
  - `Tests/TareCoreTests/` — **Swift Testing** (`import Testing`), NOT `XCTest`
- **iOS (`ios-app/`):** `Tare Pocket` (`com.satyamjha.tare.pocket`), XcodeGen `project.yml`, PhotoKit scanner + Recently Deleted cleanup
- **Android (`android-app/`):** `Tare Droid` (`com.satyamjha.taredroid`), Kotlin / Material 3, SDK 34, zero `INTERNET` permission, MediaStore + `createTrashRequest`
- **Current GitHub release:** `v1.1.0` (`Tare-1.1.0.dmg`, `tare-cli-1.1.0-macos.tar.gz`, `TarePocket-1.1.0-ios-unsigned.ipa`, `TareDroid-1.1.0.apk`, `SHA256SUMS.txt`).
- **Website:** `site/` → deployed via `.github/workflows/pages.yml` (`actions/upload-pages-artifact@v4`) to `https://satyamkumar.me/tare-mac/`.
- **Master Plan & Benchmarks:** `docs/BENCHMARK.md`, `docs/ARCHITECTURE.md`, `docs/SITE_BENCHMARK.md`.

## Build & Verification Commands
```bash
# Build & test macOS app + CLI (CLT compatible)
swift build
swift test

# Read-only smoke tests on local Mac
./.build/debug/tare scan
./.build/debug/tare audit-ollama

# Package app bundle & DMG (non-interactive)
bash scripts/build-app.sh
bash scripts/build-dmg.sh
codesign --verify --deep --strict dist/Tare.app
```

## Repo Conventions & Safety (Do Not Break)
- **CLT compatibility:** Do NOT switch tests to `XCTest` (missing in Command Line Tools) or introduce `@State` macros where `SwiftUIMacros` fails — keep `@StateObject`/`ObservableObject`/`@Published`.
- **Zero external dependencies & zero telemetry** in `TareCore`/`TareApp`/`TareCLI`.
- **Security invariants in `SafetyGuard`:** preserve the immutable blocklist, symlink-resolution/traversal checks, Keep-List parent protection, disjoint Ollama blob reference proof, Trash-first default, and TOCTOU re-validation.
- **Platform honesty:** never claim iOS/Android apps wipe other apps' private caches.
- **Branch protection on `main`:** requires all three CI checks (`Tare (macOS) Build, Test & Security Audit`, `Tare Pocket (iOS) Simulator Build`, `Tare Droid (Android) APK Build`).
- **Homebrew tap:** sync `Satyamjha108/homebrew-tap` (`Casks/tare.rb` and `Formula/tare-cli.rb`) with new release SHA-256 digests and validate with `ruby -c`.
- **SEO & Pages:** keep canonical, OG, Twitter, JSON-LD, `robots.txt`, and `sitemap.xml` pointing to `https://satyamkumar.me/tare-mac/`.
