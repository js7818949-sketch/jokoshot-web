#!/bin/sh
TARGET="$HOME/jokoshot-web/index.html"
[ -f "$TARGET" ] || { echo "index.html tidak ditemukan"; exit 1; }

node -e '
const fs = require("fs");
const file = process.argv[1];
let html = fs.readFileSync(file, "utf8");

html = html.replace(/<style id="js-radio-pro-v4-css">[\s\S]*?<\/style>/g, "");
html = html.replace(/<script id="js-radio-pro-v4-js">[\s\S]*?<\/script>/g, "");
html = html.replace(/<style id="js-radio-pro-v5-css">[\s\S]*?<\/style>/g, "");
html = html.replace(/<script id="js-radio-pro-v5-js">[\s\S]*?<\/script>/g, "");

const css = `
<style id="js-radio-pro-v5-css">
  .js-rad-v5 {
    margin: 10px 0 12px 0;
    padding: 12px;
    border-radius: 14px;
    background: #0b1324;
    border: 1px solid rgba(56, 189, 248, 0.55);
    display: flex;
    flex-direction: column;
    gap: 10px;
    z-index: 20;
  }
  .js-rad-v5.fixed-fallback {
    position: fixed;
    left: 14px;
    right: 14px;
    bottom: 14px;
    margin: 0;
    box-shadow: 0 10px 28px rgba(0, 0, 0, 0.65);
    z-index: 9999;
  }
  .js-rad-v5-top {
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 8px;
    flex-wrap: wrap;
  }
  .js-rad-v5-title {
    font-size: 11.5px;
    font-weight: 800;
    color: #38bdf8;
    text-transform: uppercase;
    letter-spacing: 0.4px;
  }
  .js-rad-v5-bars {
    height: 28px;
    padding: 4px 6px;
    border-radius: 10px;
    background: #040812;
    border: 1px solid rgba(148, 163, 184, 0.25);
    display: flex;
    align-items: flex-end;
    gap: 2px;
    overflow: hidden;
  }
  .js-rad-v5-bar {
    flex: 1 1 0;
    height: 18%;
    border-radius: 2px 2px 0 0;
    background: linear-gradient(180deg, #38bdf8, #22c55e);
    transition: height 0.12s ease;
  }
  .js-rad-v5-row {
    display: flex;
    gap: 6px;
    flex-wrap: wrap;
    align-items: center;
  }
  .js-rad-v5-btn {
    height: 28px;
    padding: 0 10px;
    border-radius: 999px;
    border: 1px solid rgba(148, 163, 184, 0.35);
    background: #111c33;
    color: #f1f5f9;
    font-size: 11px;
    font-weight: 700;
    cursor: pointer;
  }
  .js-rad-v5-btn.active {
    border-color: #38bdf8;
    color: #38bdf8;
    background: rgba(56, 189, 248, 0.18);
  }
  .js-rad-v5-info {
    font-size: 11px;
    color: #94a3b8;
    line-height: 1.35;
  }
</style>
`;

