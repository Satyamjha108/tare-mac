# Tare Suite — SEO & Launch Kit

Ready-to-paste launch assets modeled on the playbook that ranked `phone-link-mac` **#1 on Google**.

## 1. Google Search Console Checklist (2 Minutes)

1. Open <https://search.google.com/search-console>
2. **Add Property**:
   - If you already verified the **`satyamkumar.me`** domain property, you're already verified — skip straight to step 3!
   - Otherwise, choose **URL prefix** → `https://satyamkumar.me/tare-mac/`, download the `googleXXXX.html` file, place it in `site/`, and push to `main`.
3. **Sitemaps** → submit:
   ```text
   https://satyamkumar.me/tare-mac/sitemap.xml
   ```
4. **URL Inspection** → paste `https://satyamkumar.me/tare-mac/` → click **Request Indexing**.

---

## 2. Awesome-List PR Entries (High-Authority Backlinks)

### `jaywcjlove/awesome-mac` (System / Cleaning)
```markdown
- [Tare](https://github.com/Satyamjha108/tare-mac) - Zero-dependency, offline, Trash-first macOS storage cleaner & CLI for developers and local AI users (Ollama duplicate auditor, LM Studio bloat, orphaned VMs, Space Lens sunburst). [![Open-Source Software][OSS Icon]](https://github.com/Satyamjha108/tare-mac) [![Freeware][Freeware Icon]](https://satyamkumar.me/tare-mac/)
```

### `serhii-londar/open-source-mac-os-apps` (Utilities)
```markdown
- [Tare](https://github.com/Satyamjha108/tare-mac) - Native SwiftUI macOS storage cleaner & CLI built for developers and local AI users (Ollama blob graph auditor, Space Lens sunburst, zero telemetry, Trash-first). ![Swift](https://img.shields.io/badge/-Swift-F05138?style=flat-square&logo=swift&logoColor=white)
```

---

## 3. Show HN (Hacker News)

**Title:**
> Show HN: Tare – Offline Mac storage cleaner that caught a 6.15 GB hidden Ollama duplicate

**Text:**
> While cleaning my Apple Silicon Mac I freed ~70 GiB — and almost none of it was stuff consumer cleaners touch: ~23 GiB of LM Studio `.internal`/`extensions` bloat, a **6.15 GiB hidden `llamacpp` GGUF manifest** duplicating my active `qwen3.5:9b-mlx` model (invisible to `ollama list`), 9.5 GiB of an uninstalled Android emulator VM, and 7.5 GiB of rebuildable `target/`/`.venv`/`node_modules` dirs.
>
> So I built **Tare** (MIT, zero external deps, zero telemetry, zero root daemon):
> - Native SwiftUI Mac app (`4.2 MB`) + companion `tare` CLI (`brew install --cask satyamjha108/tap/tare`)
> - Ollama manifest-graph auditor that proves zero shared-blob overlap right before deletion
> - Active vs. orphaned VM/emulator detection (never wipes saves of installed emulators)
> - Marker-verified project artifact cleanup (`target/` needs `Cargo.toml`/`pom.xml`, `.venv` needs `pyvenv.cfg`)
> - Interactive radial sunburst Space Lens using real APFS allocated bytes (`totalFileAllocatedSizeKey`)
> - Immutable blocklist + Keep List parent protection + Trash-first everywhere
> - Sibling mobile apps using strict OS-native sandboxes: **Tare Pocket** (iOS PhotoKit) and **Tare Droid** (Android, zero `INTERNET` permission, SHA-256 duplicates)
>
> Site: https://satyamkumar.me/tare-mac/
> Repo: https://github.com/Satyamjha108/tare-mac

---

## 4. Reddit — `r/LocalLLaMA`

**Title:**
> PSA: Check `~/.ollama/models/manifests` — I found a hidden 6.15 GB `llamacpp` duplicate not shown in `ollama list`, so I built a free open-source auditor (Tare)

**Highlights to include:**
- Screenshot / `hero-tare-suite.jpg`
- Exact command: `tare audit-ollama`
- Explain how Tare checks disjoint blob references right before deletion so MLX/GGUF shared layers are never touched
- Link: `https://satyamkumar.me/tare-mac/` & `brew install --cask satyamjha108/tap/tare`

---

## 5. Reddit — `r/macapps` & `r/MacOS`

**Title:**
> [Free & Open Source] Tare – 4.2 MB offline SwiftUI storage cleaner for devs & local AI users (Trash-first, zero telemetry, Space Lens sunburst + CLI)

**Key proof points:**
- `~70 GiB` reclaimed in real teardown (`0.35s` scan, `0` outbound network requests — CI-grepped!)
- Compared honestly against PureMac, Mole, DaisyDisk, and CleanMyMac
- Includes **Tare Pocket** (iPhone unsigned `.ipa`) & **Tare Droid** (Android `.apk`, zero `INTERNET` permission)

---

## 6. X / LinkedIn Short Post

> Generic Mac cleaners charge \$40/yr and stop at browser caches.
>
> On my Mac I found:
> • 23 GiB hidden LM Studio bloat
> • 6.15 GiB Ollama duplicate GGUF (not in `ollama list`!)
> • 9.5 GiB uninstalled emulator VM
> • 7.5 GiB `target/` + `.venv/` + `node_modules/`
>
> So I shipped **Tare Suite v1.1.0** — free, MIT, 100% offline, Trash-first:
> • **Tare** (macOS SwiftUI 4.2 MB + CLI)
> • **Tare Pocket** (iPhone PhotoKit)
> • **Tare Droid** (Android, zero `INTERNET` permission)
>
> `brew install --cask satyamjha108/tap/tare`
> Website: https://satyamkumar.me/tare-mac/
> GitHub: https://github.com/Satyamjha108/tare-mac
