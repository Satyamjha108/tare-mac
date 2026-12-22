# Landing Page Benchmark — Top Developer & Mac App Sites

Before designing the **Tare Suite** website (`https://satyamkumar.me/tare-mac/`), we studied and ranked the best modern developer-tool and macOS utility landing pages to extract their winning patterns.

| Rank | Site | Winning Design DNA (Adopted by Tare) | Avoided Anti-Pattern | Score |
| ---: | --- | --- | --- | ---: |
| **1** | **Raycast** | Inky `#070B11` surface ladder, 1px hairline borders, interactive command-bar hero CTA, zero sales fluff | Heavy decorative blur that tanks scroll FPS | 9.5 / 10 |
| **2** | **Linear** | Surgical typography, generous negative space, crisp macOS window chrome frames, restrained accent lighting | Too abstract — hide real utility metrics | 9.4 / 10 |
| **3** | **OrbStack** | Direct speed & memory callouts right above the fold (`0.35s scan`, `4.2 MB binary`, `0 telemetry`), developer-native copy | Single-platform focus only | 9.2 / 10 |
| **4** | **DaisyDisk** | The radial sunburst disk map *is* the visual centerpiece — instant visual comprehension | Dated skeuomorphic chrome | 8.8 / 10 |
| **5** | **Warp** | Terminal output preview blocks showing real CLI commands (`tare scan`, `tare audit-ollama`) | Overly loud neon rainbow accents | 8.4 / 10 |
| **6** | **Mole (`mo`)** | Honest, Homebrew-first one-line install copy right in the hero | Text-only presentation with no interactive web showcase | 8.1 / 10 |

## Design Decisions Applied to `site/`

- **App-as-Brand Obsidian Palette**: Matches `Tare.app`, `Tare Pocket`, and `Tare Droid` natively (`#070B11` → `#0F1520`, 1px translucent hairlines, **Emerald → Cyan** macOS, **Sky → Indigo** iOS, **Lime → Teal** Android).
- **Interactive Real-World Sunburst & Terminal**: Includes a live HTML/CSS/Canvas sunburst demo inspired by DaisyDisk + a clickable interactive `tare` CLI demo terminal (`scan`, `audit-ollama`, `clean --dry-run`) inspired by Warp.
- **Zero Fluff, Instant Proof**: Hero leads directly with the real **~70 GiB reclaimed** teardown proof, one-click `brew install --cask satyamjha108/tap/tare` copy pill, and direct downloads for **macOS DMG**, **iOS IPA (unsigned)**, and **Android APK**.
- **Modern Web Standards**: Proper `color-scheme: light dark`, scroll-driven entry animations wrapped in `@supports ((animation-timeline: view()) and (animation-range: entry))` + `IntersectionObserver` fallback, and full `prefers-reduced-motion` respect.
