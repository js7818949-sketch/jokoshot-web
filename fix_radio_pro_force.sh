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

const css = `
<style id="js-radio-pro-v2-css">
  .js-rad-pro {
    margin: 10px 0 12px 0;
    padding: 12px;
    border-radius: 14px;
    background: var(--bg-sub, #0f172a);
    border: 1px solid rgba(56, 189, 248, 0.45);
    display: flex;
    flex-direction: column;
    gap: 10px;
  }
  .js-rad-top {
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 8px;
    flex-wrap: wrap;
  }
  .js-rad-title {
    font-size: 11.5px;
    font-weight: 800;
    color: #38bdf8;
    text-transform: uppercase;
    letter-spacing: 0.4px;
  }
  .js-rad-spec {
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
  .js-rad-bar {
    flex: 1 1 0;
    height: 20%;
    border-radius: 2px 2px 0 0;
    background: linear-gradient(180deg, #38bdf8, #22c55e);
    transition: height 0.12s ease;
  }
  .js-rad-row {
    display: flex;
    gap: 6px;
    flex-wrap: wrap;
    align-items: center;
  }
  .js-rad-chip {
    height: 28px;
    padding: 0 10px;
    border-radius: 999px;
    border: 1px solid rgba(148, 163, 184, 0.3);
    background: rgba(15, 23, 42, 0.9);
    color: #e2e8f0;
    font-size: 11px;
    font-weight: 700;
    cursor: pointer;
  }
  .js-rad-chip.active {
    border-color: #38bdf8;
    color: #38bdf8;
    background: rgba(56, 189, 248, 0.16);
  }
  .js-rad-meta {
    font-size: 11px;
    color: #94a3b8;
    line-height: 1.4;
  }
</style>
`;

