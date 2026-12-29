/**
 * Main interactive controller for Tare Suite (https://satyamkumar.me/tare-mac/).
 * Uses vendored local GSAP + ScrollTrigger and Three.js (zero external script CDNs).
 * Zero innerHTML assignments; all dynamic markup uses safe DOM APIs.
 */
import { BREW_CMD, PLATFORMS, LENS_DATA, CLI_OUTPUTS } from "./data.js";

const THEME_KEY = "tare-color-scheme";
const SVG_NS = "http://www.w3.org/2000/svg";
const reducedMotion = window.matchMedia("(prefers-reduced-motion: reduce)").matches;
const gsap = window.gsap;
const ScrollTrigger = window.ScrollTrigger;
if (gsap && ScrollTrigger) {
  gsap.registerPlugin(ScrollTrigger);
}

function el(tag, className, text) {
  const node = document.createElement(tag);
  if (className) node.className = className;
  if (typeof text === "string") node.textContent = text;
  return node;
}

function svgEl(tag, attrs = {}) {
  const node = document.createElementNS(SVG_NS, tag);
  Object.entries(attrs).forEach(([k, v]) => node.setAttribute(k, String(v)));
  return node;
}

function isLightTheme() {
  if (document.documentElement.dataset.theme === "light") return true;
  if (document.documentElement.dataset.theme === "dark") return false;
  return window.matchMedia("(prefers-color-scheme: light)").matches;
}

/* Theme toggle with system preference respect */
function initTheme() {
  const btn = document.getElementById("theme-toggle");
  const schemeMeta = document.querySelector('meta[name="color-scheme"]');

  function syncLabel() {
    if (!btn) return;
    const light = isLightTheme();
    btn.textContent = light ? "Dark" : "Paper";
    btn.setAttribute("aria-label", light ? "Switch to dark theme" : "Switch to warm paper theme");
  }

  syncLabel();
  if (btn) {
    btn.addEventListener("click", () => {
      const next = isLightTheme() ? "dark" : "light";
      document.documentElement.dataset.theme = next;
      if (schemeMeta) schemeMeta.content = next;
      try {
        window.localStorage.setItem(THEME_KEY, next);
      } catch {
        // Storage unavailable
      }
      syncLabel();
    });
  }
}

/* Scroll progress hairline */
function initScrollRail() {
  const fill = document.getElementById("scroll-rail-fill");
  if (!fill) return;
  const update = () => {
    const max = Math.max(1, document.documentElement.scrollHeight - window.innerHeight);
    const ratio = Math.max(0, Math.min(1, window.scrollY / max));
    fill.style.transform = `scaleX(${ratio.toFixed(4)})`;
  };
  update();
  window.addEventListener("scroll", update, { passive: true });
}

/* Copy buttons with live-region feedback and fallback */
const copyTimers = new WeakMap();
let lastAnnouncement = "";

function legacyCopy(text) {
  const previousFocus = document.activeElement;
  const field = document.createElement("textarea");
  field.value = text;
  field.setAttribute("readonly", "");
  field.style.position = "fixed";
  field.style.insetBlockStart = "0";
  field.style.opacity = "0";
  document.body.appendChild(field);
  field.select();
  try {
    return document.execCommand("copy");
  } catch {
    return false;
  } finally {
    field.remove();
    if (previousFocus && typeof previousFocus.focus === "function") {
      previousFocus.focus({ preventScroll: true });
    }
  }
}

function reportCopy(button, tipEl, ok) {
  window.clearTimeout(copyTimers.get(button));
  button.removeAttribute("data-copied");
  button.removeAttribute("data-failed");
  const baseLabel = button.dataset.defaultLabel || "Copy";
  let message = ok ? "Copied" : "Copy failed";
  if (message === lastAnnouncement) {
    message += "\u00A0";
  }
  lastAnnouncement = message;

  if (tipEl) {
    tipEl.textContent = "";
    tipEl.classList.remove("is-visible");
  }
  void button.offsetWidth;
  button.setAttribute(ok ? "data-copied" : "data-failed", "");
  button.textContent = ok ? "Copied" : "Failed";
  window.requestAnimationFrame(() => {
    if (tipEl) {
      tipEl.textContent = message;
      tipEl.classList.add("is-visible");
    }
  });

  const timer = window.setTimeout(() => {
    button.removeAttribute("data-copied");
    button.removeAttribute("data-failed");
    button.textContent = baseLabel;
    if (tipEl) {
      tipEl.textContent = "";
      tipEl.classList.remove("is-visible");
    }
  }, 2000);
  copyTimers.set(button, timer);
}

