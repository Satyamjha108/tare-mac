const BREW_CMD = "brew install --cask satyamjha108/tap/tare";
const REDUCED_MOTION = window.matchMedia("(prefers-reduced-motion: reduce)").matches;

const toast = document.getElementById("toast");
let toastTimer = null;
function showToast(msg) {
  if (!toast) return;
  toast.textContent = msg;
  toast.classList.add("is-visible");
  clearTimeout(toastTimer);
  toastTimer = setTimeout(() => toast.classList.remove("is-visible"), 2200);
}

async function copyText(text, label) {
  try {
    await navigator.clipboard.writeText(text);
    showToast(label || `Copied ${text}`);
  } catch {
    showToast(text);
  }
}

document.getElementById("copy-brew")?.addEventListener("click", () =>
  copyText(BREW_CMD, "Copied Homebrew install command!")
);

// Theme toggle respecting system preference
const schemeMeta = document.querySelector('meta[name="color-scheme"]');
const osDark = window.matchMedia("(prefers-color-scheme: dark)");
document.getElementById("theme-toggle")?.addEventListener("click", () => {
  const cur = document.documentElement.dataset.theme || (osDark.matches ? "dark" : "light");
  const next = cur === "dark" ? "light" : "dark";
  document.documentElement.dataset.theme = next;
  if (schemeMeta) schemeMeta.content = next;
  try { localStorage.setItem("tare-color-scheme", next); } catch {}
  showToast(`Theme: ${next.toUpperCase()}`);
});

// Scroll-driven animation fallbacks (Modern Web Guidance)
if (!CSS.supports?.("animation-timeline", "scroll()")) {
  const bar = document.getElementById("scroll-progress");
  window.addEventListener("scroll", () => {
    const max = Math.max(1, document.documentElement.scrollHeight - window.innerHeight);
    if (bar) bar.style.transform = `scaleX(${Math.min(1, window.scrollY / max)})`;
  }, { passive: true });
}

if (!REDUCED_MOTION && !CSS.supports?.("(animation-timeline: view()) and (animation-range: entry)")) {
  const items = document.querySelectorAll(".reveal");
  items.forEach((el) => el.classList.add("js-ready"));
  const io = new IntersectionObserver((entries) => {
    for (const en of entries) {
      if (en.isIntersecting) {
        en.target.classList.add("js-visible");
        io.unobserve(en.target);
      }
    }
  }, { threshold: 0.1 });
  items.forEach((el) => io.observe(el));
}

// Interactive DaisyDisk-inspired Sunburst Canvas
const LENS_DATA = [
  { label: "LM Studio Bloat", size: 23.0, color: "#b67bfa" },
  { label: "Dev & App Caches", size: 15.2, color: "#26d99e" },
  { label: "Orphaned Avo VM", size: 9.5, color: "#faba3e" },
  { label: "Project Artifacts", size: 7.5, color: "#7363fc" },
  { label: "Ollama Dup GGUF", size: 6.15, color: "#38bdf8" },
  { label: "Colima Docker VM", size: 5.3, color: "#f76b6b" },
  { label: "MuMu Global (Old)", size: 1.8, color: "#84f26b" },
  { label: "Other Leftovers", size: 1.55, color: "#64748b" },
];
const totalGiB = LENS_DATA.reduce((a, b) => a + b.size, 0);

const canvas = document.getElementById("sunburst");
const valEl = document.getElementById("lens-val");
const lblEl = document.getElementById("lens-lbl");
const legendEl = document.getElementById("lens-legend");

