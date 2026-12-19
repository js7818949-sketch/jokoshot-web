#!/bin/sh
TARGET="$HOME/jokoshot-web/index.html"
[ -f "$TARGET" ] || { echo "index.html tidak ditemukan"; exit 1; }

python3 - "$TARGET" <<'PY'
import sys, re

path = sys.argv[1]
with open(path, "r", encoding="utf-8", errors="ignore") as f:
    html = f.read()

# Hapus semua blok css/js spektrum sebelumnya agar tidak bentrok
for tag in [
    r'<style id="jokoshot-hor-spec-style">[\s\S]*?</style>',
    r'<script id="jokoshot-hor-spec-script">[\s\S]*?</script>',
    r'<style id="force-hor-spec">[\s\S]*?</style>',
    r'<script id="force-hor-js">[\s\S]*?</script>',
    r'<style id="hor-flat-bar-css">[\s\S]*?</style>',
    r'<script id="hor-flat-bar-js">[\s\S]*?</script>',
]:
    html = re.sub(tag, "", html)

# Matikan loop lama yang mengubah style.height segmen
html = re.sub(r'\.style\.height\s*=\s*[^;]+;', '/* height dikunci horizontal */', html)
html = re.sub(r'\.style\.setProperty\(\s*["\']height["\'][^)]+\);', '/* height dikunci horizontal */', html)

hor_css = """
<style id="js-flat-horizontal-css">
  .spec-track {
    position: relative !important;
    height: 16px !important;
    padding: 3px !important;
    border-radius: 999px !important;
    background: #050914 !important;
    border: 1px solid rgba(148, 163, 184, 0.35) !important;
    overflow: hidden !important;
    display: block !important;
  }
  .js-flat-fill {
    position: relative !important;
    height: 100% !important;
    width: 60% !important;
    border-radius: 999px !important;
    overflow: hidden !important;
    transition: width 0.3s ease, background 0.25s ease, box-shadow 0.25s ease !important;
  }
  .js-flat-fill.ok {
    background: linear-gradient(90deg, #15803d, #22c55e, #4ade80) !important;
    box-shadow: 0 0 10px rgba(34, 197, 94, 0.6) !important;
  }
  .js-flat-fill.warn {
    background: linear-gradient(90deg, #b45309, #eab308, #facc15) !important;
    box-shadow: 0 0 10px rgba(234, 179, 8, 0.6) !important;
  }
  .js-flat-fill.bad {
    background: linear-gradient(90deg, #b91c1c, #ef4444, #f87171) !important;
    box-shadow: 0 0 10px rgba(239, 68, 68, 0.65) !important;
  }
  .js-flat-sweep {
    position: absolute !important;
    top: 0 !important;
    bottom: 0 !important;
    width: 36% !important;
    left: -36% !important;
    background: linear-gradient(90deg, transparent, rgba(255, 255, 255, 0.55), transparent) !important;
    pointer-events: none !important;
  }
</style>
"""

hor_js = """
<script id="js-flat-horizontal-js">
(function() {
  var pairs = [
    { track: "trackConnType", val: "valConnType", pct: 78, lvl: "ok" },
    { track: "trackSpeed",    val: "valSpeed",    pct: 22, lvl: "bad" },
    { track: "trackDns",      val: "valDns",      pct: 85, lvl: "ok" },
    { track: "trackLoc",      val: "valLoc",      pct: 55, lvl: "warn" },
    { track: "trackSys",      val: "valSys",      pct: 75, lvl: "ok" }
  ];

  var nodes = [];
  pairs.forEach(function(p) {
    var tr = document.getElementById(p.track);
    if (!tr) return;
    tr.innerHTML = "";
    var fill = document.createElement("div");
    fill.className = "js-flat-fill " + p.lvl;
    fill.style.width = p.pct + "%";
    var sweep = document.createElement("div");
    sweep.className = "js-flat-sweep";
    fill.appendChild(sweep);
    tr.appendChild(fill);
    nodes.push({ p: p, fill: fill, sweep: sweep });
  });

  function syncBar() {
    nodes.forEach(function(n) {
      var el = document.getElementById(n.p.val);
      var t = (el && el.textContent ? el.textContent : "").toUpperCase();
      var lvl = n.p.lvl;
      var pct = n.p.pct;

      if (t.indexOf("OFFLINE") !== -1 || t.indexOf("TERPUTUS") !== -1 || t.indexOf("GAGAL") !== -1 || t.indexOf("DROP") !== -1 || t.indexOf("DITOLAK") !== -1) {
        lvl = "bad"; pct = 20;
      } else if (n.p.track === "trackSpeed") {
        var m = t.match(/([0-9]+(?:\\.[0-9]+)?)\\s*MBPS/);
        if (m) {
          var mb = parseFloat(m[1]);
          if (mb < 0.5) { lvl = "bad"; pct = 22; }
          else if (mb < 3.0) { lvl = "warn"; pct = 55; }
          else { lvl = "ok"; pct = 90; }
        }
      } else if (n.p.track === "trackDns") {
        var dm = t.match(/([0-9]+)\\s*MS/);
        if (dm) {
          var ms = parseInt(dm[1], 10);
          if (ms > 700) { lvl = "bad"; pct = 25; }
          else if (ms > 250) { lvl = "warn"; pct = 58; }
          else { lvl = "ok"; pct = 90; }
        }
      } else if (n.p.track === "trackLoc") {
        if (t.indexOf(",") !== -1 && t.indexOf("ZONA") === -1) {
          lvl = "ok"; pct = 90;
        } else {
          lvl = "warn"; pct = 52;
        }
      } else if (n.p.track === "trackSys") {
        var bm = t.match(/BAT\\s*([0-9]+)%/);
        if (bm) {
          var b = parseInt(bm[1], 10);
          pct = Math.max(10, Math.min(100, b));
          lvl = b <= 20 ? "bad" : (b <= 45 ? "warn" : "ok");
        }
      }

      n.fill.className = "js-flat-fill " + lvl;
      n.fill.style.width = pct + "%";
    });
  }

  var t0 = performance.now();
  function step(now) {
    var sec = (now - t0) / 1000;
    nodes.forEach(function(n, i) {
      var leftPct = ((sec * 55 + i * 32) % 172) - 36;
      n.sweep.style.left = leftPct + "%";
    });
    requestAnimationFrame(step);
  }

  syncBar();
  setInterval(syncBar, 800);
  requestAnimationFrame(step);
})();
</script>
"""

html = re.sub(r'<style id="js-flat-horizontal-css">[\s\S]*?</style>', "", html)
html = re.sub(r'<script id="js-flat-horizontal-js">[\s\S]*?</script>', "", html)

if "</head>" in html:
    html = html.replace("</head>", hor_css + "\n</head>", 1)
if "</body>" in html:
    html = html.replace("</body>", hor_js + "\n</body>", 1)

with open(path, "w", encoding="utf-8") as f:
    f.write(html)
print("OK: Bar horizontal rata terpasang.")
PY

surge . jokoshot.my.id