async function copyString(text, button, tipEl) {
  if (!text) return;
  let ok = false;
  try {
    if (navigator.clipboard && typeof navigator.clipboard.writeText === "function") {
      await navigator.clipboard.writeText(text);
      ok = true;
    } else {
      ok = legacyCopy(text);
    }
  } catch {
    ok = legacyCopy(text);
  }
  reportCopy(button, tipEl, ok);
}

function initCopyButtons(getActiveCliCommand) {
  const brewBtn = document.getElementById("copy-brew");
  const brewTip = document.getElementById("copy-brew-tip");
  if (brewBtn) {
    brewBtn.dataset.defaultLabel = "Copy";
    brewBtn.addEventListener("click", () => copyString(BREW_CMD, brewBtn, brewTip));
  }

  const cliBtn = document.getElementById("copy-cli");
  const cliTip = document.getElementById("copy-cli-tip");
  if (cliBtn) {
    cliBtn.dataset.defaultLabel = "Copy";
    cliBtn.addEventListener("click", () => {
      const cmd = typeof getActiveCliCommand === "function" ? getActiveCliCommand() : "";
      copyString(cmd, cliBtn, cliTip);
    });
  }
}

/* Three Interactive 3D Swinging Platform Doors */
function initPlatformDoors() {
  const container = document.getElementById("doors-corridor");
  const openAllBtn = document.getElementById("doors-open-all");
  const closeAllBtn = document.getElementById("doors-close-all");
  if (!container) return;

  const bayRefs = [];

  PLATFORMS.forEach((plat) => {
    const bay = el("article", "door-bay");
    bay.dataset.doorId = plat.id;

    // Interior revealed behind door
    const interior = el("div", "door-interior");

    const topBar = el("div", "door-interior-bar");
    const closeBtn = el("button", "door-close-btn", "Close Door");
    closeBtn.type = "button";
    closeBtn.setAttribute("aria-label", `Close ${plat.label} door`);
    topBar.appendChild(closeBtn);
    topBar.appendChild(el("span", "door-badge", plat.badge));

    const picture = document.createElement("picture");
    const source = document.createElement("source");
    source.srcset = plat.image;
    source.type = "image/webp";
    const img = el(
      "img",
      `door-interior-media ${plat.id === "ios" ? "is-ios" : plat.id === "android" ? "is-android" : ""}`
    );
    img.src = plat.imageFallback;
    img.alt = plat.imageAlt;
    img.width = 1344;
    img.height = 756;
    img.loading = "lazy";
    picture.appendChild(source);
    picture.appendChild(img);

    const headRow = el("div", "door-head-row");
    const appIcon = el("img", "door-app-icon");
    appIcon.src = plat.icon;
    appIcon.alt = plat.iconAlt;
    appIcon.width = plat.iconSize;
    appIcon.height = plat.iconSize;
    appIcon.loading = "lazy";
    headRow.appendChild(appIcon);
    const titleWrap = el("div");
    titleWrap.appendChild(el("h3", "door-interior-title", plat.roomTitle));
    headRow.appendChild(titleWrap);

    const desc = el("p", "door-interior-desc", plat.summary);
    const sandbox = el("p", "door-sandbox", plat.sandboxNote);

    const featList = el("ul", "door-feat-list");
    plat.features.forEach((f) => {
      featList.appendChild(el("li", "", f));
    });

    const linksWrap = el("div", "door-links");
    const dlLink = el("a");
    dlLink.href = plat.href;
    dlLink.target = "_blank";
    dlLink.rel = "noopener noreferrer";
    dlLink.appendChild(el("span", "", `${plat.cta} (${plat.artifact})`));
    dlLink.appendChild(el("span", "", "Open"));
    linksWrap.appendChild(dlLink);

    interior.appendChild(topBar);
    interior.appendChild(picture);
    interior.appendChild(headRow);
    interior.appendChild(desc);
    interior.appendChild(sandbox);
    interior.appendChild(featList);
    interior.appendChild(linksWrap);

    // Exterior door leaf
    const leaf = el("button", "door-leaf");
    leaf.type = "button";
    leaf.setAttribute("aria-expanded", "false");
    leaf.setAttribute("aria-label", `Open ${plat.roomTitle} door`);

    const topRow = el("div", "door-top");
    topRow.appendChild(el("span", "", `Door ${plat.index}`));
    topRow.appendChild(el("span", "", "Enter"));

    const frame = el("div", "door-leaf-frame");
    const leafIcon = el("img", "door-leaf-icon");
    leafIcon.src = plat.icon;
    leafIcon.alt = "";
    leafIcon.width = plat.iconSize;
    leafIcon.height = plat.iconSize;
    leafIcon.loading = "lazy";
    const handle = el("span", "door-handle");
    handle.setAttribute("aria-hidden", "true");
    frame.appendChild(leafIcon);
    frame.appendChild(handle);

    const foot = el("div");
    foot.appendChild(el("p", "door-label", plat.label));
    const sub = el("div", "door-sub");
    sub.appendChild(el("span", "", plat.subtitle));
    sub.appendChild(el("span", "", "Click to swing"));
    foot.appendChild(sub);

    leaf.appendChild(topRow);
    leaf.appendChild(frame);
    leaf.appendChild(foot);

    function setOpen(open) {
      bay.classList.toggle("is-open", open);
      leaf.setAttribute("aria-expanded", open ? "true" : "false");
      if (gsap && !reducedMotion) {
        gsap.to(leaf, {
          rotateY: open ? -108 : 0,
          duration: 0.72,
          ease: open ? "power3.out" : "power2.inOut",
        });
      } else {
        leaf.style.transform = open ? "rotateY(-108deg)" : "rotateY(0deg)";
      }
    }

    leaf.addEventListener("click", () => setOpen(true));
    closeBtn.addEventListener("click", () => {
      setOpen(false);
      leaf.focus();
    });

    bay.appendChild(interior);
    bay.appendChild(leaf);
    container.appendChild(bay);
    bayRefs.push({ bay, setOpen });
  });

  if (openAllBtn) {
    openAllBtn.addEventListener("click", () => bayRefs.forEach((b) => b.setOpen(true)));
  }
  if (closeAllBtn) {
    closeAllBtn.addEventListener("click", () => bayRefs.forEach((b) => b.setOpen(false)));
  }
}

