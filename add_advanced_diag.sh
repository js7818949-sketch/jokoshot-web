#!/bin/sh
TARGET="$HOME/jokoshot-web/index.html"
[ -f "$TARGET" ] || { echo "index.html tidak ditemukan"; exit 1; }

node -e '
const fs = require("fs");
const file = process.argv[1];
let html = fs.readFileSync(file, "utf8");

html = html.replace(/<style id="js-adv-diag-css">[\s\S]*?<\/style>/g, "");
html = html.replace(/<script id="js-adv-diag-js">[\s\S]*?<\/script>/g, "");

const css = `
<style id="js-adv-diag-css">
  .js-adv-card {
    margin-top: 10px;
    padding: 12px;
    border-radius: 14px;
    background: var(--bg-sub);
    border: 1px solid rgba(56, 189, 248, 0.35);
    display: flex;
    flex-direction: column;
    gap: 10px;
  }
  .js-adv-head {
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 8px;
    flex-wrap: wrap;
  }
  .js-adv-title {
    font-size: 12px;
    font-weight: 800;
    color: var(--accent);
    text-transform: uppercase;
    letter-spacing: 0.4px;
  }
  .js-adv-metrics {
    display: grid;
    grid-template-columns: repeat(4, 1fr);
    gap: 6px;
  }
  .js-adv-m {
    background: var(--bg-card);
    border: 1px solid var(--border-line);
    border-radius: 10px;
    padding: 6px 4px;
    text-align: center;
  }
  .js-adv-mv { font-size: 12px; font-weight: 900; color: var(--text-main); }
  .js-adv-ml { font-size: 9.5px; color: var(--text-muted); font-weight: 700; }
  .js-adv-spark {
    width: 100%;
    height: 46px;
    background: #050914;
    border: 1px solid var(--border-line);
    border-radius: 10px;
    display: block;
  }
  .js-adv-ai {
    font-size: 11px;
    line-height: 1.45;
    padding: 8px 10px;
    border-radius: 10px;
    background: rgba(56, 189, 248, 0.1);
    border: 1px solid rgba(56, 189, 248, 0.3);
    color: var(--text-main);
  }
  .js-adv-btns { display: flex; gap: 8px; flex-wrap: wrap; }
  .js-adv-btn {
    height: 30px;
    padding: 0 12px;
    border-radius: 999px;
    border: 1px solid var(--border-line);
    background: var(--bg-card);
    color: var(--text-main);
    font-size: 11px;
    font-weight: 700;
    cursor: pointer;
  }
  .js-adv-btn.pri {
    border: none;
    background: linear-gradient(135deg, #38bdf8, #8b5cf6);
    color: #fff;
  }
</style>
`;

