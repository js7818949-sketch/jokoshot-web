#!/bin/sh
TARGET="$HOME/jokoshot-web/index.html"
[ -f "$TARGET" ] || { echo "index.html tidak ditemukan"; exit 1; }

node -e '
const fs = require("fs");
const file = process.argv[1];
let html = fs.readFileSync(file, "utf8");

html = html.replace(/<style id="js-keep-moving-css">[\s\S]*?<\/style>/g, "");
html = html.replace(/<script id="js-keep-moving-js">[\s\S]*?<\/script>/g, "");

const css = `
<style id="js-keep-moving-css">
  .spec-track {
    position: relative !important;
    height: 18px !important;
    padding: 3px !important;
    border-radius: 999px !important;
    background: #050914 !important;
    border: 1px solid rgba(148, 163, 184, 0.35) !important;
    overflow: hidden !important;
    display: block !important;
  }
  .js-move-fill {
    position: relative !important;
    height: 100% !important;
    min-height: 100% !important;
    max-height: 100% !important;
    border-radius: 999px !important;
    overflow: hidden !important;
    transition: width 0.25s ease, background 0.25s ease, box-shadow 0.25s ease !important;
  }
  .js-move-fill.ok {
    background: linear-gradient(90deg, #15803d, #22c55e, #4ade80) !important;
    box-shadow: 0 0 10px rgba(34, 197, 94, 0.6) !important;
  }
  .js-move-fill.warn {
    background: linear-gradient(90deg, #b45309, #eab308, #facc15) !important;
    box-shadow: 0 0 10px rgba(234, 179, 8, 0.6) !important;
  }
  .js-move-fill.bad {
    background: linear-gradient(90deg, #b91c1c, #ef4444, #f87171) !important;
    box-shadow: 0 0 11px rgba(239, 68, 68, 0.65) !important;
  }
  .js-move-runner {
    position: absolute !important;
    top: 0 !important;
    bottom: 0 !important;
    width: 44% !important;
    left: -44% !important;
    background: repeating-linear-gradient(
      90deg,
      rgba(255, 255, 255, 0) 0px,
      rgba(255, 255, 255, 0.42) 10px,
      rgba(255, 255, 255, 0) 20px
    ) !important;
    pointer-events: none !important;
    will-change: left !important;
  }
</style>
`;

