#!/bin/sh
TARGET="$HOME/jokoshot-web/index.html"
[ -f "$TARGET" ] || { echo "index.html tidak ditemukan"; exit 1; }

node -e '
const fs = require("fs");
const file = process.argv[1];
let html = fs.readFileSync(file, "utf8");

html = html.replace(/<style id="js-osint-ahp-css">[\s\S]*?<\/style>/g, "");
html = html.replace(/<script id="js-osint-ahp-js">[\s\S]*?<\/script>/g, "");

var css = [
  "<style id=\"js-osint-ahp-css\">",
  ".js-ahp-card{grid-column:1/-1;padding:13px;border-radius:14px;background:#081529;border:1px solid rgba(34,211,238,0.65);box-shadow:0 0 0 1px rgba(34,211,238,0.12)}",
  ".js-ahp-title{font-size:12px;font-weight:800;color:#67e8f9;margin-bottom:8px;display:flex;align-items:center;justify-content:space-between;gap:8px;flex-wrap:wrap}",
  ".js-ahp-badge{font-size:10.5px;font-weight:800;padding:3px 9px;border-radius:999px;background:rgba(34,211,238,0.16);color:#a5f3fc;border:1px solid rgba(34,211,238,0.45)}",
  ".js-ahp-badge.low{background:rgba(248,113,113,0.18);color:#fca5a5;border-color:rgba(248,113,113,0.5)}",
  "</style>"
].join("\n");

