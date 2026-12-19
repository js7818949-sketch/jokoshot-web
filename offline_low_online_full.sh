#!/bin/sh
TARGET="$HOME/jokoshot-web/index.html"
[ -f "$TARGET" ] || { echo "index.html tidak ditemukan"; exit 1; }

node -e '
const fs = require("fs");
const file = process.argv[1];
let html = fs.readFileSync(file, "utf8");

html = html.replace(/<script id="js-online-full-offline-low">[\s\S]*?<\/script>/g, "");

const patchScript = `
<script id="js-online-full-offline-low">
(function() {
  var netTracks = ["trackConnType", "trackSpeed", "trackDns"];

  function getFill(trackId) {
    var tr = document.getElementById(trackId);
    if (!tr) return null;
    var fill = tr.querySelector(".js-flat-fill");
    if (!fill) {
      tr.innerHTML = "";
      fill = document.createElement("div");
      fill.className = "js-flat-fill ok";
      tr.appendChild(fill);
    }
    return fill;
  }

  function applyOnlineFullOfflineLow() {
    var isOnline = Boolean(navigator.onLine);

    if (!isOnline) {
      netTracks.forEach(function(tid, idx) {
        var f = getFill(tid);
        if (!f) return;
        f.className = "js-flat-fill bad";
        f.style.width = (12 + idx * 3) + "%";
        f.style.opacity = "0.75";
      });
      return;
    }

    // Saat online: full 100% jika kondisi stabil/optimal, atau turun ke kuning/merah jika ada drop/lemah
    var cEl = document.getElementById("valConnType");
    var cTxt = (cEl && cEl.textContent ? cEl.textContent : "").toUpperCase();
    var cFill = getFill("trackConnType");
    if (cFill) {
      cFill.style.opacity = "1";
      if (cTxt.indexOf("OFFLINE") !== -1 || cTxt.indexOf("TERPUTUS") !== -1 || cTxt.indexOf("SLOW-2G") !== -1 || cTxt.indexOf("2G") !== -1) {
        cFill.className = "js-flat-fill bad";
        cFill.style.width = "22%";
      } else if (cTxt.indexOf("3G") !== -1) {
        cFill.className = "js-flat-fill warn";
        cFill.style.width = "60%";
      } else {
        cFill.className = "js-flat-fill ok";
        cFill.style.width = "100%";
      }
    }

    var sEl = document.getElementById("valSpeed");
    var sTxt = (sEl && sEl.textContent ? sEl.textContent : "").toUpperCase();
    var sFill = getFill("trackSpeed");
    if (sFill) {
      sFill.style.opacity = "1";
      var sm = sTxt.match(/([0-9]+(?:\.[0-9]+)?)\s*MBPS/);
      if (sTxt.indexOf("0 MBPS") !== -1 || sTxt.indexOf("GAGAL") !== -1 || sTxt.indexOf("DROP") !== -1) {
        sFill.className = "js-flat-fill bad";
        sFill.style.width = "16%";
      } else if (sm) {
        var mb = parseFloat(sm[1]);
        if (mb < 0.5) {
          sFill.className = "js-flat-fill bad";
          sFill.style.width = "28%";
        } else if (mb < 3.0) {
          sFill.className = "js-flat-fill warn";
          sFill.style.width = "68%";
        } else {
          sFill.className = "js-flat-fill ok";
          sFill.style.width = "100%";
        }
      } else {
        sFill.className = "js-flat-fill ok";
        sFill.style.width = "100%";
      }
    }

    var dEl = document.getElementById("valDns");
    var dTxt = (dEl && dEl.textContent ? dEl.textContent : "").toUpperCase();
    var dFill = getFill("trackDns");
    if (dFill) {
      dFill.style.opacity = "1";
      var dm = dTxt.match(/([0-9]+)\s*MS/);
      if (dTxt.indexOf("GAGAL") !== -1) {
        dFill.className = "js-flat-fill bad";
        dFill.style.width = "18%";
      } else if (dm) {
        var ms = parseInt(dm[1], 10);
        if (ms > 700) {
          dFill.className = "js-flat-fill bad";
          dFill.style.width = "28%";
        } else if (ms > 250) {
          dFill.className = "js-flat-fill warn";
          dFill.style.width = "65%";
        } else {
          dFill.className = "js-flat-fill ok";
          dFill.style.width = "100%";
        }
      } else {
        dFill.className = "js-flat-fill ok";
        dFill.style.width = "100%";
      }
    }
  }

  applyOnlineFullOfflineLow();
  setInterval(applyOnlineFullOfflineLow, 500);
  window.addEventListener("online", applyOnlineFullOfflineLow);
  window.addEventListener("offline", applyOnlineFullOfflineLow);
})();
</script>
`;

if (/<\/body>/i.test(html)) {
  html = html.replace(/<\/body>/i, patchScript + "\n</body>");
} else {
  html = html + "\n" + patchScript;
}

fs.writeFileSync(file, html, "utf8");
console.log("OK: Indikator turun saat offline & full saat online terpasang.");
' "$TARGET"

surge . jokoshot.my.id