const js = `
<script id="js-adv-diag-js">
(function() {
  var modNet = document.getElementById("mod-network");
  if (!modNet || document.getElementById("jsAdvDiagCard")) return;

  var card = document.createElement("div");
  card.id = "jsAdvDiagCard";
  card.className = "js-adv-card";
  card.innerHTML =
    "<div class=\\"js-adv-head\\">" +
      "<span class=\\"js-adv-title\\">Analitik Canggih &amp; Stabilitas AI</span>" +
      "<span id=\\"jsAdvStatus\\" class=\\"badge\\">Siap</span>" +
    "</div>" +
    "<div class=\\"js-adv-metrics\\">" +
      "<div class=\\"js-adv-m\\"><div class=\\"js-adv-mv\\" id=\\"advMin\\">-</div><div class=\\"js-adv-ml\\">Min (ms)</div></div>" +
      "<div class=\\"js-adv-m\\"><div class=\\"js-adv-mv\\" id=\\"advAvg\\">-</div><div class=\\"js-adv-ml\\">Avg (ms)</div></div>" +
      "<div class=\\"js-adv-m\\"><div class=\\"js-adv-mv\\" id=\\"advJitter\\">-</div><div class=\\"js-adv-ml\\">Jitter</div></div>" +
      "<div class=\\"js-adv-m\\"><div class=\\"js-adv-mv\\" id=\\"advLoss\\">-</div><div class=\\"js-adv-ml\\">Loss</div></div>" +
    "</div>" +
    "<svg id=\\"jsAdvSpark\\" class=\\"js-adv-spark\\" viewBox=\\"0 0 240 46\\" preserveAspectRatio=\\"none\\">" +
      "<polyline id=\\"jsAdvLine\\" fill=\\"none\\" stroke=\\"#38bdf8\\" stroke-width=\\"2\\" points=\\"0,38 240,38\\" />" +
    "</svg>" +
    "<div id=\\"jsAdvAiBox\\" class=\\"js-adv-ai\\">Ketuk <b>Uji Multi-Ping &amp; Jitter</b> untuk analisis stabilitas dan deteksi anomali otomatis.</div>" +
    "<div class=\\"js-adv-btns\\">" +
      "<button type=\\"button\\" id=\\"jsAdvRunBtn\\" class=\\"js-adv-btn pri\\">Uji Multi-Ping &amp; Jitter</button>" +
      "<button type=\\"button\\" id=\\"jsAdvPinBtn\\" class=\\"js-adv-btn\\">Pin GPS ke Peta Portal</button>" +
    "</div>";

  modNet.appendChild(card);

  var history = [];
  var stBadge = document.getElementById("jsAdvStatus");
  var aiBox = document.getElementById("jsAdvAiBox");

  function drawSpark(arr) {
    var line = document.getElementById("jsAdvLine");
    if (!line || !arr.length) return;
    var maxV = Math.max(120, Math.max.apply(null, arr));
    var pts = arr.map(function(v, i) {
      var x = arr.length === 1 ? 120 : (i / (arr.length - 1)) * 240;
      var y = 40 - Math.min(34, (v / maxV) * 34);
      return x.toFixed(1) + "," + y.toFixed(1);
    });
    line.setAttribute("points", pts.join(" "));
  }

  function analyzeAnomaly(avgMs, jitterMs, lossPct) {
    var tips = [];
    var spTxt = ((document.getElementById("valSpeed") || {}).textContent || "").toUpperCase();
    var dnsTxt = ((document.getElementById("valDns") || {}).textContent || "").toUpperCase();
    var sysTxt = ((document.getElementById("valSys") || {}).textContent || "").toUpperCase();

    if (!navigator.onLine || lossPct >= 60) {
      tips.push("Koneksi terputus atau packet loss tinggi. Cek sinyal seluler/Wi-Fi atau matikan mode pesawat.");
    } else {
      if (jitterMs > 45) tips.push("Jitter tinggi (" + jitterMs + " ms): jaringan berfluktuasi, kurang ideal untuk panggilan/live.");
      if (avgMs > 280) tips.push("Latensi rata-rata tinggi (" + avgMs + " ms): respon server melambat.");
      var sm = spTxt.match(/([0-9]+(?:\\.[0-9]+)?)\\s*MBPS/);
      var dm = dnsTxt.match(/([0-9]+)\\s*MS/);
      if (sm && parseFloat(sm[1]) < 0.5 && dm && parseInt(dm[1], 10) < 180) {
        tips.push("Anomali terdeteksi: DNS cepat tapi kecepatan unduh drop (indikasi jalur padat atau pembatasan bandwidth).");
      }
      var bm = sysTxt.match(/BAT\\s*([0-9]+)%/);
      if (bm && parseInt(bm[1], 10) <= 15) {
        tips.push("Baterai rendah (" + bm[1] + "%): penghemat daya HP bisa membatasi performa jaringan & GPS.");
      }
    }

    if (!tips.length) {
      aiBox.innerHTML = "<b>Analisis AI:</b> Jaringan stabil tanpa anomali signifikan (Avg " + avgMs + " ms, Jitter " + jitterMs + " ms, Loss " + lossPct + "%).";
    } else {
      aiBox.innerHTML = "<b>Deteksi Anomali AI:</b> " + tips.join(" ");
    }
  }

  async function runMultiPing() {
    var targets = [
      location.origin + "/?_p=1&t=",
      "https://cloudflare-dns.com/dns-query?name=jokoshot.my.id&type=A&t=",
      "https://earthquake.usgs.gov/earthquakes/feed/v1.0/summary/all_hour.geojson?t=",
      location.origin + "/?_p=2&t=",
      "https://cloudflare-dns.com/dns-query?name=example.com&type=A&t="
    ];

    stBadge.textContent = "Menguji...";
    var okSamples = [];
    var fails = 0;

    for (var i = 0; i < targets.length; i++) {
      var t0 = performance.now();
      try {
        await fetch(targets[i] + Date.now(), {
          mode: targets[i].indexOf(location.origin) === 0 ? "no-cors" : "cors",
          headers: targets[i].indexOf("cloudflare-dns") !== -1 ? { accept: "application/dns-json" } : undefined,
          cache: "no-store"
        });
        var ms = Math.max(1, Math.round(performance.now() - t0));
        okSamples.push(ms);
        history.push(ms);
        if (history.length > 18) history.shift();
        drawSpark(history);
      } catch (_) {
        fails++;
      }
    }

    var lossPct = Math.round((fails / targets.length) * 100);
    document.getElementById("advLoss").textContent = lossPct + "%";

    if (!okSamples.length) {
      document.getElementById("advMin").textContent = "-";
      document.getElementById("advAvg").textContent = "-";
      document.getElementById("advJitter").textContent = "-";
      stBadge.textContent = "Drop";
      analyzeAnomaly(999, 999, lossPct);
      return;
    }

    var minMs = Math.min.apply(null, okSamples);
    var sum = okSamples.reduce(function(a, b) { return a + b; }, 0);
    var avgMs = Math.round(sum / okSamples.length);
    var diffs = 0;
    for (var j = 1; j < okSamples.length; j++) diffs += Math.abs(okSamples[j] - okSamples[j - 1]);
    var jitterMs = okSamples.length > 1 ? Math.round(diffs / (okSamples.length - 1)) : 0;

    document.getElementById("advMin").textContent = minMs;
    document.getElementById("advAvg").textContent = avgMs;
    document.getElementById("advJitter").textContent = jitterMs;
    stBadge.textContent = (lossPct > 0 || jitterMs > 45) ? "Fluktuatif" : "Stabil";
    analyzeAnomaly(avgMs, jitterMs, lossPct);
  }

  document.getElementById("jsAdvRunBtn").addEventListener("click", runMultiPing);

  document.getElementById("jsAdvPinBtn").addEventListener("click", function() {
    var valEl = document.getElementById("valLoc");
    var txt = (valEl && valEl.textContent ? valEl.textContent : "").trim();
    var m = txt.match(/^(-?\\d+\\.\\d+)\\s*,\\s*(-?\\d+\\.\\d+)$/);
    if (!m) {
      aiBox.innerHTML = "<b>Info:</b> Ketuk <b>Ambil Lokasi GPS</b> terlebih dahulu sampai koordinat muncul.";
      return;
    }
    var lat = parseFloat(m[1]), lon = parseFloat(m[2]);
    var quakeNav = document.querySelector(".drawer-item[data-mod=\\"quake\\"]");
    if (quakeNav) quakeNav.click();
    setTimeout(function() {
      var mapEl = document.getElementById("quakeMap");
      if (mapEl && typeof L !== "undefined" && mapEl._leaflet_id) {
        try {
          if (window._jsUserPin && window._jsUserPin.remove) window._jsUserPin.remove();
        } catch (_) {}
      }
      if (typeof L !== "undefined") {
        window.open("https://www.openstreetmap.org/?mlat=" + lat + "&mlon=" + lon + "#map=16/" + lat + "/" + lon, "_blank");
      }
    }, 350);
  });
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
console.log("OK: Fitur analitik canggih & deteksi anomali AI terpasang.");
' "$TARGET"

surge . jokoshot.my.id
