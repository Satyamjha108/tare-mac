(function () {
  try {
    var saved = window.localStorage.getItem("tare-color-scheme");
    if (saved === "light" || saved === "dark") {
      document.documentElement.dataset.theme = saved;
      var meta = document.querySelector('meta[name="color-scheme"]');
      if (meta) meta.content = saved;
    }
  } catch (e) {
    // Storage unavailable in restricted contexts
  }
})();