/* Interactive Flat Matte SVG Space Lens linked with Teardown Table */
function arcPath(cx, cy, innerR, outerR, startAngle, endAngle) {
  const x1 = cx + outerR * Math.cos(startAngle);
  const y1 = cy + outerR * Math.sin(startAngle);
  const x2 = cx + outerR * Math.cos(endAngle);
  const y2 = cy + outerR * Math.sin(endAngle);
  const x3 = cx + innerR * Math.cos(endAngle);
  const y3 = cy + innerR * Math.sin(endAngle);
  const x4 = cx + innerR * Math.cos(startAngle);
  const y4 = cy + innerR * Math.sin(startAngle);
  const large = endAngle - startAngle > Math.PI ? 1 : 0;

  return [
    `M ${x1.toFixed(2)} ${y1.toFixed(2)}`,
    `A ${outerR} ${outerR} 0 ${large} 1 ${x2.toFixed(2)} ${y2.toFixed(2)}`,
    `L ${x3.toFixed(2)} ${y3.toFixed(2)}`,
    `A ${innerR} ${innerR} 0 ${large} 0 ${x4.toFixed(2)} ${y4.toFixed(2)}`,
    "Z",
  ].join(" ");
}

function initSpaceLens() {
  const svg = document.getElementById("lens-svg");
  const tbody = document.getElementById("teardown-tbody");
  const valEl = document.getElementById("lens-val");
  const lblEl = document.getElementById("lens-lbl");
  const shareEl = document.getElementById("lens-share");
  const statusEl = document.getElementById("lens-status");
  const resetBtn = document.getElementById("lens-reset");
  if (!svg || !tbody) return;

  const totalGiB = LENS_DATA.reduce((sum, item) => sum + item.size, 0);
  const cx = 180;
  const cy = 180;
  const baseOuter = 154;
  const activeOuter = 164;
  const innerR = 102;
  const gapRad = 0.016;

  let cursor = -Math.PI / 2;
  const slices = LENS_DATA.map((item) => {
    const sweep = (item.size / totalGiB) * Math.PI * 2;
    const slice = {
      ...item,
      start: cursor,
      end: cursor + sweep - gapRad,
      pct: (item.size / totalGiB) * 100,
    };
    cursor += sweep;
    return slice;
  });

  // Outer precision rule ring
  const outerGuide = svgEl("circle", {
    cx,
    cy,
    r: 172,
    fill: "none",
    stroke: "var(--rule-strong)",
    "stroke-width": 1,
  });
  const innerGuide = svgEl("circle", {
    cx,
    cy,
    r: 95,
    fill: "none",
    stroke: "var(--rule)",
    "stroke-width": 1,
  });
  svg.appendChild(outerGuide);
  svg.appendChild(innerGuide);

  let hoveredId = null;
  let pinnedId = null;

  const pathMap = new Map();
  const rowMap = new Map();
  const swatchMap = new Map();

  function activeId() {
    return hoveredId || pinnedId;
  }

  function colorFor(slice) {
    return isLightTheme() ? slice.colorLight : slice.colorDark;
  }

  function renderState() {
    const current = activeId();
    const activeSlice = current ? slices.find((s) => s.id === current) : null;

    slices.forEach((s) => {
      const path = pathMap.get(s.id);
      const row = rowMap.get(s.id);
      const swatch = swatchMap.get(s.id);
      const isSelected = current === s.id;
      const color = colorFor(s);

      if (path) {
        path.setAttribute("d", arcPath(cx, cy, innerR, isSelected ? activeOuter : baseOuter, s.start, s.end));
        path.setAttribute("fill", color);
        path.setAttribute("opacity", current && !isSelected ? "0.34" : "1");
        path.setAttribute("aria-pressed", pinnedId === s.id ? "true" : "false");
      }
      if (row) {
        row.classList.toggle("is-active", isSelected);
        row.setAttribute("aria-selected", isSelected ? "true" : "false");
      }
      if (swatch) {
        swatch.style.backgroundColor = color;
      }
    });

    if (activeSlice) {
      if (valEl) valEl.textContent = `${activeSlice.size.toFixed(activeSlice.size % 1 === 0 ? 1 : 2)} GiB`;
      if (lblEl) lblEl.textContent = activeSlice.shortLabel;
      if (shareEl) shareEl.textContent = `${activeSlice.pct.toFixed(1)}% of teardown`;
      if (statusEl) statusEl.textContent = activeSlice.path;
    } else {
      if (valEl) valEl.textContent = `~${Math.round(totalGiB)} GiB`;
      if (lblEl) lblEl.textContent = "Reclaimed";
      if (shareEl) shareEl.textContent = "APFS allocated bytes";
      if (statusEl) statusEl.textContent = "Hover or select a ring segment";
    }
    if (resetBtn) resetBtn.hidden = !pinnedId;
  }

  function togglePin(id) {
    pinnedId = pinnedId === id ? null : id;
    renderState();
  }

  slices.forEach((s) => {
    const path = svgEl("path", {
      d: arcPath(cx, cy, innerR, baseOuter, s.start, s.end),
      fill: colorFor(s),
      class: "lens-slice",
      tabindex: "0",
      role: "button",
      "aria-label": `${s.label}: ${s.size.toFixed(2)} GiB (${s.pct.toFixed(1)}%)`,
      "aria-pressed": "false",
    });
    path.addEventListener("pointerenter", () => {
      hoveredId = s.id;
      renderState();
    });
    path.addEventListener("pointerleave", () => {
      hoveredId = null;
      renderState();
    });
    path.addEventListener("focus", () => {
      hoveredId = s.id;
      renderState();
    });
    path.addEventListener("blur", () => {
      hoveredId = null;
      renderState();
    });
    path.addEventListener("click", () => togglePin(s.id));
    path.addEventListener("keydown", (ev) => {
      if (ev.key === "Enter" || ev.key === " ") {
        ev.preventDefault();
        togglePin(s.id);
      }
    });
    svg.appendChild(path);
    pathMap.set(s.id, path);

    // Table row
    const tr = document.createElement("tr");
    tr.tabIndex = 0;
    tr.dataset.lensId = s.id;
    tr.setAttribute("aria-selected", "false");

    const th = document.createElement("th");
    th.scope = "row";
    const swatch = el("span", "teardown-swatch");
    swatch.setAttribute("aria-hidden", "true");
    swatch.style.backgroundColor = colorFor(s);
    th.appendChild(swatch);
    th.appendChild(document.createTextNode(s.label));
    th.appendChild(el("span", "teardown-note", s.note));
    swatchMap.set(s.id, swatch);

    const tdTier = document.createElement("td");
    tdTier.appendChild(el("span", "teardown-tag", s.status));

    const tdSize = el("td", "teardown-size", `${s.size.toFixed(s.size === 6.15 || s.size === 1.55 ? 2 : 1)} GiB`);

    tr.appendChild(th);
    tr.appendChild(tdTier);
    tr.appendChild(tdSize);

    tr.addEventListener("pointerenter", () => {
      hoveredId = s.id;
      renderState();
    });
    tr.addEventListener("pointerleave", () => {
      hoveredId = null;
      renderState();
    });
    tr.addEventListener("focus", () => {
      hoveredId = s.id;
      renderState();
    });
    tr.addEventListener("blur", () => {
      hoveredId = null;
      renderState();
    });
    tr.addEventListener("click", () => togglePin(s.id));
    tr.addEventListener("keydown", (ev) => {
      if (ev.key === "Enter" || ev.key === " ") {
        ev.preventDefault();
        togglePin(s.id);
      }
    });

    tbody.appendChild(tr);
    rowMap.set(s.id, tr);
  });

  if (resetBtn) {
    resetBtn.addEventListener("click", () => {
      pinnedId = null;
      hoveredId = null;
      renderState();
    });
  }

  const themeObserver = new MutationObserver(renderState);
  themeObserver.observe(document.documentElement, {
    attributes: true,
    attributeFilter: ["data-theme"],
  });

  renderState();
}

