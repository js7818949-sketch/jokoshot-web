#!/bin/sh
TARGET="$HOME/jokoshot-web/index.html"
[ -f "$TARGET" ] || { echo "index.html tidak ditemukan"; exit 1; }

python3 - "$TARGET" <<'PY'
import sys

path = sys.argv[1]
with open(path, "r", encoding="utf-8", errors="ignore") as f:
    html = f.read()

target_str = '<div class="spec-track" id="trackLoc"></div>'
extra_ui = """<div class="spec-track" id="trackLoc"></div>
          <div id="locActionRow" style="display:flex;gap:8px;flex-wrap:wrap;margin-top:8px;">
            <a id="openMapPosLink" href="https://www.google.com/maps?q=-6.93326,106.92935" target="_blank" rel="noopener noreferrer" class="r-btn primary" style="display:inline-flex;align-items:center;text-decoration:none;">Buka Posisi di Peta</a>
          </div>"""

if target_str in html and 'id="openMapPosLink"' not in html:
    html = html.replace(target_str, extra_ui, 1)

hook_js = """
(function(){
  var linkEl = document.getElementById("openMapPosLink");
  var valEl = document.getElementById("valLoc");
  var descEl = document.getElementById("descLoc");
  var btnGps = document.getElementById("reqLocBtn");
  function syncMapUrlFromText(){
    if (!linkEl || !valEl) return;
    var txt = (valEl.textContent || "").trim();
    var m = txt.match(/^(-?\\d+\\.\\d+)\\s*,\\s*(-?\\d+\\.\\d+)$/);
    if (m) {
      linkEl.href = "https://www.google.com/maps?q=" + m[1] + "," + m[2];
    }
  }
  if (btnGps && navigator.geolocation) {
    btnGps.addEventListener("click", function() {
      navigator.geolocation.getCurrentPosition(function(pos) {
        var lat = pos.coords.latitude.toFixed(6);
        var lon = pos.coords.longitude.toFixed(6);
        var acc = Math.round(pos.coords.accuracy || 0);
        if (valEl) valEl.textContent = lat + ", " + lon;
        if (descEl) descEl.textContent = "Akurasi ±" + acc + " m • Posisi GPS siap dibuka";
        if (linkEl) linkEl.href = "https://www.google.com/maps?q=" + lat + "," + lon;
        if (typeof setSpec === "function") setSpec("loc", acc <= 50 ? 96 : 68, acc <= 50 ? "ok" : "warn");
      }, function() {}, { enableHighAccuracy: true, timeout: 10000, maximumAge: 0 });
    });
  }
  setInterval(syncMapUrlFromText, 800);
})();
"""

if "openMapPosLink" in html and "syncMapUrlFromText" not in html and "</body>" in html:
    html = html.replace("</body>", "<script>\n" + hook_js + "\n</script>\n</body>", 1)

with open(path, "w", encoding="utf-8") as f:
    f.write(html)
print("OK: Tombol Buka Posisi di Peta ditambahkan.")
PY

surge . jokoshot.my.id
