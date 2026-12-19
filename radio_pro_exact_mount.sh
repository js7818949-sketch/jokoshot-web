#!/bin/sh
TARGET="$HOME/jokoshot-web/index.html"
[ -f "$TARGET" ] || { echo "index.html tidak ditemukan"; exit 1; }

node -e '
const fs = require("fs");
const file = process.argv[1];
let html = fs.readFileSync(file, "utf8");

html = html.replace(/<style id="js-radio-pro-css">[\s\S]*?<\/style>/g, "");
html = html.replace(/<script id="js-radio-pro-js">[\s\S]*?<\/script>/g, "");
html = html.replace(/<style id="js-radio-pro-v2-css">[\s\S]*?<\/style>/g, "");
html = html.replace(/<script id="js-radio-pro-v2-js">[\s\S]*?<\/script>/g, "");
html = html.replace(/<style id="js-radio-pro-v3-css">[\s\S]*?<\/style>/g, "");
html = html.replace(/<script id="js-radio-pro-v3-js">[\s\S]*?<\/script>/g, "");

const css = `
<style id="js-radio-pro-v3-css">
  .js-rad-v3 {
    margin: 10px 0 12px 0;
    padding: 12px;
    border-radius: 14px;
    background: #0b1324;
    border: 1px solid rgba(56, 189, 248, 0.5);
    display: flex;
    flex-direction: column;
    gap: 10px;
  }
  .js-rad-v3-top {
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 8px;
    flex-wrap: wrap;
  }
  .js-rad-v3-title {
    font-size: 11.5px;
    font-weight: 800;
    color: #38bdf8;
    text-transform: uppercase;
    letter-spacing: 0.4px;
  }
  .js-rad-v3-bars {
    height: 30px;
    padding: 4px 6px;
    border-radius: 10px;
    background: #040812;
    border: 1px solid rgba(148, 163, 184, 0.25);
    display: flex;
    align-items: flex-end;
    gap: 2px;
    overflow: hidden;
  }
  .js-rad-v3-bar {
    flex: 1 1 0;
    height: 18%;
    border-radius: 2px 2px 0 0;
    background: linear-gradient(180deg, #38bdf8, #22c55e);
    transition: height 0.12s ease;
  }
  .js-rad-v3-row {
    display: flex;
    gap: 6px;
    flex-wrap: wrap;
    align-items: center;
  }
  .js-rad-v3-btn {
    height: 28px;
    padding: 0 10px;
    border-radius: 999px;
    border: 1px solid rgba(148, 163, 184, 0.32);
    background: #111c33;
    color: #f1f5f9;
    font-size: 11px;
    font-weight: 700;
    cursor: pointer;
  }
  .js-rad-v3-btn.active {
    border-color: #38bdf8;
    color: #38bdf8;
    background: rgba(56, 189, 248, 0.18);
  }
  .js-rad-v3-info {
    font-size: 11px;
    color: #94a3b8;
    line-height: 1.4;
  }
</style>
`;

