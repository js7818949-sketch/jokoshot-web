#!/bin/sh
TARGET="$HOME/jokoshot-web/index.html"
[ -f "$TARGET" ] || { echo "index.html tidak ditemukan"; exit 1; }

node -e '
const fs = require("fs");
const file = process.argv[1];
let html = fs.readFileSync(file, "utf8");

html = html.replace(/<style id="js-ai-rev-obs-css">[\s\S]*?<\/style>/g, "");
html = html.replace(/<script id="js-ai-rev-obs-js">[\s\S]*?<\/script>/g, "");

const css = `
<style id="js-ai-rev-obs-css">
  .spec-track {
    position: relative !important;
    height: 18px !important;
    padding: 3px !important;
    border-radius: 999px !important;
    background: #040812 !important;
    border: 1px solid rgba(56, 189, 248, 0.4) !important;
    overflow: hidden !important;
    display: block !important;
  }
  .js-ai-bar {
    position: relative !important;
    height: 100% !important;
    min-height: 100% !important;
    max-height: 100% !important;
    border-radius: 999px !important;
    overflow: hidden !important;
    transition: width 0.25s ease, box-shadow 0.25s ease !important;
  }
  .js-ai-bar.ok {
    background: linear-gradient(270deg, #4ade80 0%, #22c55e 50%, #059669 100%) !important;
    box-shadow: 0 0 12px rgba(34, 197, 94, 0.65) !important;
  }
  .js-ai-bar.warn {
    background: linear-gradient(270deg, #fef08a 0%, #eab308 50%, #b45309 100%) !important;
    box-shadow: 0 0 12px rgba(234, 179, 8, 0.65) !important;
  }
  .js-ai-bar.bad {
    background: linear-gradient(270deg, #fca5a5 0%, #ef4444 50%, #991b1b 100%) !important;
    box-shadow: 0 0 12px rgba(239, 68, 68, 0.72) !important;
  }
  .js-ai-rev-grid {
    position: absolute !important;
    inset: 0 !important;
    background-image: repeating-linear-gradient(
      -70deg,
      rgba(255, 255, 255, 0) 0px,
      rgba(255, 255, 255, 0.18) 3px,
      rgba(255, 255, 255, 0) 9px
    ) !important;
    pointer-events: none !important;
  }
  .js-ai-rev-pulse {
    position: absolute !important;
    top: 0 !important;
    bottom: 0 !important;
    width: 46% !important;
    right: -46% !important;
    background: linear-gradient(
      270deg,
      rgba(255, 255, 255, 0) 0%,
      rgba(240, 249, 255, 0.62) 50%,
      rgba(255, 255, 255, 0) 100%
    ) !important;
    pointer-events: none !important;
    will-change: right !important;
  }
</style>
`;

