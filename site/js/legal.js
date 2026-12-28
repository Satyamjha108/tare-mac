(function () {
  var THEME_KEY = "tare-color-scheme";
  var btn = document.getElementById("theme-toggle");
  var schemeMeta = document.querySelector('meta[name="color-scheme"]');

  function isLight() {
    if (document.documentElement.dataset.theme === "light") return true;
    if (document.documentElement.dataset.theme === "dark") return false;
    return window.matchMedia("(prefers-color-scheme: light)").matches;
  }

  function sync() {
    if (!btn) return;
    var light = isLight();
    btn.textContent = light ? "Dark" : "Paper";
    btn.setAttribute("aria-label", light ? "Switch to dark theme" : "Switch to warm paper theme");
  }

  sync();
  if (btn) {
    btn.addEventListener("click", function () {
      var next = isLight() ? "dark" : "light";
      document.documentElement.dataset.theme = next;
      if (schemeMeta) schemeMeta.content = next;
      try {
        window.localStorage.setItem(THEME_KEY, next);
      } catch (e) {
        // Storage unavailable
      }
      sync();
    });
  }
})();
