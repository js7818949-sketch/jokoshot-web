#!/bin/sh
TARGET="$HOME/jokoshot-web/index.html"
[ -f "$TARGET" ] || { echo "index.html tidak ditemukan"; exit 1; }

python3 - "$TARGET" <<'PY'
import sys, re

path = sys.argv[1]
with open(path, "r", encoding="utf-8", errors="ignore") as f:
    html = f.read()

# Hapus loop animasi lama tickLed agar tidak mengubah height segmen
html = re.sub(r'function tickLed\(now\)\s*\{[\s\S]*?requestAnimationFrame\(tickLed\);\s*\}', '', html)
html = re.sub(r'requestAnimationFrame\(tickLed\);', '', html)

# Hapus blok style/script spektrum lama yang sempat tersisip sebelumnya
html = re.sub(r'<style id="jokoshot-hor-spec-style">[\s\S]*?</style>', '', html)
html = re.sub(r'<script id="jokoshot-hor-spec-script">[\s\S]*?</script>', '', html)
html = re.sub(r'<style id="force-hor-spec">[\s\S]*?</style>', '', html)
html = re.sub(r'<script id="force-hor-js">[\s\S]*?</script>', '', html)
html = re.sub(r'<style id="hor-flat-bar-css">[\s\S]*?</style>', '', html)
html = re.sub(r'<script id="hor-flat-bar-js">[\s\S]*?</script>', '', html)

flat_css = """
<style id="hor-flat-bar-css">
  .spec-track {
    height: 18px !important;
    padding: 3px 5px !important;
    border-radius: 999px !important;
    background: #050914 !important;
    border: 1px solid rgba(148, 163, 184, 0.35) !important;
    display: flex !important;
    align-items: stretch !important;
    gap: 2px !important;
    overflow: hidden !important;
  }
  .spec-track > span,
  .spec-track > div,
  .led-seg {
    flex: 1 1 0 !important;
    height: 100% !important;
    min-height: 100% !important;
    max-height: 100% !important;
    border-radius: 2px !important;
  }
  .led-seg.ok { background: #22c55e !important; box-shadow: 0 0 6px rgba(34,197,94,0.65) !important; }
  .led-seg.warn { background: #eab308 !important; box-shadow: 0 0 6px rgba(234,179,8,0.65) !important; }
  .led-seg.bad { background: #ef4444 !important; box-shadow: 0 0 7px rgba(239,68,68,0.75) !important; }
  .led-seg.dim { background: rgba(148,163,184,0.2) !important; box-shadow: none !important; opacity: 1 !important; }
</style>
"""

flat_js = """
<script id="hor-flat-bar-js">
(function() {
  var ids = ["trackConnType", "trackSpeed", "trackDns", "trackLoc", "trackSys"];
  var rows = [];

  ids.forEach(function(id, idx) {
    var tr = document.getElementById(id);
    if (!tr) return;
    tr.innerHTML = "";
    var segs = [];
    for (var i = 0; i < 24; i++) {
      var s = document.createElement("span");
      s.className = "led-seg dim";
      s.style.setProperty("height", "100%", "important");
      tr.appendChild(s);
      segs.push(s);
    }
    rows.push({ id: id, segs: segs, idx: idx });
  });

  function readState(id) {
    var mapVal = {
      trackConnType: "valConnType",
      trackSpeed: "valSpeed",
      trackDns: "valDns",
      trackLoc: "valLoc",
      trackSys: "valSys"
    };
    var el = document.getElementById(mapVal[id]);
    var t = (el && el.textContent ? el.textContent : "").toUpperCase();

    if (t.indexOf("OFFLINE") !== -1 || t.indexOf("TERPUTUS") !== -1 || t.indexOf("GAGAL") !== -1 || t.indexOf("DROP") !== -1 || t.indexOf("DITOLAK") !== -1) {
      return { pct: 20, lvl: "bad" };
    }
    if (id === "trackSpeed") {
      var m = t.match(/([0-9]+(?:\\.[0-9]+)?)\\s*MBPS/);
      if (m) {
        var mb = parseFloat(m[1]);
        if (mb < 0.5) return { pct: 24, lvl: "bad" };
        if (mb < 3.0) return { pct: 56, lvl: "warn" };
        return { pct: 90, lvl: "ok" };
      }
      return { pct: 45, lvl: "warn" };
    }
    if (id === "trackDns") {
      var dm = t.match(/([0-9]+)\\s*MS/);
      if (dm) {
        var ms = parseInt(dm[1], 10);
        if (ms > 700) return { pct: 25, lvl: "bad" };
        if (ms > 250) return { pct: 58, lvl: "warn" };
        return { pct: 90, lvl: "ok" };
      }
    }
    if (id === "trackLoc") {
      return (t.indexOf(",") !== -1 && t.indexOf("ZONA") === -1) ? { pct: 90, lvl: "ok" } : { pct: 55, lvl: "warn" };
    }
    if (id === "trackSys") {
      var bm = t.match(/BAT\\s*([0-9]+)%/);
      if (bm) {
        var b = parseInt(bm[1], 10);
        return { pct: Math.max(10, Math.min(100, b)), lvl: b <= 20 ? "bad" : (b <= 45 ? "warn" : "ok") };
      }
    }
    return { pct: 80, lvl: "ok" };
  }

  var t0 = performance.now();
  function renderFlat(now) {
    var sec = (now - t0) / 1000;
    rows.forEach(function(r) {
      var st = readState(r.id);
      var lit = Math.max(2, Math.round((st.pct / 100) * r.segs.length));
      var head = (sec * 16 + r.idx * 4) % (lit + 5);
      for (var i = 0; i < r.segs.length; i++) {
        var el = r.segs[i];
        el.style.setProperty("height", "100%", "important");
        if (i < lit) {
          var d = head - i;
          var bright = (d >= 0 && d < 4);
          el.className = "led-seg " + st.lvl;
          el.style.opacity = bright ? "1" : "0.68";
          el.style.filter = bright ? "brightness(1.35)" : "brightness(0.85)";
        } else {
          el.className = "led-seg dim";
          el.style.opacity = "1";
          el.style.filter = "none";
        }
      }
    });
    requestAnimationFrame(renderFlat);
  }
  requestAnimationFrame(renderFlat);
})();
</script>
"""

if "</head>" in html:
    html = html.replace("</head>", flat_css + "\n</head>", 1)
if "</body>" in html:
    html = html.replace("</body>", flat_js + "\n</body>", 1)

with open(path, "w", encoding="utf-8") as f:
    f.write(html)
print("OK: Animasi vertikal lama dihapus & bar horizontal rata dipasang.")
PY

surge . jokoshot.my.id
