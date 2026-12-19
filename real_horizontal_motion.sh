#!/bin/sh
TARGET="$HOME/jokoshot-web/index.html"
[ -f "$TARGET" ] || { echo "index.html tidak ditemukan"; exit 1; }

node -e '
const fs = require("fs");
const file = process.argv[1];
let html = fs.readFileSync(file, "utf8");

html = html.replace(/<style id="js-real-hor-motion-css">[\s\S]*?<\/style>/g, "");
html = html.replace(/<script id="js-real-hor-motion-js">[\s\S]*?<\/script>/g, "");

const css = `
<style id="js-real-hor-motion-css">
  @keyframes jsHorFlow {
    0% { background-position: 0% 50%; }
    100% { background-position: 200% 50%; }
  }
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
  .js-flat-fill {
    height: 100% !important;
    min-height: 100% !important;
    max-height: 100% !important;
    border-radius: 999px !important;
    background-size: 200% 100% !important;
    animation: jsHorFlow 1.15s linear infinite !important;
    transition: width 0.25s ease, box-shadow 0.25s ease !important;
  }
  .js-flat-fill.ok {
    background-image: repeating-linear-gradient(
      90deg,
      #16a34a 0px,
      #22c55e 14px,
      #86efac 22px,
      #16a34a 32px
    ) !important;
    box-shadow: 0 0 10px rgba(34, 197, 94, 0.55) !important;
  }
  .js-flat-fill.warn {
    background-image: repeating-linear-gradient(
      90deg,
      #ca8a04 0px,
      #eab308 14px,
      #fef08a 22px,
      #ca8a04 32px
    ) !important;
    box-shadow: 0 0 10px rgba(234, 179, 8, 0.55) !important;
  }
  .js-flat-fill.bad {
    background-image: repeating-linear-gradient(
      90deg,
      #dc2626 0px,
      #ef4444 14px,
      #fca5a5 22px,
      #dc2626 32px
    ) !important;
    box-shadow: 0 0 11px rgba(239, 68, 68, 0.65) !important;
  }
  .js-flat-sweep {
    display: none !important;
  }
</style>
`;

const js = `
<script id="js-real-hor-motion-js">
(function() {
  var list = [
    { track: "trackConnType", val: "valConnType", pct: 75, lvl: "ok" },
    { track: "trackSpeed",    val: "valSpeed",    pct: 25, lvl: "bad" },
    { track: "trackDns",      val: "valDns",      pct: 85, lvl: "ok" },
    { track: "trackLoc",      val: "valLoc",      pct: 55, lvl: "warn" },
    { track: "trackSys",      val: "valSys",      pct: 70, lvl: "ok" }
  ];

  function ensureFill(cfg) {
    var tr = document.getElementById(cfg.track);
    if (!tr) return null;
    var fill = tr.querySelector(".js-flat-fill");
    if (!fill) {
      tr.innerHTML = "";
      fill = document.createElement("div");
      fill.className = "js-flat-fill " + cfg.lvl;
      fill.style.width = cfg.pct + "%";
      tr.appendChild(fill);
    }
    return fill;
  }

  function updateRealBars() {
    list.forEach(function(cfg) {
      var fill = ensureFill(cfg);
      if (!fill) return;
      var el = document.getElementById(cfg.val);
      var t = (el && el.textContent ? el.textContent : "").toUpperCase();
      var lvl = cfg.lvl;
      var pct = cfg.pct;

      if (t.indexOf("OFFLINE") !== -1 || t.indexOf("TERPUTUS") !== -1 || t.indexOf("GAGAL") !== -1 || t.indexOf("DROP") !== -1 || t.indexOf("DITOLAK") !== -1) {
        lvl = "bad"; pct = 18;
      } else if (cfg.track === "trackSpeed") {
        var m = t.match(/([0-9]+(?:\.[0-9]+)?)\s*MBPS/);
        if (m) {
          var mb = parseFloat(m[1]);
          if (mb < 0.5) { lvl = "bad"; pct = Math.max(16, Math.min(40, Math.round(mb * 180) + 16)); }
          else if (mb < 3.0) { lvl = "warn"; pct = Math.min(82, Math.round(40 + mb * 14)); }
          else { lvl = "ok"; pct = Math.min(98, Math.round(72 + mb * 3)); }
        }
      } else if (cfg.track === "trackDns") {
        var dm = t.match(/([0-9]+)\s*MS/);
        if (dm) {
          var ms = parseInt(dm[1], 10);
          if (ms > 700) { lvl = "bad"; pct = 24; }
          else if (ms > 250) { lvl = "warn"; pct = 58; }
          else { lvl = "ok"; pct = Math.max(68, Math.min(96, 100 - Math.round(ms / 4))); }
        }
      } else if (cfg.track === "trackLoc") {
        if (t.indexOf(",") !== -1 && t.indexOf("ZONA") === -1) {
          lvl = "ok"; pct = 92;
        } else {
          lvl = "warn"; pct = 54;
        }
      } else if (cfg.track === "trackSys") {
        var bm = t.match(/BAT\s*([0-9]+)%/);
        if (bm) {
          var b = parseInt(bm[1], 10);
          pct = Math.max(10, Math.min(100, b));
          lvl = b <= 20 ? "bad" : (b <= 45 ? "warn" : "ok");
        }
      }

      fill.className = "js-flat-fill " + lvl;
      fill.style.width = pct + "%";
    });
  }

  updateRealBars();
  setInterval(updateRealBars, 1000);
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
console.log("OK: Gerakan horizontal asli terpasang.");
' "$TARGET"

surge . jokoshot.my.id
