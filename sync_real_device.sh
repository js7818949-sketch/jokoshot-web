#!/bin/sh
TARGET="$HOME/jokoshot-web/index.html"
[ -f "$TARGET" ] || { echo "index.html tidak ditemukan"; exit 1; }

node -e '
const fs = require("fs");
const file = process.argv[1];
let html = fs.readFileSync(file, "utf8");

html = html.replace(/<script id="js-real-device-sync">[\s\S]*?<\/script>/g, "");

const syncScript = `
<script id="js-real-device-sync">
(function() {
  var watchId = null;

  function setBarVisual(trackId, pct, lvl) {
    var tr = document.getElementById(trackId);
    if (!tr) return;
    var fill = tr.querySelector(".js-flat-fill");
    if (!fill) {
      tr.innerHTML = "";
      fill = document.createElement("div");
      fill.className = "js-flat-fill " + (lvl || "ok");
      var sweep = document.createElement("div");
      sweep.className = "js-flat-sweep";
      fill.appendChild(sweep);
      tr.appendChild(fill);
    }
    var safePct = Math.max(8, Math.min(100, Number(pct) || 15));
    fill.className = "js-flat-fill " + (lvl || "ok");
    fill.style.width = safePct + "%";
  }

  async function refreshRealSystem() {
    var nav = navigator || {};
    var online = Boolean(nav.onLine);
    var batPct = null;
    var charging = false;

    if (typeof nav.getBattery === "function") {
      try {
        var b = await nav.getBattery();
        batPct = Math.round((b.level || 0) * 100);
        charging = Boolean(b.charging);
        if (!b._jsBound) {
          b._jsBound = true;
          b.addEventListener("levelchange", refreshRealSystem);
          b.addEventListener("chargingchange", refreshRealSystem);
        }
      } catch (_) {}
    }

    var sysEl = document.getElementById("valSys");
    var descSys = document.getElementById("descSys");
    if (sysEl && batPct !== null) {
      var baseTxt = (sysEl.textContent || "Perangkat").split(" • Bat ")[0];
      sysEl.textContent = baseTxt + " • Bat " + batPct + "%";
    }
    if (descSys && batPct !== null) {
      var curDesc = descSys.textContent || "";
      if (curDesc.indexOf("Baterai:") === -1) {
        descSys.textContent = "Baterai: " + batPct + "%" + (charging ? " (Charging)" : " (Baterai)") + (curDesc ? (" | " + curDesc) : "");
      }
    }

    if (!online) {
      setBarVisual("trackSys", batPct !== null ? batPct : 20, "bad");
    } else if (batPct !== null) {
      var lvl = batPct <= 15 ? "bad" : (batPct <= 40 ? "warn" : "ok");
      setBarVisual("trackSys", batPct, lvl);
    }
  }

  function refreshRealNetworkState() {
    var online = Boolean(navigator.onLine);
    var conn = navigator.connection || navigator.mozConnection || navigator.webkitConnection || {};
    var eff = (conn.effectiveType || "").toUpperCase();
    var dl = (typeof conn.downlink === "number" && conn.downlink > 0) ? conn.downlink : null;
    var rtt = (typeof conn.rtt === "number" && conn.rtt > 0) ? conn.rtt : null;

    var vConn = document.getElementById("valConnType");
    if (!online) {
      if (vConn) vConn.textContent = "OFFLINE";
      setBarVisual("trackConnType", 12, "bad");
      setBarVisual("trackSpeed", 10, "bad");
      setBarVisual("trackDns", 10, "bad");
      return;
    }

    var pct = 80, lvl = "ok";
    if (eff === "SLOW-2G" || eff === "2G" || (dl !== null && dl < 0.7) || (rtt !== null && rtt > 900)) {
      pct = 26; lvl = "bad";
    } else if (eff === "3G" || (dl !== null && dl < 3) || (rtt !== null && rtt > 350)) {
      pct = 58; lvl = "warn";
    } else if (dl !== null) {
      pct = Math.max(45, Math.min(98, Math.round(dl * 10)));
      lvl = "ok";
    }
    setBarVisual("trackConnType", pct, lvl);
  }

  function syncSpeedAndDnsBars() {
    var spEl = document.getElementById("valSpeed");
    var spTxt = (spEl && spEl.textContent ? spEl.textContent : "").toUpperCase();
    var m = spTxt.match(/([0-9]+(?:\.[0-9]+)?)\s*MBPS/);
    if (m) {
      var mb = parseFloat(m[1]);
      if (mb < 0.5) setBarVisual("trackSpeed", Math.max(12, Math.round(mb * 60)), "bad");
      else if (mb < 3.0) setBarVisual("trackSpeed", Math.min(82, Math.round(35 + mb * 15)), "warn");
      else setBarVisual("trackSpeed", Math.min(98, Math.round(70 + mb * 3)), "ok");
    }

    var dnsEl = document.getElementById("valDns");
    var dnsTxt = (dnsEl && dnsEl.textContent ? dnsEl.textContent : "").toUpperCase();
    var dm = dnsTxt.match(/([0-9]+)\s*MS/);
    if (dm) {
      var ms = parseInt(dm[1], 10);
      if (ms > 700) setBarVisual("trackDns", 24, "bad");
      else if (ms > 250) setBarVisual("trackDns", 58, "warn");
      else setBarVisual("trackDns", Math.max(65, Math.min(96, 100 - Math.round(ms / 4))), "ok");
    }
  }

  function startLiveGpsWatch() {
    if (!navigator.geolocation) return;
    if (watchId !== null) {
      try { navigator.geolocation.clearWatch(watchId); } catch (_) {}
      watchId = null;
    }
    watchId = navigator.geolocation.watchPosition(function(pos) {
      var lat = pos.coords.latitude.toFixed(6);
      var lon = pos.coords.longitude.toFixed(6);
      var acc = Math.round(pos.coords.accuracy || 0);
      var vLoc = document.getElementById("valLoc");
      var dLoc = document.getElementById("descLoc");
      var linkEl = document.getElementById("openMapPosLink");
      if (vLoc) vLoc.textContent = lat + ", " + lon;
      if (dLoc) dLoc.textContent = "GPS Aktif • Akurasi ±" + acc + " m";
      if (linkEl) linkEl.href = "https://www.google.com/maps?q=" + lat + "," + lon;
      var lvl = acc <= 50 ? "ok" : (acc <= 250 ? "warn" : "bad");
      var pct = acc <= 50 ? 94 : (acc <= 250 ? 64 : 30);
      setBarVisual("trackLoc", pct, lvl);
    }, function(err) {
      var vLoc = document.getElementById("valLoc");
      var dLoc = document.getElementById("descLoc");
      var msg = (err && err.code === 1) ? "GPS Ditolak/Off" : "GPS Belum Aktif";
      if (vLoc) vLoc.textContent = msg;
      if (dLoc) dLoc.textContent = (err && err.message) ? err.message : "Aktifkan izin lokasi di browser/perangkat";
      setBarVisual("trackLoc", 20, "bad");
    }, { enableHighAccuracy: true, timeout: 12000, maximumAge: 2000 });
  }

  var btnGps = document.getElementById("reqLocBtn");
  if (btnGps) {
    btnGps.addEventListener("click", startLiveGpsWatch);
  }
  var btnScan = document.getElementById("runNetBtn");
  if (btnScan) {
    btnScan.addEventListener("click", function() {
      setTimeout(function() {
        refreshRealNetworkState();
        syncSpeedAndDnsBars();
        refreshRealSystem();
      }, 600);
      setTimeout(function() {
        refreshRealNetworkState();
        syncSpeedAndDnsBars();
        refreshRealSystem();
      }, 1800);
    });
  }

  window.addEventListener("online", function() {
    refreshRealNetworkState();
    refreshRealSystem();
  });
  window.addEventListener("offline", function() {
    refreshRealNetworkState();
    refreshRealSystem();
  });
  var connObj = navigator.connection || navigator.mozConnection || navigator.webkitConnection;
  if (connObj && typeof connObj.addEventListener === "function") {
    connObj.addEventListener("change", refreshRealNetworkState);
  }

  refreshRealNetworkState();
  syncSpeedAndDnsBars();
  refreshRealSystem();
  setInterval(function() {
    refreshRealNetworkState();
    syncSpeedAndDnsBars();
    refreshRealSystem();
  }, 1500);
})();
</script>
`;

if (/<\/body>/i.test(html)) {
  html = html.replace(/<\/body>/i, syncScript + "\n</body>");
} else {
  html = html + "\n" + syncScript;
}

fs.writeFileSync(file, html, "utf8");
console.log("OK: Sinkronisasi kondisi perangkat asli terpasang.");
' "$TARGET"

surge . jokoshot.my.id
