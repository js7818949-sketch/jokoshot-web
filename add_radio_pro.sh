#!/bin/sh
TARGET="$HOME/jokoshot-web/index.html"
[ -f "$TARGET" ] || { echo "index.html tidak ditemukan"; exit 1; }

node -e '
const fs = require("fs");
const file = process.argv[1];
let html = fs.readFileSync(file, "utf8");

html = html.replace(/<style id="js-radio-pro-css">[\s\S]*?<\/style>/g, "");
html = html.replace(/<script id="js-radio-pro-js">[\s\S]*?<\/script>/g, "");

const css = `
<style id="js-radio-pro-css">
  .js-rad-pro {
    margin-top: 10px;
    padding: 12px;
    border-radius: 14px;
    background: var(--bg-sub);
    border: 1px solid rgba(56, 189, 248, 0.35);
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
    color: var(--accent);
    text-transform: uppercase;
    letter-spacing: 0.4px;
  }
  .js-rad-spec {
    height: 28px;
    padding: 4px 6px;
    border-radius: 10px;
    background: #040812;
    border: 1px solid var(--border-line);
    display: flex;
    align-items: flex-end;
    gap: 2px;
    overflow: hidden;
  }
  .js-rad-bar {
    flex: 1 1 0;
    height: 25%;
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
    border: 1px solid var(--border-line);
    background: var(--bg-card);
    color: var(--text-main);
    font-size: 11px;
    font-weight: 700;
    cursor: pointer;
  }
  .js-rad-chip.active {
    border-color: #38bdf8;
    color: #38bdf8;
    background: rgba(56, 189, 248, 0.14);
  }
  .js-rad-meta {
    font-size: 11px;
    color: var(--text-muted);
    line-height: 1.4;
  }
</style>
`;

const js = `
<script id="js-radio-pro-js">
(function() {
  var modRadio = document.getElementById("mod-radio");
  if (!modRadio || document.getElementById("jsRadioProBox")) return;

  var box = document.createElement("div");
  box.id = "jsRadioProBox";
  box.className = "js-rad-pro";
  box.innerHTML =
    "<div class=\\"js-rad-top\\">" +
      "<span class=\\"js-rad-title\\">Radio Studio Pro</span>" +
      "<span id=\\"jsRadSleepLbl\\" class=\\"badge\\">Timer: OFF</span>" +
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

  var searchEl = modRadio.querySelector("input[type=\\"search\\"], input[placeholder*=\\"Cari\\"], .search-box");
  if (searchEl && searchEl.parentNode) {
    searchEl.parentNode.insertBefore(box, searchEl);
  } else {
    modRadio.insertBefore(box, modRadio.firstChild);
  }

  var specEl = document.getElementById("jsRadSpec");
  var bars = [];
  for (var i = 0; i < 28; i++) {
    var b = document.createElement("div");
    b.className = "js-rad-bar";
    specEl.appendChild(b);
    bars.push(b);
  }

  var favKey = "jokoshot_rad_fav_v1";
  var lastKey = "jokoshot_rad_last_v1";
  var sleepEnd = 0;
  var autoRetry = true;
  var currentStation = localStorage.getItem(lastKey) || "";

  function getFav() {
    try { return JSON.parse(localStorage.getItem(favKey) || "[]"); } catch (_) { return []; }
  }
  function saveFav(list) {
    try { localStorage.setItem(favKey, JSON.stringify(list)); } catch (_) {}
  }
  function renderMeta() {
    var favs = getFav();
    var metaEl = document.getElementById("jsRadMeta");
    if (!metaEl) return;
    metaEl.textContent =
      "Terakhir diputar: " + (currentStation || "-") +
      " • Favorit (" + favs.length + "): " + (favs.slice(0, 3).join(", ") || "-");
  }

  modRadio.addEventListener("click", function(ev) {
    var btn = ev.target.closest("button");
    if (!btn) return;
    var card = btn.closest(".station-card, .radio-item, .card, li");
    if (card) {
      var titleEl = card.querySelector("h3, h4, .station-name, .title, strong");
      var stName = (titleEl && titleEl.textContent ? titleEl.textContent : card.textContent || "").replace(/\b(PLAY|STOP|FAVORIT)\b/gi, "").trim();
      if (stName && stName.length < 80) {
        currentStation = stName.split("\n")[0].trim();
        try { localStorage.setItem(lastKey, currentStation); } catch (_) {}
        renderMeta();
      }
    }
  });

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

  var audioCtx = null, analyser = null, freqData = null;
  function hookAudio() {
    var aud = document.querySelector("audio");
    if (!aud) return aud;
    if (autoRetry && !aud._jsRetryBound) {
      aud._jsRetryBound = true;
      aud.addEventListener("error", function() {
        if (!autoRetry || !navigator.onLine) return;
        setTimeout(function() {
          try { aud.load(); aud.play().catch(function(){}); } catch (_) {}
        }, 2500);
      });
    }
    if (!audioCtx && (window.AudioContext || window.webkitAudioContext)) {
      try {
        var Ctx = window.AudioContext || window.webkitAudioContext;
        audioCtx = new Ctx();
        var src = audioCtx.createMediaElementSource(aud);
        analyser = audioCtx.createAnalyser();
        analyser.fftSize = 64;
        freqData = new Uint8Array(analyser.frequencyBinCount);
        src.connect(analyser);
        analyser.connect(audioCtx.destination);
      } catch (_) {
        analyser = null;
      }
    }
    return aud;
  }

  setInterval(function() {
    if (sleepEnd > 0) {
      var rem = Math.ceil((sleepEnd - Date.now()) / 60000);
      var lbl = document.getElementById("jsRadSleepLbl");
      if (rem <= 0) {
        sleepEnd = 0;
        if (lbl) lbl.textContent = "Timer: OFF";
        var aud = document.querySelector("audio");
        if (aud) { try { aud.pause(); } catch (_) {} }
        var stopBtn = Array.from(modRadio.querySelectorAll("button")).find(function(b) {
          return /stop/i.test(b.textContent || "");
        });
        if (stopBtn) stopBtn.click();
      } else if (lbl) {
        lbl.textContent = "Timer: " + rem + "m";
      }
    }
  }, 15000);

  var t0 = performance.now();
  function animSpec(now) {
    var aud = hookAudio();
    var playing = aud && !aud.paused && !aud.ended;
    var sec = (now - t0) / 1000;

    if (playing && analyser && freqData) {
      try { analyser.getByteFrequencyData(freqData); } catch (_) {}
    }

    for (var i = 0; i < bars.length; i++) {
      var h = 14;
      if (playing) {
        if (freqData && freqData[i % freqData.length] > 0) {
          h = Math.max(15, Math.min(100, Math.round((freqData[i % freqData.length] / 255) * 100)));
        } else {
          h = Math.max(20, Math.min(100, Math.round(45 + 45 * Math.abs(Math.sin(sec * 5.2 + i * 0.45)))));
        }
      }
      bars[i].style.height = h + "%";
    }
    requestAnimationFrame(animSpec);
  }

  renderMeta();
  requestAnimationFrame(animSpec);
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
console.log("OK: Radio Studio Pro terpasang.");
' "$TARGET"

surge . jokoshot.my.id