const js = `
<script id="js-radio-pro-v2-js">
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

  function findRadioHost() {
    var byId = document.getElementById("mod-radio") || document.getElementById("radioMod") || document.getElementById("radioSection");
    if (byId) return byId;

    var all = document.querySelectorAll("section, div, article, aside");
    for (var i = 0; i < all.length; i++) {
      var el = all[i];
      if (el.id === "jsRadioProBox") continue;
      var txt = (el.textContent || "");
      if (txt.indexOf("Pilih stasiun radio") !== -1 || (txt.indexOf("RADIO") !== -1 && txt.indexOf("SomaFM") !== -1)) {
        if (txt.length < 4000) return el;
      }
    }
    return null;
  }

  function renderMeta() {
    var favs = getFav();
    var metaEl = document.getElementById("jsRadMeta");
    if (!metaEl) return;
    metaEl.textContent =
      "Terakhir diputar: " + (currentStation || "-") +
      " • Favorit (" + favs.length + "): " + (favs.slice(0, 3).join(", ") || "-");
  }

  function mountRadioPro() {
    if (document.getElementById("jsRadioProBox")) return;
    var host = findRadioHost();
    if (!host) return;

    var box = document.createElement("div");
    box.id = "jsRadioProBox";
    box.className = "js-rad-pro";
    box.innerHTML =
      "<div class=\\"js-rad-top\\">" +
        "<span class=\\"js-rad-title\\">Radio Studio Pro</span>" +
        "<span id=\\"jsRadSleepLbl\\" class=\\"js-rad-chip\\">Timer: OFF</span>" +
      "</div>" +
      "<div id=\\"jsRadSpec\\" class=\\"js-rad-spec\\"></div>" +
      "<div class=\\"js-rad-row\\">" +
        "<button type=\\"button\\" class=\\"js-rad-chip active\\" data-sleep=\\"0\\">Timer Off</button>" +
        "<button type=\\"button\\" class=\\"js-rad-chip\\" data-sleep=\\"15\\">15m</button>" +
        "<button type=\\"button\\" class=\\"js-rad-chip\\" data-sleep=\\"30\\">30m</button>" +
        "<button type=\\"button\\" class=\\"js-rad-chip\\" data-sleep=\\"60\\">60m</button>" +
        "<button type=\\"button\\" id=\\"jsRadFavBtn\\" class=\\"js-rad-chip\\">★ Favorit</button>" +
        "<button type=\\"button\\" id=\\"jsRadAutoBtn\\" class=\\"js-rad-chip active\\">Auto-Retry: ON</button>" +
      "</div>" +
      "<div id=\\"jsRadMeta\\" class=\\"js-rad-meta\\">Terakhir diputar: - • Favorit: -</div>";

    var searchInp = host.querySelector("input[type=\\"search\\"], input[type=\\"text\\"], input[placeholder*=\\"Cari\\"]");
    if (searchInp && searchInp.parentNode && searchInp.parentNode !== box) {
      searchInp.parentNode.insertBefore(box, searchInp);
    } else {
      host.insertBefore(box, host.firstChild);
    }

    var specEl = document.getElementById("jsRadSpec");
    bars = [];
    for (var i = 0; i < 28; i++) {
      var b = document.createElement("div");
      b.className = "js-rad-bar";
      specEl.appendChild(b);
      bars.push(b);
    }

    document.getElementById("jsRadFavBtn").addEventListener("click", function() {
      if (!currentStation) return;
      var favs = getFav();
      var idx = favs.indexOf(currentStation);
      if (idx === -1) favs.unshift(currentStation);
      else favs.splice(idx, 1);
      saveFav(favs.slice(0, 12));
      renderMeta();
    });

    var autoBtn = document.getElementById("jsRadAutoBtn");
    autoBtn.addEventListener("click", function() {
      autoRetry = !autoRetry;
      autoBtn.classList.toggle("active", autoRetry);
      autoBtn.textContent = "Auto-Retry: " + (autoRetry ? "ON" : "OFF");
    });

    box.querySelectorAll("[data-sleep]").forEach(function(ch) {
      ch.addEventListener("click", function() {
        box.querySelectorAll("[data-sleep]").forEach(function(x) { x.classList.remove("active"); });
        ch.classList.add("active");
        var mins = parseInt(ch.getAttribute("data-sleep"), 10) || 0;
        sleepEnd = mins > 0 ? Date.now() + mins * 60000 : 0;
        document.getElementById("jsRadSleepLbl").textContent = mins > 0 ? ("Timer: " + mins + "m") : "Timer: OFF";
      });
    });

    renderMeta();
  }

  document.addEventListener("click", function(ev) {
    var btn = ev.target.closest("button");
    if (!btn) return;
    var card = btn.closest(".station-card, .radio-item, .card, li, div");
    if (card && /PLAY|STOP/i.test(btn.textContent || "")) {
      var raw = (card.textContent || "").replace(/PLAY|STOP|Chill \/ Internasional|DJ & Musik|Musik Dunia|Internasional/gi, "").trim();
      var line = raw.split("\n").map(function(s) { return s.trim(); }).filter(Boolean)[0];
      if (line && line.length > 1 && line.length < 70) {
        currentStation = line;
        try { localStorage.setItem(lastKey, currentStation); } catch (_) {}
        renderMeta();
      }
    }
    setTimeout(mountRadioPro, 120);
  });

  var mo = new MutationObserver(function() {
    mountRadioPro();
  });
  mo.observe(document.documentElement, { childList: true, subtree: true });

  setInterval(function() {
    mountRadioPro();
    if (sleepEnd > 0) {
      var rem = Math.ceil((sleepEnd - Date.now()) / 60000);
      var lbl = document.getElementById("jsRadSleepLbl");
      if (rem <= 0) {
        sleepEnd = 0;
        if (lbl) lbl.textContent = "Timer: OFF";
        var aud = document.querySelector("audio");
        if (aud) { try { aud.pause(); } catch (_) {} }
      } else if (lbl) {
        lbl.textContent = "Timer: " + rem + "m";
      }
    }
  }, 1500);

  var t0 = performance.now();
  function anim(now) {
    if (bars.length) {
      var aud = document.querySelector("audio");
      var playing = aud && !aud.paused && !aud.ended;
      var sec = (now - t0) / 1000;
      for (var i = 0; i < bars.length; i++) {
        var h = playing
          ? Math.max(20, Math.min(100, Math.round(45 + 45 * Math.abs(Math.sin(sec * 5.2 + i * 0.45)))))
          : 16;
        bars[i].style.height = h + "%";
      }
    }
    requestAnimationFrame(anim);
  }

  mountRadioPro();
  requestAnimationFrame(anim);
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
console.log("OK: Radio Studio Pro v2 terpasang.");
' "$TARGET"

surge . jokoshot.my.id