const js = `
<script id="js-radio-pro-v5-js">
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

  function isVisible(el) {
    if (!el) return false;
    var r = el.getBoundingClientRect();
    var st = getComputedStyle(el);
    return r.width > 40 && r.height > 40 && st.display !== "none" && st.visibility !== "hidden";
  }

  function isRadioScreenActive() {
    var bodyTxt = document.body ? (document.body.innerText || "") : "";
    return bodyTxt.indexOf("RADIO & MUSIK DUNIA") !== -1 || bodyTxt.indexOf("Pilih stasiun radio") !== -1;
  }

  function findRadioHost() {
    var all = document.querySelectorAll("section, div, article, main");
    var best = null;
    var bestLen = Infinity;
    for (var i = 0; i < all.length; i++) {
      var el = all[i];
      if (!el || el.id === "jsRadV5Box" || !isVisible(el)) continue;
      var txt = el.innerText || "";
      if ((txt.indexOf("Pilih stasiun radio") !== -1 || txt.indexOf("RADIO & MUSIK DUNIA") !== -1) && txt.indexOf("SomaFM") !== -1) {
        if (txt.length < bestLen) {
          best = el;
          bestLen = txt.length;
        }
      }
    }
    return best;
  }

  function updateInfo() {
    var favs = getFav();
    var info = document.getElementById("jsRadV5Info");
    if (!info) return;
    info.textContent =
      "Terakhir: " + (currentStation || "-") +
      " • Favorit (" + favs.length + "): " + (favs.slice(0, 3).join(", ") || "-");
  }

  function createPanel() {
    var panel = document.createElement("div");
    panel.id = "jsRadV5Box";
    panel.className = "js-rad-v5";
    panel.innerHTML =
      "<div class=\\"js-rad-v5-top\\">" +
        "<span class=\\"js-rad-v5-title\\">Radio Studio Pro</span>" +
        "<span id=\\"jsRadV5Timer\\" class=\\"js-rad-v5-btn\\">Timer: OFF</span>" +
      "</div>" +
      "<div id=\\"jsRadV5Bars\\" class=\\"js-rad-v5-bars\\"></div>" +
      "<div class=\\"js-rad-v5-row\\">" +
        "<button type=\\"button\\" class=\\"js-rad-v5-btn active\\" data-min=\\"0\\">Off</button>" +
        "<button type=\\"button\\" class=\\"js-rad-v5-btn\\" data-min=\\"15\\">15m</button>" +
        "<button type=\\"button\\" class=\\"js-rad-v5-btn\\" data-min=\\"30\\">30m</button>" +
        "<button type=\\"button\\" class=\\"js-rad-v5-btn\\" data-min=\\"60\\">60m</button>" +
        "<button type=\\"button\\" id=\\"jsRadV5Fav\\" class=\\"js-rad-v5-btn\\">★ Fav</button>" +
        "<button type=\\"button\\" id=\\"jsRadV5Retry\\" class=\\"js-rad-v5-btn active\\">Retry: ON</button>" +
        "<button type=\\"button\\" id=\\"jsRadV5Reload\\" class=\\"js-rad-v5-btn\\">Reload</button>" +
      "</div>" +
      "<div id=\\"jsRadV5Info\\" class=\\"js-rad-v5-info\\">Terakhir: - • Favorit: -</div>";

    var wrap = panel.querySelector("#jsRadV5Bars");
    bars = [];
    for (var i = 0; i < 28; i++) {
      var b = document.createElement("div");
      b.className = "js-rad-v5-bar";
      wrap.appendChild(b);
      bars.push(b);
    }

    panel.querySelector("#jsRadV5Fav").addEventListener("click", function() {
      if (!currentStation) return;
      var favs = getFav();
      var idx = favs.indexOf(currentStation);
      if (idx === -1) favs.unshift(currentStation);
      else favs.splice(idx, 1);
      saveFav(favs.slice(0, 12));
      updateInfo();
    });

    var rBtn = panel.querySelector("#jsRadV5Retry");
    rBtn.addEventListener("click", function() {
      autoRetry = !autoRetry;
      rBtn.classList.toggle("active", autoRetry);
      rBtn.textContent = "Retry: " + (autoRetry ? "ON" : "OFF");
    });

    panel.querySelector("#jsRadV5Reload").addEventListener("click", function() {
      var base = location.href.split("?")[0];
      location.replace(base + "?v=" + Date.now());
    });

    panel.querySelectorAll("[data-min]").forEach(function(btn) {
      btn.addEventListener("click", function() {
        panel.querySelectorAll("[data-min]").forEach(function(x) { x.classList.remove("active"); });
        btn.classList.add("active");
        var m = parseInt(btn.getAttribute("data-min"), 10) || 0;
        sleepEnd = m > 0 ? Date.now() + m * 60000 : 0;
        panel.querySelector("#jsRadV5Timer").textContent = m > 0 ? ("Timer: " + m + "m") : "Timer: OFF";
      });
    });

    return panel;
  }

  function syncMount() {
    var existing = document.getElementById("jsRadV5Box");
    if (!isRadioScreenActive()) {
      if (existing && existing.parentNode) existing.parentNode.removeChild(existing);
      return;
    }

    var host = findRadioHost();
    if (!existing) existing = createPanel();

    if (host) {
      existing.classList.remove("fixed-fallback");
      var inp = host.querySelector("input[placeholder*=\\"Cari\\"], input[type=\\"search\\"], input[type=\\"text\\"]");
      if (inp && inp.parentNode && inp.parentNode !== existing && existing.nextSibling !== inp) {
        inp.parentNode.insertBefore(existing, inp);
      } else if (host.firstChild !== existing) {
        host.insertBefore(existing, host.firstChild);
      }
    } else {
      existing.classList.add("fixed-fallback");
      if (existing.parentNode !== document.body) document.body.appendChild(existing);
    }
    updateInfo();
  }

  document.addEventListener("click", function(ev) {
    var b = ev.target.closest("button");
    if (b && /^play$/i.test((b.textContent || "").trim())) {
      var card = b.closest("div, li, article, section");
      if (card) {
        var lines = (card.innerText || "").split("\n").map(function(s) { return s.trim(); }).filter(Boolean);
        var st = lines.find(function(x) {
          return !/^(play|stop|mute|chill \/ internasional|dj & musik|musik dunia|internasional)$/i.test(x) && x.length < 60;
        });
        if (st) {
          currentStation = st;
          try { localStorage.setItem(lastKey, currentStation); } catch (_) {}
          updateInfo();
        }
      }
    }
    setTimeout(syncMount, 120);
  });

  setInterval(function() {
    syncMount();
    if (sleepEnd > 0) {
      var rem = Math.ceil((sleepEnd - Date.now()) / 60000);
      var tEl = document.getElementById("jsRadV5Timer");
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

  syncMount();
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
console.log("OK: Radio Studio Pro v5 terpasang.");
' "$TARGET"

surge . jokoshot.my.id
