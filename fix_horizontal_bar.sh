#!/bin/sh
TARGET="$HOME/jokoshot-web/index.html"
[ -f "$TARGET" ] || { echo "index.html tidak ditemukan"; exit 1; }

python3 - "$TARGET" <<'PY'
import sys

path = sys.argv[1]
with open(path, "r", encoding="utf-8", errors="ignore") as f:
    html = f.read()

css_patch = """
<style id="jokoshot-hor-spec-style">
  .spec-track {
    position: relative !important;
    height: 18px !important;
    padding: 3px !important;
    border-radius: 999px !important;
    background: #060b16 !important;
    border: 1px solid rgba(148, 163, 184, 0.28) !important;
    display: flex !important;
    align-items: stretch !important;
    gap: 0 !important;
    overflow: hidden !important;
  }
  .js-h-fill {
    position: relative !important;
    height: 100% !important;
    width: 50% !important;
    border-radius: 999px !important;
    overflow: hidden !important;
    transition: width 0.25s ease, background 0.25s ease, box-shadow 0.25s ease !important;
  }
  .js-h-fill.ok {
    background: linear-gradient(90deg, #15803d, #22c55e, #4ade80) !important;
    box-shadow: 0 0 12px rgba(34, 197, 94, 0.55) !important;
  }
  .js-h-fill.warn {
    background: linear-gradient(90deg, #b45309, #eab308, #facc15) !important;
    box-shadow: 0 0 12px rgba(234, 179, 8, 0.55) !important;
  }
  .js-h-fill.bad {
    background: linear-gradient(90deg, #b91c1c, #ef4444, #f87171) !important;
    box-shadow: 0 0 12px rgba(239, 68, 68, 0.65) !important;
  }
  .js-h-beam {
    position: absolute !important;
    top: 0 !important;
    bottom: 0 !important;
    width: 38% !important;
    left: -38% !important;
    background: linear-gradient(90deg, transparent, rgba(255, 255, 255, 0.55), transparent) !important;
    pointer-events: none !important;
  }
</style>
"""

js_patch = """
<script id="jokoshot-hor-spec-script">
(function() {
  var mapIds = {
    trackConnType: { valId: "valConnType", pct: 75, lvl: "ok" },
    trackSpeed:    { valId: "valSpeed",    pct: 25, lvl: "bad" },
    trackDns:      { valId: "valDns",      pct: 85, lvl: "ok" },
    trackLoc:      { valId: "valLoc",      pct: 55, lvl: "warn" },
    trackSys:      { valId: "valSys",      pct: 70, lvl: "ok" }
  };

  var bars = {};
  Object.keys(mapIds).forEach(function(trackId) {
    var tr = document.getElementById(trackId);
    if (!tr) return;
    tr.innerHTML = "";
    var fill = document.createElement("div");
    fill.className = "js-h-fill " + mapIds[trackId].lvl;
    fill.style.width = mapIds[trackId].pct + "%";
    var beam = document.createElement("div");
    beam.className = "js-h-beam";
    fill.appendChild(beam);
    tr.appendChild(fill);
    bars[trackId] = { fill: fill, beam: beam, cfg: mapIds[trackId] };
  });

  function syncFromDom() {
    Object.keys(bars).forEach(function(trackId) {
      var item = bars[trackId];
      var valEl = document.getElementById(item.cfg.valId);
      var txt = (valEl && valEl.textContent ? valEl.textContent : "").toUpperCase();

      var lvl = "ok";
      var pct = 80;

      if (txt.indexOf("OFFLINE") !== -1 || txt.indexOf("TERPUTUS") !== -1 || txt.indexOf("GAGAL") !== -1 || txt.indexOf("DROP") !== -1 || txt.indexOf("DITOLAK") !== -1 || txt.indexOf("BELUM AKTIF") !== -1) {
        lvl = "bad";
        pct = 20;
      } else if (trackId === "trackSpeed") {
        var m = txt.match(/([0-9]+(?:\\.[0-9]+)?)\\s*MBPS/);
        if (m) {
          var mbps = parseFloat(m[1]);
          if (mbps < 0.5) { lvl = "bad"; pct = 22; }
          else if (mbps < 3.0) { lvl = "warn"; pct = 56; }
          else { lvl = "ok"; pct = 90; }
        } else {
          lvl = "warn";
          pct = 45;
        }
      } else if (trackId === "trackDns") {
        var dm = txt.match(/([0-9]+)\\s*MS/);
        if (dm) {
          var ms = parseInt(dm[1], 10);
          if (ms > 700) { lvl = "bad"; pct = 25; }
          else if (ms > 250) { lvl = "warn"; pct = 58; }
          else { lvl = "ok"; pct = 90; }
        }
      } else if (trackId === "trackLoc") {
        if (txt.indexOf(",") !== -1 && txt.indexOf("ZONA") === -1) {
          lvl = "ok";
          pct = 90;
        } else {
          lvl = "warn";
          pct = 52;
        }
      } else if (trackId === "trackSys") {
        var bm = txt.match(/BAT\\s*([0-9]+)%/);
        if (bm) {
          var b = parseInt(bm[1], 10);
          pct = Math.max(10, Math.min(100, b));
          lvl = b <= 20 ? "bad" : (b <= 45 ? "warn" : "ok");
        }
      }

      item.fill.className = "js-h-fill " + lvl;
      item.fill.style.width = pct + "%";
    });
  }

  var startTs = performance.now();
  function animateHorizontal(now) {
    var elapsed = (now - startTs) / 1000;
    Object.keys(bars).forEach(function(trackId, idx) {
      var item = bars[trackId];
      var pos = ((elapsed * 58 + idx * 35) % 176) - 38;
      item.beam.style.left = pos + "%";
    });
    requestAnimationFrame(animateHorizontal);
  }

  syncFromDom();
  setInterval(syncFromDom, 900);
  requestAnimationFrame(animateHorizontal);
})();
</script>
"""

if "jokoshot-hor-spec-style" not in html and "</head>" in html:
    html = html.replace("</head>", css_patch + "\n</head>", 1)

if "jokoshot-hor-spec-script" not in html and "</body>" in html:
    html = html.replace("</body>", js_patch + "\n</body>", 1)

with open(path, "w", encoding="utf-8") as f:
    f.write(html)
print("OK: Bar spektrum horizontal rata & menyapu terpasang.")
PY

surge . jokoshot.my.id
