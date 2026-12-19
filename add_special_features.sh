#!/bin/sh
TARGET="$HOME/jokoshot-web/index.html"
[ -f "$TARGET" ] || { echo "index.html tidak ditemukan"; exit 1; }

node -e '
const fs = require("fs");
const file = process.argv[1];
let html = fs.readFileSync(file, "utf8");

html = html.replace(/<style id="js-special-diag-css">[\s\S]*?<\/style>/g, "");
html = html.replace(/<script id="js-special-diag-js">[\s\S]*?<\/script>/g, "");

const css = `
<style id="js-special-diag-css">
  .js-sp-panel {
    margin-top: 8px;
    margin-bottom: 10px;
    padding: 10px 12px;
    border-radius: 14px;
    background: var(--bg-sub);
    border: 1px solid var(--border-line);
    display: flex;
    flex-direction: column;
    gap: 8px;
  }
  .js-sp-top {
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 8px;
    flex-wrap: wrap;
  }
  .js-sp-grade {
    font-size: 12px;
    font-weight: 900;
    padding: 4px 10px;
    border-radius: 999px;
    letter-spacing: 0.3px;
  }
  .js-sp-grade.ok { background: rgba(34,197,94,0.18); color: #22c55e; border: 1px solid rgba(34,197,94,0.45); }
  .js-sp-grade.warn { background: rgba(234,179,8,0.18); color: #eab308; border: 1px solid rgba(234,179,8,0.45); }
  .js-sp-grade.bad { background: rgba(239,68,68,0.18); color: #ef4444; border: 1px solid rgba(239,68,68,0.45); }
  .js-sp-alert {
    display: none;
    padding: 8px 10px;
    border-radius: 10px;
    background: rgba(239,68,68,0.16);
    border: 1px solid rgba(239,68,68,0.5);
    color: #fca5a5;
    font-size: 11.5px;
    font-weight: 700;
    line-height: 1.4;
  }
  .js-sp-alert.show { display: block; }
  .js-sp-actions { display: flex; gap: 8px; flex-wrap: wrap; }
  .js-sp-btn {
    height: 30px;
    padding: 0 11px;
    border-radius: 999px;
    border: 1px solid var(--border-line);
    background: var(--bg-card);
    color: var(--text-main);
    font-size: 11px;
    font-weight: 700;
    cursor: pointer;
  }
  .js-sp-btn.active {
    border-color: #22c55e;
    color: #22c55e;
    background: rgba(34,197,94,0.14);
  }
</style>
`;