/* Interactive CLI Output Viewer */
function initCliViewer() {
  const outEl = document.getElementById("cli-output");
  const capEl = document.getElementById("cli-caption");
  const tabs = Array.from(document.querySelectorAll(".cli-tab"));
  if (!outEl || tabs.length === 0) return () => "";

  let activeKey = "audit";
  let timerId = 0;

  function render(key, animate = true) {
    activeKey = key;
    const entry = CLI_OUTPUTS[key] || CLI_OUTPUTS.audit;
    const text = entry.lines.join("\n");
    window.clearInterval(timerId);

    if (capEl) capEl.textContent = entry.caption;
    tabs.forEach((btn) => {
      const selected = btn.dataset.cmd === key;
      btn.classList.toggle("is-active", selected);
      btn.setAttribute("aria-selected", selected ? "true" : "false");
    });

    if (!animate || reducedMotion) {
      outEl.textContent = text;
      return;
    }

    outEl.textContent = "";
    let i = 0;
    timerId = window.setInterval(() => {
      i += 18;
      outEl.textContent = text.slice(0, i);
      if (i >= text.length) window.clearInterval(timerId);
    }, 10);
  }

  tabs.forEach((btn) => {
    btn.addEventListener("click", () => render(btn.dataset.cmd || "audit", true));
  });

  render("audit", false);
  return () => (CLI_OUTPUTS[activeKey] ? CLI_OUTPUTS[activeKey].command : "");
}

