#!/bin/sh
TARGET="$HOME/jokoshot-web/index.html"
[ -f "$TARGET" ] || { echo "index.html tidak ditemukan"; exit 1; }

node -e '
const fs = require("fs");
const file = process.argv[1];
let html = fs.readFileSync(file, "utf8");

html = html.replace(/<style id="js-keep-moving-css">[\s\S]*?<\/style>/g, "");
html = html.replace(/<script id="js-keep-moving-js">[\s\S]*?<\/script>/g, "");
html = html.replace(/<style id="js-ai-rev-css">[\s\S]*?<\/style>/g, "");
html = html.replace(/<script id="js-ai-rev-js">[\s\S]*?<\/script>/g, "");

const css = `
<style id="js-ai-rev-css">
  .spec-track {
    position: relative !important;
    height: 18px !important;
    padding: 3px !important;
    border-radius: 999px !important;
    background: #040812 !important;
    border: 1px solid rgba(56, 189, 248, 0.35) !important;
    overflow: hidden !important;
    display: block !important;
  }
  .js-ai-fill {
    position: relative !important;
    height: 100% !important;
    min-height: 100% !important;
    max-height: 100% !important;
    border-radius: 999px !important;
    overflow: hidden !important;
    transition: width 0.28s ease, box-shadow 0.25s ease !important;
  }
  .js-ai-fill.ok {
    background: linear-gradient(270deg, #4ade80 0%, #22c55e 45%, #059669 100%) !important;
    box-shadow: 0 0 12px rgba(34, 197, 94, 0.65) !important;
  }
  .js-ai-fill.warn {
    background: linear-gradient(270deg, #fef08a 0%, #eab308 45%, #b45309 100%) !important;
    box-shadow: 0 0 12px rgba(234, 179, 8, 0.65) !important;
  }
  .js-ai-fill.bad {
    background: linear-gradient(270deg, #fca5a5 0%, #ef4444 45%, #991b1b 100%) !important;
    box-shadow: 0 0 12px rgba(239, 68, 68, 0.72) !important;
  }
  .js-ai-wave-rev {
    position: absolute !important;
    top: 0 !important;
    bottom: 0 !important;
    width: 48% !important;
    right: -48% !important;
    background: linear-gradient(
      270deg,
      rgba(255, 255, 255, 0) 0%,
      rgba(224, 242, 254, 0.55) 50%,
      rgba(255, 255, 255, 0) 100%
    ) !important;
    pointer-events: none !important;
    will-change: right, opacity !important;
  }
  .js-ai-ticks-rev {
    position: absolute !important;
    inset: 0 !important;
    background-image: repeating-linear-gradient(
      -75deg,
      rgba(255, 255, 255, 0) 0px,
      rgba(255, 255, 255, 0.16) 3px,
      rgba(255, 255, 255, 0) 8px
    ) !important;
    pointer-events: none !important;
  }
</style>
`;