if (canvas) {
  const ctx = canvas.getContext("2d");
  const dpr = Math.min(window.devicePixelRatio || 1, 2);
  const size = 320;
  canvas.width = size * dpr;
  canvas.height = size * dpr;
  ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
  const cx = size / 2;
  const cy = size / 2;

  const slices = [];
  let angle = -Math.PI / 2;
  for (const item of LENS_DATA) {
    const sweep = (item.size / totalGiB) * Math.PI * 2;
    slices.push({ ...item, start: angle, end: angle + sweep });
    angle += sweep;
  }

  let hovered = null;
  function draw() {
    ctx.clearRect(0, 0, size, size);
    for (const s of slices) {
      const isH = hovered && hovered.label === s.label;
      ctx.beginPath();
      ctx.arc(cx, cy, isH ? 148 : 140, s.start, s.end - 0.012);
      ctx.arc(cx, cy, 88, s.end - 0.012, s.start, true);
      ctx.closePath();
      ctx.fillStyle = s.color;
      ctx.globalAlpha = hovered && !isH ? 0.45 : 0.92;
      ctx.fill();
    }
    ctx.globalAlpha = 1;
    // Outer precision ring
    ctx.beginPath();
    ctx.arc(cx, cy, 154, 0, Math.PI * 2);
    ctx.strokeStyle = "rgba(255,255,255,0.08)";
    ctx.lineWidth = 1;
    ctx.stroke();

    if (hovered) {
      valEl.textContent = `${hovered.size.toFixed(1)} GiB`;
      lblEl.textContent = hovered.label;
    } else {
      valEl.textContent = "~70 GiB";
      lblEl.textContent = "Reclaimed";
    }
  }
  draw();

  canvas.addEventListener("pointermove", (e) => {
    const r = canvas.getBoundingClientRect();
    const x = ((e.clientX - r.left) / r.width) * size - cx;
    const y = ((e.clientY - r.top) / r.height) * size - cy;
    const rad = Math.hypot(x, y);
    if (rad < 84 || rad > 152) {
      hovered = null;
      draw();
      return;
    }
    let a = Math.atan2(y, x);
    if (a < -Math.PI / 2) a += Math.PI * 2;
    hovered = slices.find((s) => a >= s.start && a <= s.end) || null;
    draw();
  });
  canvas.addEventListener("pointerleave", () => { hovered = null; draw(); });

  if (legendEl) {
    for (const s of slices) {
      const div = document.createElement("div");
      div.className = "leg-item";
      div.innerHTML = `<span class="leg-left"><i class="leg-dot" style="background:${s.color}"></i>${s.label}</span><span class="mono">${s.size.toFixed(1)}G</span>`;
      div.addEventListener("pointerenter", () => { hovered = s; draw(); });
      div.addEventListener("pointerleave", () => { hovered = null; draw(); });
      legendEl.appendChild(div);
    }
  }
}

// Interactive CLI Demo
const CLI_OUTPUTS = {
  audit: `$ tare audit-ollama
Ollama Audit: ~/.ollama/models
Total blobs on disk: 15.62 GB
Active models: 9.47 GB | Hidden duplicates: 6.15 GB | Orphan blobs: 940 B

[HIDDEN/DUP]  6.15 GB     qwen3.5:9b (llamacpp internal copy)  (5 unique / 0 shared blobs)
[ACTIVE]      8.29 GB     qwen3.5:9b-mlx                       (770 unique / 0 shared blobs)
[ACTIVE]      940.4 MB    qwen2.5-coder:1.5b-base              (4 unique / 0 shared blobs)
[ACTIVE]      261.6 MB    nomic-embed-text:latest              (4 unique / 0 shared blobs)

✓ Zero blob overlap verified before removal — active models are untouched.`,

  scan: `$ tare scan
Tare Storage Scan (0.35s)
Disk: 124.16 GB used / 336.22 GB free of 460.38 GB
Reclaimable: 9.35 GB  (Safe: 77.2 MB · Review: 9.28 GB · Protected: 9.47 GB)

[PROTECTED]  8.29 GB     Ollama Model: qwen3.5:9b-mlx  (AI Bloat, 16d ago)
[REVIEW]     8.15 GB     MuMu Player VM Data           (VMs, 18m ago · Active)
[PROTECTED]  940.4 MB    Ollama Model: qwen2.5-coder   (AI Bloat, 2mo ago)
[SAFE]       65.6 MB     Antigravity Cache             (Caches, 1d ago)
[REVIEW]     39.1 MB     phone-link-mac / build        (Projects, 5d ago)
[REVIEW]     22.6 MB     gully-surfers / build         (Projects, 15d ago)`,

  dry: `$ tare clean --safe --dry-run
[DRY RUN] Would free 77.2 MB across 2 item(s) (Move to Trash (Reversible)).
  • 65.6 MB — Antigravity Cache
  • 11.6 MB — com.glouel.Aerial-App

No files were modified. Re-run without --dry-run to move Safe items to Trash.`,
};

const termOut = document.getElementById("term-output");
let activeCmd = "audit";
let typeTimer = null;

function renderCmd(key) {
  activeCmd = key;
  const text = CLI_OUTPUTS[key] || "";
  clearInterval(typeTimer);
  if (!termOut) return;
  if (REDUCED_MOTION) {
    termOut.textContent = text;
    return;
  }
  termOut.textContent = "";
  let i = 0;
  typeTimer = setInterval(() => {
    i += 12;
    termOut.textContent = text.slice(0, i);
    if (i >= text.length) clearInterval(typeTimer);
  }, 10);
}

renderCmd("audit");
document.querySelectorAll(".term-tab").forEach((btn) => {
  btn.addEventListener("click", () => {
    document.querySelectorAll(".term-tab").forEach((b) => b.classList.toggle("is-active", b === btn));
    renderCmd(btn.dataset.cmd);
  });
});
document.getElementById("copy-term")?.addEventListener("click", () => {
  const firstLine = (CLI_OUTPUTS[activeCmd] || "").split("\n")[0].replace(/^\$\s*/, "");
  copyText(firstLine, `Copied: ${firstLine}`);
});
