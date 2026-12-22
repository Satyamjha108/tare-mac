# Security Policy

## Security Philosophy

A storage cleaner holds high blast-radius potential. **Tare** is engineered from the ground up with defense-in-depth, zero telemetry, and minimal privilege.

### Core Guarantees

1. **Zero Network Access & Zero Telemetry**
   - Tare makes **zero outbound network requests** (no `URLSession`, no analytics SDKs, no crash uploaders, no remote update pings).
   - 100% of scanning, auditing, and cleanup runs strictly offline on your Mac.
2. **Zero External Dependencies**
   - Built solely with Apple system frameworks (`Foundation`, `SwiftUI`, `AppKit`, `CoreGraphics`). No third-party packages = dramatically smaller supply-chain surface.
3. **No Root Daemon / No Privileged Helper**
   - Tare runs strictly as the logged-in user. It never installs launch daemons, kernel extensions, or setuid helpers.
4. **Immutable Path Blocklist (`SafetyGuard`)**
   - Hardcoded protection for `/`, `/System`, `/Library`, `/usr`, `/bin`, `/sbin`, `/private`, `/Applications`, `/opt`, `/var`, `/etc`, `/dev`, `/cores`, `/Volumes`, `/Users`.
   - Hardcoded protection for critical user roots (`~`, `~/Documents`, `~/Desktop`, `~/Pictures`, `~/Music`, `~/Movies`, `~/Library`, `~/Library/Keychains`, `~/Library/Mail`, `~/Library/Messages`, `~/Library/Photos`, `~/Library/Safari`, `~/Library/Calendars`, `~/Library/Contacts`, `~/Library/Preferences`).
   - Hardcoded protection for secret vaults (`~/.ssh`, `~/.gnupg`, `~/.aws`, `~/.kube`, `~/.netrc`, `~/.git-credentials`, `~/.config/gh`, `~/.config/gcloud`, `~/.docker/config.json`, `.env*`, SSH keys).
5. **Path Traversal & Symlink Escape Defense**
   - Rejects relative paths, null bytes, and literal `..` components.
   - Resolves symlink chains before enforcing home-directory boundary checks.
   - Iterative directory sizing skips symlinks to prevent symlink loops and sparse/escape distortion.
6. **Keep List & Parent-Directory Protection**
   - If `~/A/B` is pinned in your Keep List, Tare blocks deleting `~/A/B`, anything inside `~/A/B`, **and** its parent `~/A`.
7. **Ollama Zero-Overlap Blob Proof**
   - Before removing any hidden/internal Ollama manifest, `CleanerEngine` re-parses every manifest on disk immediately before deletion and removes **only** blobs strictly unreferenced by every remaining manifest.
8. **Trash-First & TOCTOU Re-validation**
   - Every deletion uses `FileManager.trashItem` (reversible via macOS Trash) by default.
   - Permanent deletion (`FileManager.removeItem`) is **disabled by default** in Settings and requires explicit user opt-in plus confirmation.
   - CLI `tare clean` requires `--safe` and supports `--dry-run`.
9. **Marker-Verified Project Artifact Detection**
   - `target/` is flagged only alongside `Cargo.toml` or `pom.xml`.
   - `.venv/` / `venv/` / `.venv_test/` are flagged only when `pyvenv.cfg` exists.
   - `node_modules/` / `.next/` / `.turbo/` are flagged only alongside `package.json`.

## Reporting a Vulnerability

If you discover a safety bypass, symlink escape, false-positive deletion rule, or security issue in Tare:

- **Do not open a public issue with exploit details.**
- Report privately via GitHub Security Advisories (`Security` → `Report a vulnerability` on this repository).
- Please include:
  - macOS version & Tare version/commit SHA
  - Exact reproduction steps using a harmless temporary directory
  - Expected vs. actual behavior

Valid reports are acknowledged promptly and patched with regression tests in `TareCoreTests`.