const js = `
<script id="js-ai-rev-js">
(function() {
  var cfgList = [
    { track: "trackConnType", val: "valConnType", isNet: true,  offPct: 14, onPct: 100, lvl: "ok" },
    { track: "trackSpeed",    val: "valSpeed",    isNet: true,  offPct: 12, onPct: 100, lvl: "ok" },
    { track: "trackDns",      val: "valDns",      isNet: true,  offPct: 16, onPct: 100, lvl: "ok" },
    { track: "trackLoc",      val: "valLoc",      isNet: false, offPct: 50, onPct: 88,  lvl: "warn" },
    { track: "trackSys",      val: "valSys",      isNet: false, offPct: 20, onPct: 75,  lvl: "ok" }
  ];

  var nodes = [];
  cfgList.forEach(function(cfg, idx) {
    var tr = document.getElementById(cfg.track);
    if (!tr) return;
    tr.innerHTML = "";
    var fill = document.createElement("div");
    fill.className = "js-ai-fill " + cfg.lvl;
    fill.style.width = cfg.onPct + "%";

    var ticks = document.createElement("div");
    ticks.className = "js-ai-ticks-rev";

    var wave = document.createElement("div");
    wave.className = "js-ai-wave-rev";

    fill.appendChild(ticks);
    fill.appendChild(wave);
    tr.appendChild(fill);
    nodes.push({ cfg: cfg, fill: fill, wave: wave, idx: idx });
  });

  function computeAiState(n) {
    var isOnline = Boolean(navigator.onLine);
    var el = document.getElementById(n.cfg.val);
    var txt = (el && el.textContent ? el.textContent : "").toUpperCase();

    if (n.cfg.isNet && !isOnline) {
      return { pct: n.cfg.offPct, lvl: "bad", speed: 34, pulse: 0.72 };
    }

    if (n.cfg.track === "trackConnType") {
      if (txt.indexOf("OFFLINE") !== -1 || txt.indexOf("TERPUTUS") !== -1 || txt.indexOf("SLOW-2G") !== -1 || txt.indexOf("2G") !== -1) {
        return { pct: 22, lvl: "bad", speed: 46, pulse: 0.8 };
      }
      if (txt.indexOf("3G") !== -1) {
        return { pct: 62, lvl: "warn", speed: 68, pulse: 0.9 };
      }
      return { pct: 100, lvl: "ok", speed: 96, pulse: 1.0 };
    }

    if (n.cfg.track === "trackSpeed") {
      var m = txt.match(/([0-9]+(?:\.[0-9]+)?)\s*MBPS/);
      if (txt.indexOf("0 MBPS") !== -1 || txt.indexOf("GAGAL") !== -1 || txt.indexOf("DROP") !== -1) {
        return { pct: 16, lvl: "bad", speed: 40, pulse: 0.75 };
      }
      if (m) {
        var mb = parseFloat(m[1]);
        if (mb < 0.5) return { pct: 28, lvl: "bad", speed: 52, pulse: 0.82 };
        if (mb < 3.0) return { pct: 68, lvl: "warn", speed: 72, pulse: 0.92 };
        return { pct: 100, lvl: "ok", speed: 100, pulse: 1.0 };
      }
      return { pct: 100, lvl: "ok", speed: 92, pulse: 1.0 };
    }

    if (n.cfg.track === "trackDns") {
      var dm = txt.match(/([0-9]+)\s*MS/);
      if (txt.indexOf("GAGAL") !== -1) return { pct: 18, lvl: "bad", speed: 40, pulse: 0.75 };
      if (dm) {
        var ms = parseInt(dm[1], 10);
        if (ms > 700) return { pct: 28, lvl: "bad", speed: 52, pulse: 0.82 };
        if (ms > 250) return { pct: 65, lvl: "warn", speed: 72, pulse: 0.92 };
        return { pct: 100, lvl: "ok", speed: 96, pulse: 1.0 };
      }
      return { pct: 100, lvl: "ok", speed: 92, pulse: 1.0 };
    }

    if (n.cfg.track === "trackLoc") {
      if (txt.indexOf(",") !== -1 && txt.indexOf("ZONA") === -1) {
        return { pct: 95, lvl: "ok", speed: 78, pulse: 0.95 };
      }
      if (txt.indexOf("DITOLAK") !== -1 || txt.indexOf("BELUM AKTIF") !== -1 || txt.indexOf("TIMED OUT") !== -1) {
        return { pct: 26, lvl: "bad", speed: 45, pulse: 0.78 };
      }
      return { pct: 56, lvl: "warn", speed: 62, pulse: 0.86 };
    }

    if (n.cfg.track === "trackSys") {
      var bm = txt.match(/BAT\s*([0-9]+)%/);
      if (bm) {
        var b = parseInt(bm[1], 10);
        return {
          pct: Math.max(10, Math.min(100, b)),
          lvl: b <= 15 ? "bad" : (b <= 40 ? "warn" : "ok"),
          speed: 74,
          pulse: 0.9
        };
      }
      return { pct: 75, lvl: "ok", speed: 74, pulse: 0.9 };
    }

    return { pct: 80, lvl: "ok", speed: 75, pulse: 0.9 };
  }

  var t0 = performance.now();
  function tickAiReverse(now) {
    var sec = (now - t0) / 1000;
    nodes.forEach(function(n) {
      var st = computeAiState(n);
      var breath = 0.84 + 0.16 * Math.sin(sec * 3.6 + n.idx);
      n.fill.className = "js-ai-fill " + st.lvl;
      n.fill.style.width = st.pct + "%";
      n.fill.style.opacity = (st.pulse * breath).toFixed(2);

      // Bergerak mundur otomatis dari kanan (-48%) ke kiri (+100%)
      var rightPos = ((sec * st.speed + n.idx * 36) % 148) - 48;
      n.wave.style.right = rightPos + "%";
      n.wave.style.opacity = (0.55 + 0.45 * Math.sin(sec * 5 + n.idx)).toFixed(2);
    });
    requestAnimationFrame(tickAiReverse);
  }

  requestAnimationFrame(tickAiReverse);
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
console.log("OK: Spektrum berjalan mundur otomatis AI modern terpasang.");
' "$TARGET"

surge . jokoshot.my.id