const js = `
<script id="js-radio-pro-v3-js">
(function() {
  var favKey = "jokoshot_rad_fav_v1";
  var lastKey = "jokoshot_rad_last_v1";
  var sleepEnd = 0;
  var autoRetry = true;
  var currentStation = "";
  try { currentStation = localStorage.getItem(lastKey) || ""; } catch (_) {}
  var bars = [];

  function getFav() {
    try { return JSON.parse(localStorage.getItem(favKey) || "[]"); } catch (_) { return []; }
  }
  function saveFav(list) {
    try { localStorage.setItem(favKey, JSON.stringify(list)); } catch (_) {}
  }

  function updateInfo() {
    var favs = getFav();
    var info = document.getElementById("jsRadV3Info");
    if (!info) return;
    info.textContent =
      "Terakhir: " + (currentStation || "-") +
      " • Favorit (" + favs.length + "): " + (favs.slice(0, 3).join(", ") || "-");
  }

  function findTargetAnchor() {
    var btns = document.querySelectorAll("button");
    for (var i = 0; i < btns.length; i++) {
      var t = (btns[i].textContent || "").trim();
      if (t === "Mute" || t === "MUTE") {
        var box = btns[i].parentElement;
        while (box && box.parentElement && box.children.length < 2) {
          box = box.parentElement;
        }
        return { parent: box ? box.parentElement : null, after: box };
      }
    }
    return null;
  }

  function ensureMounted() {
    if (document.getElementById("jsRadV3Box")) return;
    var anchor = findTargetAnchor();
    if (!anchor || !anchor.parent) return;

    var panel = document.createElement("div");
    panel.id = "jsRadV3Box";
    panel.className = "js-rad-v3";
    panel.innerHTML =
      "<div class=\\"js-rad-v3-top\\">" +
        "<span class=\\"js-rad-v3-title\\">Radio Studio Pro</span>" +
        "<span id=\\"jsRadV3Timer\\" class=\\"js-rad-v3-btn\\">Timer: OFF</span>" +
      "</div>" +
      "<div id=\\"jsRadV3Bars\\" class=\\"js-rad-v3-bars\\"></div>" +
      "<div class=\\"js-rad-v3-row\\">" +
        "<button type=\\"button\\" class=\\"js-rad-v3-btn active\\" data-min=\\"0\\">Off</button>" +
        "<button type=\\"button\\" class=\\"js-rad-v3-btn\\" data-min=\\"15\\">15m</button>" +
        "<button type=\\"button\\" class=\\"js-rad-v3-btn\\" data-min=\\"30\\">30m</button>" +
        "<button type=\\"button\\" class=\\"js-rad-v3-btn\\" data-min=\\"60\\">60m</button>" +
        "<button type=\\"button\\" id=\\"jsRadV3Fav\\" class=\\"js-rad-v3-btn\\">★ Favorit</button>" +
        "<button type=\\"button\\" id=\\"jsRadV3Retry\\" class=\\"js-rad-v3-btn active\\">Retry: ON</button>" +
      "</div>" +
      "<div id=\\"jsRadV3Info\\" class=\\"js-rad-v3-info\\">Terakhir: - • Favorit: -</div>";

    if (anchor.after && anchor.after.nextSibling) {
      anchor.parent.insertBefore(panel, anchor.after.nextSibling);
    } else {
      anchor.parent.appendChild(panel);
    }

    var wrap = document.getElementById("jsRadV3Bars");
    bars = [];
    for (var i = 0; i < 28; i++) {
      var b = document.createElement("div");
      b.className = "js-rad-v3-bar";
      wrap.appendChild(b);
      bars.push(b);
    }

    document.getElementById("jsRadV3Fav").addEventListener("click", function() {
      if (!currentStation) return;
      var favs = getFav();
      var idx = favs.indexOf(currentStation);
      if (idx === -1) favs.unshift(currentStation);
      else favs.splice(idx, 1);
      saveFav(favs.slice(0, 12));
      updateInfo();
    });

    var rBtn = document.getElementById("jsRadV3Retry");
    rBtn.addEventListener("click", function() {
      autoRetry = !autoRetry;
      rBtn.classList.toggle("active", autoRetry);
      rBtn.textContent = "Retry: " + (autoRetry ? "ON" : "OFF");
    });

    panel.querySelectorAll("[data-min]").forEach(function(btn) {
      btn.addEventListener("click", function() {
        panel.querySelectorAll("[data-min]").forEach(function(x) { x.classList.remove("active"); });
        btn.classList.add("active");
        var m = parseInt(btn.getAttribute("data-min"), 10) || 0;
        sleepEnd = m > 0 ? Date.now() + m * 60000 : 0;
        document.getElementById("jsRadV3Timer").textContent = m > 0 ? ("Timer: " + m + "m") : "Timer: OFF";
      });
    });

    updateInfo();
  }

  document.addEventListener("click", function(ev) {
    var b = ev.target.closest("button");
    if (b && /^play$/i.test((b.textContent || "").trim())) {
      var item = b.closest("div, li, article, section");
      if (item) {
        var lines = (item.textContent || "").split("\n").map(function(s) { return s.trim(); }).filter(Boolean);
        var candidate = lines.find(function(x) {
          return !/^(play|stop|mute|chill \/ internasional|dj & musik|musik dunia|internasional)$/i.test(x) && x.length < 60;
        });
        if (candidate) {
          currentStation = candidate;
          try { localStorage.setItem(lastKey, currentStation); } catch (_) {}
          updateInfo();
        }
      }
    }
    setTimeout(ensureMounted, 100);
  });

  setInterval(function() {
    ensureMounted();
    if (sleepEnd > 0) {
      var rem = Math.ceil((sleepEnd - Date.now()) / 60000);
      var tEl = document.getElementById("jsRadV3Timer");
      if (rem <= 0) {
        sleepEnd = 0;
        if (tEl) tEl.textContent = "Timer: OFF";
        var aud = document.querySelector("audio");
        if (aud) { try { aud.pause(); } catch (_) {} }
      } else if (tEl) {
        tEl.textContent = "Timer: " + rem + "m";
      }
    }
  }, 1000);

  var t0 = performance.now();
  function loopBars(now) {
    if (bars.length) {
      var aud = document.querySelector("audio");
      var active = aud && !aud.paused && !aud.ended;
      var sec = (now - t0) / 1000;
      for (var i = 0; i < bars.length; i++) {
        var h = active
          ? Math.max(20, Math.min(100, Math.round(45 + 45 * Math.abs(Math.sin(sec * 5.2 + i * 0.45)))))
          : 18;
        bars[i].style.height = h + "%";
      }
    }
    requestAnimationFrame(loopBars);
  }

  ensureMounted();
  requestAnimationFrame(loopBars);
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
console.log("OK: Radio Studio Pro v3 terpasang.");
' "$TARGET"

surge . jokoshot.my.id
