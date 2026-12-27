# Production Readiness Checklist

Status for **Tare Suite** (`tare-mac`: macOS SwiftUI + CLI + iOS + Android + GitHub Pages site):

- **FAST**
  - Zero external dependencies (pure Apple system frameworks), fast native APFS scanning.
  - Static project site served via GitHub Pages CDN with compressed delivery.
- **SECURE**
  - Comprehensive `SECURITY.md`: zero network access, zero telemetry, immutable `SafetyGuard` path blocklist, symlink-escape defense, Trash-first reversible deletion, Keep List parent protection, Ollama zero-overlap blob proof.
  - CI-enforced release `SHA256SUMS.txt` and Homebrew tap SHA256 pinning.
  - Added `site/privacy.html` and `site/terms.html` linked in site footer.
- **RELIABLE**
  - Unit tests in `TareCoreTests` and automated GitHub Actions CI (`ci.yml`, `pages.yml`, `release.yml`).
  - Reproducible release workflows with versioned DMG/IPA/APK tags for rollback.
- **PRETTY (Anti-Pattern Audit)**
  - Real product screenshots and interactive Space Lens showcase.
  - Replaced `Inter` webfont in `site/index.html` with `IBM Plex Sans` + SF Pro system stack.
  - Removed em dash from site `<title>`.
  - Added Privacy Policy and Terms of Service pages.
- **SCALABLE**
  - Local-first desktop/mobile utility; CDN handles documentation site traffic effortlessly.

*Not applicable to an offline native utility:* Redis, DB read replicas, Argon2id, RBAC, job queues, OpenTelemetry backend tracing, payment idempotency keys.