const js = `
<script id="js-ai-rev-obs-js">
(function() {
  var items = [
    { track: "trackConnType", val: "valConnType", net: true,  offPct: 14, onPct: 100, lvl: "ok" },
    { track: "trackSpeed",    val: "valSpeed",    net: true,  offPct: 12, onPct: 100, lvl: "ok" },
    { track: "trackDns",      val: "valDns",      net: true,  offPct: 16, onPct: 100, lvl: "ok" },
    { track: "trackLoc",      val: "valLoc",      net: false, offPct: 50, onPct: 88,  lvl: "warn" },
    { track: "trackSys",      val: "valSys",      net: false, offPct: 20, onPct: 75,  lvl: "ok" }
  ];

  var states = {};

  function buildBar(tr, cfg) {
    tr.innerHTML = "";
    var bar = document.createElement("div");
    bar.className = "js-ai-bar " + cfg.lvl;
    bar.style.width = cfg.onPct + "%";

    var grid = document.createElement("div");
    grid.className = "js-ai-rev-grid";

    var pulse = document.createElement("div");
    pulse.className = "js-ai-rev-pulse";

    bar.appendChild(grid);
    bar.appendChild(pulse);
    tr.appendChild(bar);
    states[cfg.track] = { tr: tr, cfg: cfg, bar: bar, pulse: pulse };
  }

  items.forEach(function(cfg) {
    var tr = document.getElementById(cfg.track);
    if (!tr) return;
    buildBar(tr, cfg);
    var mo = new MutationObserver(function() {
      if (!tr.querySelector(".js-ai-bar")) {
        buildBar(tr, cfg);
      }
    });
    mo.observe(tr, { childList: true });
  });

  function evalState(cfg) {
    var online = Boolean(navigator.onLine);
    var el = document.getElementById(cfg.val);
    var txt = (el && el.textContent ? el.textContent : "").toUpperCase();

    if (cfg.net && !online) {
      return { pct: cfg.offPct, lvl: "bad", spd: 36 };
    }
    if (cfg.track === "trackConnType") {
      if (txt.indexOf("OFFLINE") !== -1 || txt.indexOf("TERPUTUS") !== -1 || txt.indexOf("SLOW-2G") !== -1 || txt.indexOf("2G") !== -1) {
        return { pct: 22, lvl: "bad", spd: 48 };
      }
      if (txt.indexOf("3G") !== -1) return { pct: 62, lvl: "warn", spd: 70 };
      return { pct: 100, lvl: "ok", spd: 98 };
    }
    if (cfg.track === "trackSpeed") {
      var m = txt.match(/([0-9]+(?:\.[0-9]+)?)\s*MBPS/);
      if (txt.indexOf("0 MBPS") !== -1 || txt.indexOf("GAGAL") !== -1 || txt.indexOf("DROP") !== -1) {
        return { pct: 16, lvl: "bad", spd: 42 };
      }
      if (m) {
        var mb = parseFloat(m[1]);
        if (mb < 0.5) return { pct: 28, lvl: "bad", spd: 54 };
        if (mb < 3.0) return { pct: 68, lvl: "warn", spd: 74 };
        return { pct: 100, lvl: "ok", spd: 102 };
      }
      return { pct: 100, lvl: "ok", spd: 94 };
    }
    if (cfg.track === "trackDns") {
      var dm = txt.match(/([0-9]+)\s*MS/);
      if (txt.indexOf("GAGAL") !== -1) return { pct: 18, lvl: "bad", spd: 42 };
      if (dm) {
        var ms = parseInt(dm[1], 10);
        if (ms > 700) return { pct: 28, lvl: "bad", spd: 54 };
        if (ms > 250) return { pct: 65, lvl: "warn", spd: 74 };
        return { pct: 100, lvl: "ok", spd: 98 };
      }
      return { pct: 100, lvl: "ok", spd: 94 };
    }
    if (cfg.track === "trackLoc") {
      if (txt.indexOf(",") !== -1 && txt.indexOf("ZONA") === -1) return { pct: 95, lvl: "ok", spd: 80 };
      if (txt.indexOf("DITOLAK") !== -1 || txt.indexOf("BELUM AKTIF") !== -1 || txt.indexOf("TIMED OUT") !== -1) {
        return { pct: 26, lvl: "bad", spd: 48 };
      }
      return { pct: 56, lvl: "warn", spd: 64 };
    }
    if (cfg.track === "trackSys") {
      var bm = txt.match(/BAT\s*([0-9]+)%/);
      if (bm) {
        var b = parseInt(bm[1], 10);
        return { pct: Math.max(10, Math.min(100, b)), lvl: b <= 15 ? "bad" : (b <= 40 ? "warn" : "ok"), spd: 76 };
      }
      return { pct: 75, lvl: "ok", spd: 76 };
    }
    return { pct: 80, lvl: "ok", spd: 76 };
  }

  var t0 = performance.now();
  function runAnim(now) {
    var sec = (now - t0) / 1000;
    var idx = 0;
    Object.keys(states).forEach(function(k) {
      var s = states[k];
      if (!s.tr.querySelector(".js-ai-bar")) buildBar(s.tr, s.cfg);
      var st = evalState(s.cfg);
      s.bar.className = "js-ai-bar " + st.lvl;
      s.bar.style.width = st.pct + "%";
      var rightVal = ((sec * st.spd + idx * 35) % 146) - 46;
      s.pulse.style.right = rightVal + "%";
      idx++;
    });
    requestAnimationFrame(runAnim);
  }

  requestAnimationFrame(runAnim);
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
console.log("OK: AI-REV-OBS terpasang.");
' "$TARGET"

grep -n "js-ai-rev-obs" index.html && surge . jokoshot.my.id