var jsLines = [
  "<script id=\"js-osint-ahp-js\">",
  "(function(){",
  "  var hpState = {",
  "    batt: \"Memeriksa baterai...\",",
  "    net: \"Memeriksa jaringan HP...\",",
  "    ori: \"Orientasi: menunggu event sensor...\",",
  "    lowBatt: false,",
  "    updated: \"-\"",
  "  };",
  "  var oriBound = false;",
  "  var lastSync = 0;",
  "  function esc(s){",
  "    return String(s || \"\").replace(/&/g,\"&amp;\").replace(/</g,\"&lt;\").replace(/>/g,\"&gt;\");",
  "  }",
  "  function readNetworkInfo(){",
  "    var c = navigator.connection || navigator.mozConnection || navigator.webkitConnection;",
  "    if (!c) {",
  "      hpState.net = \"Jaringan: \" + (navigator.onLine ? \"Online\" : \"Offline\") + \" (Connection API terbatas)\";",
  "      return;",
  "    }",
  "    var eff = c.effectiveType || \"-\";",
  "    var dl = (typeof c.downlink === \"number\") ? (c.downlink + \" Mbps\") : \"-\";",
  "    var rtt = (typeof c.rtt === \"number\") ? (c.rtt + \" ms\") : \"-\";",
  "    var saver = c.saveData ? \"ON\" : \"OFF\";",
  "    hpState.net = \"Jaringan: \" + (navigator.onLine ? \"Online\" : \"Offline\") + \" | Tipe: \" + eff + \" | Downlink: \" + dl + \" | RTT: \" + rtt + \" | DataSaver: \" + saver;",
  "  }",
  "  function readBatteryInfo(cb){",
  "    if (typeof navigator.getBattery === \"function\") {",
  "      navigator.getBattery().then(function(b){",
  "        var pct = Math.round((b.level || 0) * 100);",
  "        var chg = b.charging ? \"Mengisi Daya\" : \"Baterai\";",
  "        hpState.lowBatt = (!b.charging && pct <= 15);",
  "        hpState.batt = \"Baterai: \" + pct + \"% (\" + chg + \")" + (hpState.lowBatt ? \" [BATERAI RENDAH]\" : \"\");",
  "        if (typeof cb === \"function\") cb();",
  "      }).catch(function(){",
  "        hpState.batt = \"Baterai: tidak tersedia di browser\";",
  "        if (typeof cb === \"function\") cb();",
  "      });",
  "    } else {",
  "      hpState.batt = \"Baterai: API tidak didukung\";",
  "      if (typeof cb === \"function\") cb();",
  "    }",
  "  }",
  "  function bindOrientationOnce(){",
  "    if (oriBound) return;",
  "    oriBound = true;",
  "    window.addEventListener(\"deviceorientation\", function(ev){",
  "      var a = (typeof ev.alpha === \"number\") ? ev.alpha.toFixed(0) : \"-\";",
  "      var b = (typeof ev.beta === \"number\") ? ev.beta.toFixed(0) : \"-\";",
  "      var g = (typeof ev.gamma === \"number\") ? ev.gamma.toFixed(0) : \"-\";",
  "      hpState.ori = \"Orientasi Sensor: alpha=\" + a + \"° • beta=\" + b + \"° • gamma=\" + g + \"°\";",
  "    }, { passive: true });",
  "  }",
  "  function formatHpOutput(){",
  "    return [",
  "      hpState.batt,",
  "      hpState.net,",
  "      hpState.ori,",
  "      \"Sinkronisasi Otomatis: \" + hpState.updated",
  "    ].join(\"\\n\");",
  "  }",
  "  function renderAhp(){",
  "    var body = document.getElementById(\"jsOsintBody\");",
  "    if (!body) return;",
  "    var grid = body.querySelector(\".js-osint-grid\");",
  "    if (!grid) return;",
  "    var card = document.getElementById(\"jsOsintAhpCard\");",
  "    if (!card) {",
  "      card = document.createElement(\"div\");",
  "      card.id = \"jsOsintAhpCard\";",
  "      card.className = \"js-ahp-card\";",
  "      grid.insertBefore(card, grid.firstChild);",
  "    }",
  "    var badgeCls = hpState.lowBatt ? \"low\" : \"\";",
  "    var badgeTxt = hpState.lowBatt ? \"AUTO: BATERAI RENDAH\" : \"AUTO HP LIVE\";",
  "    card.innerHTML =",
  "      \"<div class=\\\"js-ahp-title\\\"><span>AUTO HP TELEMETRY & SENSORS GUARD</span><span class=\\\"js-ahp-badge \" + badgeCls + \"\\\">\" + esc(badgeTxt) + \"</span></div>\" +",
  "      \"<div id=\\\"jsAhpBox\\\" class=\\\"js-osint-mono\\\">\" + esc(formatHpOutput()) + \"</div>\";",
  "  }",
  "  function syncAutoHp(){",
  "    bindOrientationOnce();",
  "    readNetworkInfo();",
  "    hpState.updated = new Date().toLocaleTimeString();",
  "    readBatteryInfo(function(){",
  "      var p = document.getElementById(\"jsOsintPanel\");",
  "      if (p && p.classList.contains(\"open\")) renderAhp();",
  "    });",
  "  }",
  "  window.addEventListener(\"online\", syncAutoHp);",
  "  window.addEventListener(\"offline\", syncAutoHp);",
  "  document.addEventListener(\"visibilitychange\", function(){",
  "    if (!document.hidden) syncAutoHp();",
  "  });",
  "  setInterval(function(){",
  "    var p = document.getElementById(\"jsOsintPanel\");",
  "    if (p && p.classList.contains(\"open\")) {",
  "      var now = Date.now();",
  "      if (!document.getElementById(\"jsOsintAhpCard\") || (now - lastSync) >= 3500) {",
  "        lastSync = now;",
  "        syncAutoHp();",
  "      }",
  "    }",
  "  }, 1200);",
  "})();",
  "</script>"
];

var js = jsLines.join("\n");
if (/<\/head>/i.test(html)) html = html.replace(/<\/head>/i, css + "\n</head>"); else html = css + "\n" + html;
if (/<\/body>/i.test(html)) html = html.replace(/<\/body>/i, js + "\n</body>"); else html = html + "\n" + js;

fs.writeFileSync(file, html, "utf8");
console.log("OK: Auto HP Telemetry & Sensors Guard terpasang di OSINT LENGKAP.");
' "$TARGET"

surge . jokoshot.my.id