const js = `
<script id="js-special-diag-js">
(function() {
  var grid = document.querySelector("#mod-network .net-spec-grid");
  if (!grid || document.getElementById("jsSpecialPanel")) return;

  var panel = document.createElement("div");
  panel.id = "jsSpecialPanel";
  panel.className = "js-sp-panel";
  panel.innerHTML =
    "<div class=\\"js-sp-top\\">" +
      "<span style=\\"font-size:11.5px;font-weight:800;color:var(--text-main);\\">Skor Kualitas Koneksi</span>" +
      "<span id=\\"jsSpGrade\\" class=\\"js-sp-grade warn\\">Menilai...</span>" +
    "</div>" +
    "<div id=\\"jsSpAlert\\" class=\\"js-sp-alert\\"></div>" +
    "<div class=\\"js-sp-actions\\">" +
      "<button type=\\"button\\" id=\\"jsSpCopyBtn\\" class=\\"js-sp-btn\\">Salin Laporan</button>" +
      "<button type=\\"button\\" id=\\"jsSpAutoBtn\\" class=\\"js-sp-btn\\">Auto-Scan 15d: OFF</button>" +
    "</div>";

  grid.parentNode.insertBefore(panel, grid);

  var gradeEl = document.getElementById("jsSpGrade");
  var alertEl = document.getElementById("jsSpAlert");
  var copyBtn = document.getElementById("jsSpCopyBtn");
  var autoBtn = document.getElementById("jsSpAutoBtn");
  var autoTimer = null;

  function txt(id) {
    var el = document.getElementById(id);
    return el && el.textContent ? el.textContent.trim() : "-";
  }

  function evaluateSpecial() {
    var isOnline = Boolean(navigator.onLine);
    var sp = txt("valSpeed").toUpperCase();
    var dn = txt("valDns").toUpperCase();
    var warnings = [];
    var score = 100;

    if (!isOnline) {
      score = 0;
      warnings.push("Koneksi terputus (OFFLINE / mode pesawat aktif).");
    } else {
      var m = sp.match(/([0-9]+(?:\\.[0-9]+)?)\\s*MBPS/);
      if (sp.indexOf("0 MBPS") !== -1 || sp.indexOf("GAGAL") !== -1) {
        score -= 55;
        warnings.push("Kecepatan internet drop / gagal diuji.");
      } else if (m) {
        var mb = parseFloat(m[1]);
        if (mb < 0.5) {
          score -= 40;
          warnings.push("Kecepatan sangat rendah (" + mb.toFixed(2) + " Mbps).");
        } else if (mb < 3.0) {
          score -= 18;
        }
      }

      var dm = dn.match(/([0-9]+)\\s*MS/);
      if (dn.indexOf("GAGAL") !== -1) {
        score -= 35;
        warnings.push("DNS server tidak merespon.");
      } else if (dm) {
        var ms = parseInt(dm[1], 10);
        if (ms > 700) {
          score -= 30;
          warnings.push("Latensi DNS tinggi (" + ms + " ms).");
        } else if (ms > 250) {
          score -= 12;
        }
      }
    }

    score = Math.max(0, Math.min(100, score));
    if (score >= 75) {
      gradeEl.className = "js-sp-grade ok";
      gradeEl.textContent = "OPTIMAL (" + score + "/100)";
    } else if (score >= 45) {
      gradeEl.className = "js-sp-grade warn";
      gradeEl.textContent = "PERLU PERHATIAN (" + score + "/100)";
    } else {
      gradeEl.className = "js-sp-grade bad";
      gradeEl.textContent = "KRITIS / DROP (" + score + "/100)";
    }

    if (warnings.length) {
      alertEl.className = "js-sp-alert show";
      alertEl.textContent = "Peringatan: " + warnings.join(" ");
    } else {
      alertEl.className = "js-sp-alert";
      alertEl.textContent = "";
    }
  }

  copyBtn.addEventListener("click", function() {
    var report = [
      "=== LAPORAN DIAGNOSTIK JOKOSHOT ===",
      "Waktu: " + new Date().toLocaleString("id-ID"),
      "Skor: " + gradeEl.textContent,
      "1. Jaringan: " + txt("valConnType") + " (" + txt("descConnType") + ")",
      "2. Kecepatan: " + txt("valSpeed") + " (" + txt("descSpeed") + ")",
      "3. DNS & Server: " + txt("valDns") + " (" + txt("descDns") + ")",
      "4. Lokasi: " + txt("valLoc") + " (" + txt("descLoc") + ")",
      "5. Sistem: " + txt("valSys") + " (" + txt("descSys") + ")"
    ].join("\\n");

    if (navigator.clipboard && navigator.clipboard.writeText) {
      navigator.clipboard.writeText(report).then(function() {
        copyBtn.textContent = "Tersalin!";
        setTimeout(function() { copyBtn.textContent = "Salin Laporan"; }, 1800);
      }).catch(function() {
        copyBtn.textContent = "Gagal salin";
        setTimeout(function() { copyBtn.textContent = "Salin Laporan"; }, 1800);
      });
    }
  });

  autoBtn.addEventListener("click", function() {
    if (autoTimer) {
      clearInterval(autoTimer);
      autoTimer = null;
      autoBtn.classList.remove("active");
      autoBtn.textContent = "Auto-Scan 15d: OFF";
    } else {
      var scanBtn = document.getElementById("runNetBtn");
      autoBtn.classList.add("active");
      autoBtn.textContent = "Auto-Scan 15d: ON";
      autoTimer = setInterval(function() {
        if (scanBtn) scanBtn.click();
        evaluateSpecial();
      }, 15000);
    }
  });

  evaluateSpecial();
  setInterval(evaluateSpecial, 1200);
  window.addEventListener("online", evaluateSpecial);
  window.addEventListener("offline", evaluateSpecial);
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
console.log("OK: Fitur khusus diagnostik terpasang.");
' "$TARGET"

surge . jokoshot.my.id
