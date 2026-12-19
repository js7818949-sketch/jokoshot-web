#!/bin/sh
TARGET="$HOME/jokoshot-web/index.html"
[ -f "$TARGET" ] || { echo "index.html tidak ditemukan"; exit 1; }

python3 - "$TARGET" <<'PY'
import sys, re

path = sys.argv[1]
with open(path, "r", encoding="utf-8", errors="ignore") as f:
    html = f.read()

# Paksa semua segmen spektrum rata secara vertikal dan menyala horizontal
override_css = """
<style id="force-hor-spec">
  .spec-track {
    height: 18px !important;
    padding: 3px 5px !important;
    border-radius: 999px !important;
    background: #050914 !important;
    border: 1px solid rgba(148, 163, 184, 0.3) !important;
    display: flex !important;
    align-items: stretch !important;
    gap: 2px !important;
    overflow: hidden !important;
  }
  .led-seg {
    flex: 1 1 0 !important;
    height: 100% !important;
    min-height: 100% !important;
    max-height: 100% !important;
    border-radius: 2px !important;
  }
  .led-seg.ok { background: #22c55e !important; box-shadow: 0 0 6px rgba(34,197,94,0.6) !important; }
  .led-seg.warn { background: #eab308 !important; box-shadow: 0 0 6px rgba(234,179,8,0.6) !important; }
  .led-seg.bad { background: #ef4444 !important; box-shadow: 0 0 7px rgba(239,68,68,0.7) !important; }
  .led-seg.dim { background: rgba(148,163,184,0.2) !important; box-shadow: none !important; opacity: 1 !important; }
</style>
"""

override_js = """
<script id="force-hor-js">
(function() {
  // Bersihkan service worker lama agar tidak menahan cache versi lama
  if ("serviceWorker" in navigator) {
    navigator.serviceWorker.getRegistrations().then(function(regs) {
      regs.forEach(function(r) { r.unregister(); });
    }).catch(function() {});
  }
  if (window.caches && caches.keys) {
    caches.keys().then(function(keys) {
      keys.forEach(function(k) { caches.delete(k); });
    }).catch(function() {});
  }

  var mapSpec = [
    { track: "trackConnType", val: "valConnType", defPct: 75, defLvl: "ok" },
    { track: "trackSpeed",    val: "valSpeed",    defPct: 24, defLvl: "bad" },
    { track: "trackDns",      val: "valDns",      defPct: 85, defLvl: "ok" },
    { track: "trackLoc",      val: "valLoc",      defPct: 55, defLvl: "warn" },
    { track: "trackSys",      val: "valSys",      defPct: 75, defLvl: "ok" }
  ];

  var rows = [];
  mapSpec.forEach(function(cfg) {
    var tr = document.getElementById(cfg.track);
    if (!tr) return;
    tr.innerHTML = "";
    var segs = [];
    for (var i = 0; i < 24; i++) {
      var d = document.createElement("div");
      d.className = "led-seg dim";
      d.style.height = "100%";
      tr.appendChild(d);
      segs.push(d);
    }
    rows.push({ cfg: cfg, segs: segs, pct: cfg.defPct, lvl: cfg.defLvl });
  });

  function updateLevels() {
    rows.forEach(function(r) {
      var vEl = document.getElementById(r.cfg.val);
      var txt = (vEl && vEl.textContent ? vEl.textContent : "").toUpperCase();
      var lvl = r.cfg.defLvl;
      var pct = r.cfg.defPct;

      if (txt.indexOf("OFFLINE") !== -1 || txt.indexOf("TERPUTUS") !== -1 || txt.indexOf("GAGAL") !== -1 || txt.indexOf("DROP") !== -1 || txt.indexOf("DITOLAK") !== -1 || txt.indexOf("BELUM AKTIF") !== -1) {
        lvl = "bad"; pct = 20;
      } else if (r.cfg.track === "trackSpeed") {
        var m = txt.match(/([0-9]+(?:\\.[0-9]+)?)\\s*MBPS/);
        if (m) {
          var mbps = parseFloat(m[1]);
          if (mbps < 0.5) { lvl = "bad"; pct = 24; }
          else if (mbps < 3.0) { lvl = "warn"; pct = 56; }
          else { lvl = "ok"; pct = 90; }
        }
      } else if (r.cfg.track === "trackDns") {
        var dm = txt.match(/([0-9]+)\\s*MS/);
        if (dm) {
          var ms = parseInt(dm[1], 10);
          if (ms > 700) { lvl = "bad"; pct = 25; }
          else if (ms > 250) { lvl = "warn"; pct = 58; }
          else { lvl = "ok"; pct = 90; }
        }
      } else if (r.cfg.track === "trackLoc") {
        if (txt.indexOf(",") !== -1 && txt.indexOf("ZONA") === -1) {
          lvl = "ok"; pct = 90;
        } else {
          lvl = "warn"; pct = 55;
        }
      } else if (r.cfg.track === "trackSys") {
        var bm = txt.match(/BAT\\s*([0-9]+)%/);
        if (bm) {
          var b = parseInt(bm[1], 10);
          pct = Math.max(10, Math.min(100, b));
          lvl = b <= 20 ? "bad" : (b <= 45 ? "warn" : "ok");
        }
      }
      r.pct = pct;
      r.lvl = lvl;
    });
  }

  var t0 = performance.now();
  function loop(now) {
    var sec = (now - t0) / 1000;
    rows.forEach(function(r, idx) {
      var lit = Math.max(2, Math.round((r.pct / 100) * r.segs.length));
      var head = (sec * 18 + idx * 5) % (lit + 6);
      for (var i = 0; i < r.segs.length; i++) {
        var el = r.segs[i];
        el.style.height = "100%";
        if (i < lit) {
          var dist = head - i;
          var bright = (dist >= 0 && dist < 4) ? "1.35" : "0.85";
          var op = (dist >= 0 && dist < 4) ? "1" : "0.72";
          el.className = "led-seg " + r.lvl;
          el.style.opacity = op;
          el.style.filter = "brightness(" + bright + ")";
        } else {
          el.className = "led-seg dim";
          el.style.opacity = "1";
          el.style.filter = "none";
        }
      }
    });
    requestAnimationFrame(loop);
  }

  updateLevels();
  setInterval(updateLevels, 800);
  requestAnimationFrame(loop);
})();
</script>
"""

html = re.sub(r'<style id="force-hor-spec">[\s\S]*?</style>', '', html)
html = re.sub(r'<script id="force-hor-js">[\s\S]*?</script>', '', html)

if "</head>" in html:
    html = html.replace("</head>", override_css + "\n</head>", 1)
if "</body>" in html:
    html = html.replace("</body>", override_js + "\n</body>", 1)

with open(path, "w", encoding="utf-8") as f:
    f.write(html)
print("OK: Spektrum horizontal rata dipaksa aktif.")
PY

surge . jokoshot.my.id
