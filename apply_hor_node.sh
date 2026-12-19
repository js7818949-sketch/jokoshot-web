#!/bin/sh
TARGET="$HOME/jokoshot-web/index.html"
[ -f "$TARGET" ] || { echo "index.html tidak ditemukan"; exit 1; }

node -e '
const fs = require("fs");
const file = process.argv[1];
let html = fs.readFileSync(file, "utf8");

html = html.replace(/<style id="jokoshot-hor-spec-style">[\s\S]*?<\/style>/g, "");
html = html.replace(/<script id="jokoshot-hor-spec-script">[\s\S]*?<\/script>/g, "");
html = html.replace(/<style id="force-hor-spec">[\s\S]*?<\/style>/g, "");
html = html.replace(/<script id="force-hor-js">[\s\S]*?<\/script>/g, "");
html = html.replace(/<style id="hor-flat-bar-css">[\s\S]*?<\/style>/g, "");
html = html.replace(/<script id="hor-flat-bar-js">[\s\S]*?<\/script>/g, "");
html = html.replace(/<style id="js-flat-horizontal-css">[\s\S]*?<\/style>/g, "");
html = html.replace(/<script id="js-flat-horizontal-js">[\s\S]*?<\/script>/g, "");

const payload = `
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
        var m = t.match(/([0-9]+(?:\.[0-9]+)?)\s*MBPS/);
        if (m) {
          var mb = parseFloat(m[1]);
          if (mb < 0.5) { lvl = "bad"; pct = 22; }
          else if (mb < 3.0) { lvl = "warn"; pct = 55; }
          else { lvl = "ok"; pct = 90; }
        }
      } else if (n.p.track === "trackDns") {
        var dm = t.match(/([0-9]+)\s*MS/);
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
        var bm = t.match(/BAT\s*([0-9]+)%/);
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
`;

if (/<\/body>/i.test(html)) {
  html = html.replace(/<\/body>/i, payload + "\n</body>");
} else if (/<\/html>/i.test(html)) {
  html = html.replace(/<\/html>/i, payload + "\n</html>");
} else {
  html = html + "\n" + payload;
}

fs.writeFileSync(file, html, "utf8");
console.log("OK: js-flat-horizontal berhasil ditulis ke index.html.");
' "$TARGET"

grep -n "js-flat-horizontal" index.html && surge . jokoshot.my.id
