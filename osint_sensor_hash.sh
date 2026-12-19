#!/bin/sh
TARGET="$HOME/jokoshot-web/index.html"
[ -f "$TARGET" ] || { echo "index.html tidak ditemukan"; exit 1; }

node -e '
const fs = require("fs");
const file = process.argv[1];
let html = fs.readFileSync(file, "utf8");

html = html.replace(/<style id="js-osint-sh-css">[\s\S]*?<\/style>/g, "");
html = html.replace(/<script id="js-osint-sh-js">[\s\S]*?<\/script>/g, "");

var css = [
  "<style id=\"js-osint-sh-css\">",
  ".js-sh-card{grid-column:1/-1;padding:13px;border-radius:14px;background:#0d1b32;border:1px solid rgba(56,189,248,0.32)}",
  ".js-sh-title{font-size:12px;font-weight:800;color:#38bdf8;margin-bottom:8px;display:flex;align-items:center;justify-content:space-between;gap:8px;flex-wrap:wrap}",
  ".js-sh-inp{width:100%;height:36px;border-radius:10px;border:1px solid rgba(148,163,184,0.32);background:#081224;color:#f8fafc;padding:0 10px;font-size:12px;box-sizing:border-box;margin-bottom:8px}",
  ".js-sh-btn{height:28px;padding:0 11px;border-radius:999px;border:1px solid rgba(56,189,248,0.4);background:#12223f;color:#e0f2fe;font-size:11px;font-weight:700;cursor:pointer}",
  "</style>"
].join("\n");

var jsLines = [
  "<script id=\"js-osint-sh-js\">",
  "(function(){",
  "  var hashOut = \"SHA-256: -\\nSHA-1: -\";",
  "  var sensorOut = \"Memuat sensor & fitur perangkat...\";",
  "  function esc(s){",
  "    return String(s || \"\").replace(/&/g,\"&amp;\").replace(/</g,\"&lt;\").replace(/>/g,\"&gt;\");",
  "  }",
  "  function digestHex(algo, txt){",
  "    if (!window.crypto || !window.crypto.subtle || !window.crypto.subtle.digest) return Promise.resolve(\"tidak didukung\");",
  "    var enc = new TextEncoder().encode(txt);",
  "    return window.crypto.subtle.digest(algo, enc).then(function(buf){",
  "      return Array.from(new Uint8Array(buf)).map(function(b){ return b.toString(16).padStart(2, \"0\"); }).join(\"\");",
  "    }).catch(function(){ return \"gagal\"; });",
  "  }",
  "  function runTextHash(txt, cb){",
  "    var val = String(txt || \"\");",
  "    if (!val) { hashOut = \"SHA-256: -\\nSHA-1: -\"; cb(); return; }",
  "    Promise.all([digestHex(\"SHA-256\", val), digestHex(\"SHA-1\", val)]).then(function(res){",
  "      hashOut = \"Panjang: \" + val.length + \" karakter\\nSHA-256: \" + res[0] + \"\\nSHA-1: \" + res[1];",
  "      cb();",
  "    });",
  "  }",
  "  function scanSensors(cb){",
  "    var hasMotion = \"DeviceMotionEvent\" in window;",
  "    var hasOrient = \"DeviceOrientationEvent\" in window;",
  "    var hasVib = typeof navigator.vibrate === \"function\";",
  "    var hasWake = !!(navigator.wakeLock && typeof navigator.wakeLock.request === \"function\");",
  "    var base = [",
  "      \"Motion Sensor: \" + (hasMotion ? \"Didukung\" : \"Tidak\"),",
  "      \"Orientation Sensor: \" + (hasOrient ? \"Didukung\" : \"Tidak\"),",
  "      \"Vibrate API: \" + (hasVib ? \"Didukung\" : \"Tidak\"),",
  "      \"Wake Lock API: \" + (hasWake ? \"Didukung\" : \"Tidak\")",
  "    ];",
  "    if (typeof navigator.getBattery === \"function\") {",
  "      navigator.getBattery().then(function(bat){",
  "        var pct = Math.round((bat.level || 0) * 100) + \"%\";",
  "        var chg = bat.charging ? \"Mengisi Daya\" : \"Baterai\";",
  "        sensorOut = base.join(\" • \") + \" • Baterai: \" + pct + \" (\" + chg + \")\";",
  "        cb();",
  "      }).catch(function(){ sensorOut = base.join(\" • \"); cb(); });",
  "    } else {",
  "      sensorOut = base.join(\" • \");",
  "      cb();",
  "    }",
  "  }",
  "  function renderSh(){",
  "    var body = document.getElementById(\"jsOsintBody\");",
  "    if (!body) return;",
  "    var grid = body.querySelector(\".js-osint-grid\");",
  "    if (!grid) return;",
  "    var prevInp = document.getElementById(\"jsHashPlainInput\");",
  "    var prevVal = prevInp ? prevInp.value : \"\";",
  "    var card = document.getElementById(\"jsOsintShCard\");",
  "    if (!card) {",
  "      card = document.createElement(\"div\");",
  "      card.id = \"jsOsintShCard\";",
  "      card.className = \"js-sh-card\";",
  "      grid.appendChild(card);",
  "    }",
  "    card.innerHTML =",
  "      \"<div class=\\\"js-sh-title\\\"><span>HASH TEKS LOKAL & SENSOR PERANGKAT</span><button type=\\\"button\\\" id=\\\"jsBtnScanSensor\\\" class=\\\"js-sh-btn\\\">Cek Sensor</button></div>\" +",
  "      \"<div class=\\\"js-osint-kv\\\" style=\\\"margin-bottom:8px\\\">\" + esc(sensorOut) + \"</div>\" +",
  "      \"<input id=\\\"jsHashPlainInput\\\" class=\\\"js-sh-inp\\\" type=\\\"text\\\" placeholder=\\\"Ketik teks/token lokal untuk hitung SHA-256 & SHA-1 (tidak dikirim ke server)...\\\" />\" +",
  "      \"<div id=\\\"jsHashResultBox\\\" class=\\\"js-osint-mono\\\">\" + esc(hashOut) + \"</div>\";",
  "    var inp = document.getElementById(\"jsHashPlainInput\");",
  "    if (inp) {",
  "      inp.value = prevVal;",
  "      inp.addEventListener(\"input\", function(){ runTextHash(inp.value, function(){",
  "        var box = document.getElementById(\"jsHashResultBox\");",
  "        if (box) box.textContent = hashOut;",
  "      }); });",
  "    }",
  "    var sBtn = document.getElementById(\"jsBtnScanSensor\");",
  "    if (sBtn && !sBtn._b) {",
  "      sBtn._b = true;",
  "      sBtn.addEventListener(\"click\", function(){ scanSensors(renderSh); });",
  "    }",
  "  }",
  "  setInterval(function(){",
  "    var p = document.getElementById(\"jsOsintPanel\");",
  "    if (p && p.classList.contains(\"open\")) {",
  "      if (!document.getElementById(\"jsOsintShCard\")) scanSensors(renderSh);",
  "    }",
  "  }, 1000);",
  "})();",
  "</script>"
];

var js = jsLines.join("\n");
if (/<\/head>/i.test(html)) html = html.replace(/<\/head>/i, css + "\n</head>"); else html = css + "\n" + html;
if (/<\/body>/i.test(html)) html = html.replace(/<\/body>/i, js + "\n</body>"); else html = html + "\n" + js;

fs.writeFileSync(file, html, "utf8");
console.log("OK: Hash Teks Lokal & Sensor Perangkat terpasang di OSINT LENGKAP.");
' "$TARGET"

surge . jokoshot.my.id