/* Subtle GSAP entrance choreography */
function initGsapReveals() {
  if (!gsap || reducedMotion) return;

  const staggerTargets = document.querySelectorAll(".hero-stagger");
  if (staggerTargets.length > 0) {
    gsap.from(staggerTargets, {
      y: 20,
      opacity: 0,
      duration: 0.68,
      stagger: 0.08,
      ease: "power3.out",
      clearProps: "transform,opacity",
    });
  }

  if (ScrollTrigger) {
    document.querySelectorAll(".reveal-band").forEach((band) => {
      gsap.from(band, {
        y: 24,
        opacity: 0,
        duration: 0.62,
        ease: "power2.out",
        clearProps: "transform,opacity",
        scrollTrigger: {
          trigger: band,
          start: "top 88%",
          once: true,
        },
      });
    });
  }
}

function boot() {
  initTheme();
  initScrollRail();
  initPlatformDoors();
  initSpaceLens();
  const getCliCmd = initCliViewer();
  initCopyButtons(getCliCmd);
  initGsapReveals();

  const heroCanvas = document.getElementById("hero-canvas");
  const sceneToggle = document.getElementById("scene-toggle");
  if (heroCanvas) {
    const can3D =
      !window.matchMedia("(prefers-reduced-motion: reduce)").matches &&
      window.matchMedia("(hover: hover) and (pointer: fine)").matches &&
      !window.matchMedia("(max-width: 900px)").matches &&
      !(navigator.connection && navigator.connection.saveData) &&
      !(typeof navigator.deviceMemory === "number" && navigator.deviceMemory <= 4);
    if (can3D) {
      const load = () =>
        import("./scene3d.js")
          .then((mod) => mod.initHeroScene(heroCanvas, sceneToggle))
          .catch(() => {
            if (sceneToggle) sceneToggle.hidden = true;
            heroCanvas.parentElement?.classList.add("is-lite-hero");
          });
      if ("requestIdleCallback" in window) window.requestIdleCallback(load, { timeout: 1400 });
      else window.setTimeout(load, 200);
    } else {
      heroCanvas.hidden = true;
      if (sceneToggle) sceneToggle.hidden = true;
      heroCanvas.parentElement?.classList.add("is-lite-hero");
    }
  }
}

if (document.readyState === "loading") {
  document.addEventListener("DOMContentLoaded", boot);
} else {
  boot();
}