const js = `
<script id="js-keep-moving-js">
(function() {
  var cfgList = [
    { track: "trackConnType", val: "valConnType", isNet: true,  offPct: 14, onPct: 100, lvl: "ok" },
    { track: "trackSpeed",    val: "valSpeed",    isNet: true,  offPct: 12, onPct: 100, lvl: "ok" },
    { track: "trackDns",      val: "valDns",      isNet: true,  offPct: 16, onPct: 100, lvl: "ok" },
    { track: "trackLoc",      val: "valLoc",      isNet: false, offPct: 50, onPct: 85,  lvl: "warn" },
    { track: "trackSys",      val: "valSys",      isNet: false, offPct: 20, onPct: 75,  lvl: "ok" }
  ];

  var nodes = [];
  cfgList.forEach(function(cfg, idx) {
    var tr = document.getElementById(cfg.track);
    if (!tr) return;
    tr.innerHTML = "";
    var fill = document.createElement("div");
    fill.className = "js-move-fill " + cfg.lvl;
    fill.style.width = cfg.onPct + "%";
    var runner = document.createElement("div");
    runner.className = "js-move-runner";
    fill.appendChild(runner);
    tr.appendChild(fill);
    nodes.push({ cfg: cfg, fill: fill, runner: runner, idx: idx });
  });

  function computeTarget(n) {
    var isOnline = Boolean(navigator.onLine);
    var el = document.getElementById(n.cfg.val);
    var txt = (el && el.textContent ? el.textContent : "").toUpperCase();

    if (n.cfg.isNet && !isOnline) {
      return { pct: n.cfg.offPct, lvl: "bad", speed: 32 };
    }

    if (n.cfg.track === "trackConnType") {
      if (txt.indexOf("OFFLINE") !== -1 || txt.indexOf("TERPUTUS") !== -1 || txt.indexOf("SLOW-2G") !== -1 || txt.indexOf("2G") !== -1) {
        return { pct: 22, lvl: "bad", speed: 45 };
      }
      if (txt.indexOf("3G") !== -1) {
        return { pct: 62, lvl: "warn", speed: 65 };
      }
      return { pct: 100, lvl: "ok", speed: 95 };
    }

    if (n.cfg.track === "trackSpeed") {
      var m = txt.match(/([0-9]+(?:\.[0-9]+)?)\s*MBPS/);
      if (txt.indexOf("0 MBPS") !== -1 || txt.indexOf("GAGAL") !== -1 || txt.indexOf("DROP") !== -1) {
        return { pct: 16, lvl: "bad", speed: 40 };
      }
      if (m) {
        var mb = parseFloat(m[1]);
        if (mb < 0.5) return { pct: 28, lvl: "bad", speed: 50 };
        if (mb < 3.0) return { pct: 68, lvl: "warn", speed: 70 };
        return { pct: 100, lvl: "ok", speed: 98 };
      }
      return { pct: 100, lvl: "ok", speed: 90 };
    }

    if (n.cfg.track === "trackDns") {
      var dm = txt.match(/([0-9]+)\s*MS/);
      if (txt.indexOf("GAGAL") !== -1) return { pct: 18, lvl: "bad", speed: 40 };
      if (dm) {
        var ms = parseInt(dm[1], 10);
        if (ms > 700) return { pct: 28, lvl: "bad", speed: 50 };
        if (ms > 250) return { pct: 65, lvl: "warn", speed: 70 };
        return { pct: 100, lvl: "ok", speed: 95 };
      }
      return { pct: 100, lvl: "ok", speed: 90 };
    }

    if (n.cfg.track === "trackLoc") {
      if (txt.indexOf(",") !== -1 && txt.indexOf("ZONA") === -1) {
        return { pct: 95, lvl: "ok", speed: 75 };
      }
      if (txt.indexOf("DITOLAK") !== -1 || txt.indexOf("BELUM AKTIF") !== -1 || txt.indexOf("TIMED OUT") !== -1) {
        return { pct: 26, lvl: "bad", speed: 45 };
      }
      return { pct: 56, lvl: "warn", speed: 60 };
    }

    if (n.cfg.track === "trackSys") {
      var bm = txt.match(/BAT\s*([0-9]+)%/);
      if (bm) {
        var b = parseInt(bm[1], 10);
        return {
          pct: Math.max(10, Math.min(100, b)),
          lvl: b <= 15 ? "bad" : (b <= 40 ? "warn" : "ok"),
          speed: 70
        };
      }
      return { pct: 75, lvl: "ok", speed: 70 };
    }

    return { pct: 80, lvl: "ok", speed: 75 };
  }

  var t0 = performance.now();
  function animateLoop(now) {
    var sec = (now - t0) / 1000;
    nodes.forEach(function(n) {
      var st = computeTarget(n);
      n.fill.className = "js-move-fill " + st.lvl;
      n.fill.style.width = st.pct + "%";
      var xPos = ((sec * st.speed + n.idx * 38) % 144) - 44;
      n.runner.style.left = xPos + "%";
    });
    requestAnimationFrame(animateLoop);
  }

  requestAnimationFrame(animateLoop);
})();
</script>
`;

if (/<\/head>/i.test(html)) {
  html = html.replace(/<\/head>/i, css + "\n</head>");
} else {
  html = css + "\n" + html;
}
if (/<\/body>/i.test(html)) {
  html = html.replace(/<\/body>/i, js + "\n</body>");
} else {
  html = html + "\n" + js;
}

fs.writeFileSync(file, html, "utf8");
console.log("OK: Indikator terus bergerak saat online maupun offline.");
' "$TARGET"

surge . jokoshot.my.id
