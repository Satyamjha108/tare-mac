/**
 * 3D architectural backdrop for Tare Suite.
 * Receding monolith portal frames over a sculpted wireframe horizon,
 * lit in muted mineral sage with quiet copper center marker.
 *
 * Uses vendored local Three.js (zero external CDN scripts).
 * Honors prefers-reduced-motion, manual Pause 3D toggle, offscreen pause,
 * and dynamic theme switching.
 */
import * as THREE from "../vendor/three.module.min.js";

function paletteForTheme() {
  const isLight =
    document.documentElement.dataset.theme === "light" ||
    (!document.documentElement.dataset.theme &&
      window.matchMedia("(prefers-color-scheme: light)").matches);
  return isLight
    ? {
        fog: 0xece7dc,
        wire: 0x9c9281,
        monolith: 0xd3cbb9,
        sage: 0x4a6653,
        copper: 0xa85024,
      }
    : {
        fog: 0x11110e,
        wire: 0x3b382e,
        monolith: 0x1e1d18,
        sage: 0x6e8f79,
        copper: 0xc86d3b,
      };
}

export function initHeroScene(canvas, toggleBtn) {
  if (!canvas) return null;

  const reducedQuery = window.matchMedia("(prefers-reduced-motion: reduce)");
  let paused = reducedQuery.matches;
  let visible = true;
  let rafId = 0;

  let renderer;
  try {
    renderer = new THREE.WebGLRenderer({
      canvas,
      antialias: true,
      alpha: true,
      powerPreference: "low-power",
    });
  } catch {
    if (toggleBtn) toggleBtn.hidden = true;
    return null;
  }

  renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, 1.75));

  const scene = new THREE.Scene();
  const colors = paletteForTheme();
  scene.fog = new THREE.Fog(colors.fog, 8, 28);

  const camera = new THREE.PerspectiveCamera(42, 1, 0.1, 60);
  camera.position.set(0, 1.85, 10.5);

  const group = new THREE.Group();
  scene.add(group);

  // Sculpted raster horizon terrain
  const terrainGeo = new THREE.PlaneGeometry(34, 24, 48, 30);
  terrainGeo.rotateX(-Math.PI / 2);
  const posAttr = terrainGeo.attributes.position;
  const baseY = new Float32Array(posAttr.count);
  for (let i = 0; i < posAttr.count; i += 1) {
    const x = posAttr.getX(i);
    const z = posAttr.getZ(i);
    const valley = Math.min(1, Math.abs(x) / 6.5);
    const ridge = (Math.sin(x * 0.45) * 0.55 + Math.cos(z * 0.4) * 0.35) * valley;
    posAttr.setY(i, ridge - 1.35);
    baseY[i] = posAttr.getY(i);
  }
  const terrainMat = new THREE.MeshBasicMaterial({
    color: colors.wire,
    wireframe: true,
    transparent: true,
    opacity: 0.42,
  });
  const terrain = new THREE.Mesh(terrainGeo, terrainMat);
  terrain.position.z = -3.5;
  group.add(terrain);

  // Receding monolith portal frames with muted mineral sage rim lines
  const portalGroup = new THREE.Group();
  const edgeMat = new THREE.LineBasicMaterial({
    color: colors.sage,
    transparent: true,
    opacity: 0.58,
  });
  const frameMat = new THREE.MeshBasicMaterial({
    color: colors.monolith,
    transparent: true,
    opacity: 0.62,
  });

  const portalCount = 5;
  const portalMeshes = [];
  for (let i = 0; i < portalCount; i += 1) {
    const portal = new THREE.Group();
    const w = 5.6 - i * 0.38;
    const h = 4.7 - i * 0.28;
    const depth = 0.16;

    const leftPillar = new THREE.Mesh(new THREE.BoxGeometry(0.24, h, depth), frameMat);
    leftPillar.position.set(-w / 2, h / 2 - 1.35, 0);
    const rightPillar = new THREE.Mesh(new THREE.BoxGeometry(0.24, h, depth), frameMat);
    rightPillar.position.set(w / 2, h / 2 - 1.35, 0);
    const lintel = new THREE.Mesh(new THREE.BoxGeometry(w + 0.5, 0.22, depth + 0.04), frameMat);
    lintel.position.set(0, h - 1.35, 0);

    const outlinePts = [
      new THREE.Vector3(-w / 2, -1.35, 0.12),
      new THREE.Vector3(-w / 2, h - 1.35, 0.12),
      new THREE.Vector3(w / 2, h - 1.35, 0.12),
      new THREE.Vector3(w / 2, -1.35, 0.12),
    ];
    const outlineGeo = new THREE.BufferGeometry().setFromPoints(outlinePts);
    const outline = new THREE.Line(outlineGeo, edgeMat);

    portal.add(leftPillar, rightPillar, lintel, outline);
    portal.position.z = 2.0 - i * 3.4;
    portal.position.x = 1.65;
    portalGroup.add(portal);
    portalMeshes.push(portal);
  }
  group.add(portalGroup);

  // Subtle vertical copper slit marker inside the vanishing axis
  const slitGeo = new THREE.BoxGeometry(0.05, 3.2, 0.05);
  const slitMat = new THREE.MeshBasicMaterial({ color: colors.copper });
  const slit = new THREE.Mesh(slitGeo, slitMat);
  slit.position.set(1.65, 0.9, -11.8);
  group.add(slit);

  let pointerX = 0;
  let pointerY = 0;
  let targetScroll = 0;
  let clockTime = 0;
  let lastTimestamp = 0;

  function renderFrame(elapsed) {
    if (!paused) {
      const attrs = terrainGeo.attributes.position;
      for (let i = 0; i < attrs.count; i += 1) {
        const x = attrs.getX(i);
        const z = attrs.getZ(i);
        const wave = Math.sin(z * 0.42 + elapsed * 0.72) * 0.14 * Math.min(1, Math.abs(x) / 5.5);
        attrs.setY(i, baseY[i] + wave);
      }
      attrs.needsUpdate = true;
    }

    camera.position.x += (pointerX * 0.65 - camera.position.x) * 0.06;
    camera.position.y += (1.85 - pointerY * 0.28 + targetScroll * 0.9 - camera.position.y) * 0.06;
    camera.position.z += (10.5 - targetScroll * 3.1 - camera.position.z) * 0.06;
    camera.lookAt(0.85, 0.35 - targetScroll * 0.4, -7.5);

    portalMeshes.forEach((portal, idx) => {
      portal.rotation.y = Math.sin(elapsed * 0.22 + idx * 0.45) * 0.025 + pointerX * 0.02;
    });

    renderer.render(scene, camera);
  }

  function resize() {
    const parent = canvas.parentElement;
    if (!parent) return;
    const rect = parent.getBoundingClientRect();
    const width = Math.max(1, Math.floor(rect.width));
    const height = Math.max(1, Math.floor(rect.height));
    renderer.setSize(width, height, false);
    camera.aspect = width / height;
    camera.updateProjectionMatrix();
    renderFrame(clockTime);
  }

  function applyThemeColors() {
    const next = paletteForTheme();
    scene.fog.color.setHex(next.fog);
    terrainMat.color.setHex(next.wire);
    frameMat.color.setHex(next.monolith);
    edgeMat.color.setHex(next.sage);
    slitMat.color.setHex(next.copper);
    renderFrame(clockTime);
  }

  function tick(ts) {
    if (paused || !visible || document.hidden) {
      rafId = 0;
      return;
    }
    if (!lastTimestamp) lastTimestamp = ts;
    const dt = Math.min(0.05, (ts - lastTimestamp) / 1000);
    lastTimestamp = ts;
    clockTime += dt;
    renderFrame(clockTime);
    rafId = window.requestAnimationFrame(tick);
  }

  function startLoop() {
    if (!rafId && !paused && visible && !document.hidden) {
      lastTimestamp = 0;
      rafId = window.requestAnimationFrame(tick);
    }
  }

  function updateToggleLabel() {
    if (!toggleBtn) return;
    toggleBtn.textContent = paused ? "Resume 3D" : "Pause 3D";
    toggleBtn.setAttribute(
      "aria-label",
      paused ? "Resume 3D background motion" : "Pause 3D background motion"
    );
  }

  if (toggleBtn) {
    updateToggleLabel();
    toggleBtn.addEventListener("click", () => {
      paused = !paused;
      updateToggleLabel();
      if (paused) {
        if (rafId) {
          window.cancelAnimationFrame(rafId);
          rafId = 0;
        }
      } else {
        startLoop();
      }
    });
  }

  window.addEventListener(
    "pointermove",
    (ev) => {
      if (paused) return;
      pointerX = (ev.clientX / Math.max(1, window.innerWidth) - 0.5) * 2;
      pointerY = (ev.clientY / Math.max(1, window.innerHeight) - 0.5) * 2;
    },
    { passive: true }
  );

  window.addEventListener(
    "scroll",
    () => {
      const parent = canvas.parentElement;
      const heroHeight = Math.max(1, parent ? parent.offsetHeight : window.innerHeight);
      targetScroll = Math.max(0, Math.min(1, window.scrollY / heroHeight));
      if (paused) renderFrame(clockTime);
    },
    { passive: true }
  );

  window.addEventListener("resize", resize);
  document.addEventListener("visibilitychange", () => {
    if (document.hidden && rafId) {
      window.cancelAnimationFrame(rafId);
      rafId = 0;
    } else {
      startLoop();
    }
  });

  if ("IntersectionObserver" in window && canvas.parentElement) {
    const io = new IntersectionObserver(
      (entries) => {
        visible = entries.some((entry) => entry.isIntersecting);
        if (!visible && rafId) {
          window.cancelAnimationFrame(rafId);
          rafId = 0;
        } else {
          startLoop();
        }
      },
      { rootMargin: "120px" }
    );
    io.observe(canvas.parentElement);
  }

  const themeObserver = new MutationObserver(applyThemeColors);
  themeObserver.observe(document.documentElement, {
    attributes: true,
    attributeFilter: ["data-theme"],
  });

  resize();
  startLoop();

  return { applyThemeColors };
}
