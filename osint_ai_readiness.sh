#!/bin/sh
TARGET="$HOME/jokoshot-web/index.html"
[ -f "$TARGET" ] || { echo "index.html tidak ditemukan"; exit 1; }

node -e '
const fs = require("fs");
const file = process.argv[1];
let html = fs.readFileSync(file, "utf8");

html = html.replace(/<style id="js-osint-ai7-css">[\s\S]*?<\/style>/g, "");
html = html.replace(/<script id="js-osint-ai7-js">[\s\S]*?<\/script>/g, "");

var css = [
  "<style id=\"js-osint-ai7-css\">",
  ".js-ai7-card{grid-column:1/-1;padding:13px;border-radius:14px;background:#081428;border:1px solid rgba(56,189,248,0.62)}",
  ".js-ai7-title{font-size:12px;font-weight:800;color:#7dd3fc;margin-bottom:8px;display:flex;align-items:center;justify-content:space-between;gap:8px;flex-wrap:wrap}",
  ".js-ai7-btn{height:28px;padding:0 11px;border-radius:999px;border:1px solid rgba(56,189,248,0.55);background:#102948;color:#e0f2fe;font-size:11px;font-weight:700;cursor:pointer}",
  "</style>"
].join("\n");

var jsLines = [
  "<script id=\"js-osint-ai7-js\">",
  "(function(){",
  "  var readyOut = \"Tekan Cek Kesiapan AI untuk merangkum indikator layanan publik, konfigurasi DNS/SSL, dan kesiapan perangkat.\";",
  "  function esc(s){",
  "    return String(s || \"\").replace(/&/g,\"&amp;\").replace(/</g,\"&lt;\").replace(/>/g,\"&gt;\");",
  "  }",
  "  function evaluateReadiness(){",
  "    var txt = (document.getElementById(\"jsOsintBody\") || {}).innerText || \"\";",
  "    var services = [];",
  "    if (/https:\\/\\//i.test(txt) || /Terjangkau/i.test(txt)) services.push(\"HTTPS Web (443/TLS)\");",
  "    if (/MX Records:/i.test(txt) && !/MX Records:\\s*-/i.test(txt)) services.push(\"Mail Exchange (SMTP/MX)\");",
  "    if (/NS:/i.test(txt)) services.push(\"Authoritative DNS (NS)\");",
  "    var checks = [];",
  "    checks.push(\"HTTPS: \" + (location.protocol === \"https:\" ? \"OK\" : \"Perlu Aktif\"));",
  "    checks.push(\"DMARC: \" + (/DMARC \\(_dmarc\\):\\s*Tidak ditemukan/i.test(txt) ? \"Belum Ada\" : \"Terdeteksi/Cek\"));",
  "    checks.push(\"CAA SSL: \" + (/CAA Records:\\s*Tidak ada/i.test(txt) ? \"Opsional/Belum\" : \"Terdeteksi/Cek\"));",
  "    var statusLabel = (location.protocol === \"https:\") ? \"TERPANTAU\" : \"PERLU PERHATIAN\";",
  "    readyOut = [",
  "      \"Status Kesiapan: \" + statusLabel,",
  "      \"Indikasi Layanan Publik: \" + (services.length ? services.join(\", \") : \"Belum terdeteksi dari hasil scan saat ini\"),",
  "      \"Checklist Cepat: \" + checks.join(\" | \")",
  "    ].join(\"\\n\");",
  "  }",
  "  function renderAi7(){",
  "    var body = document.getElementById(\"jsOsintBody\");",
  "    if (!body) return;",
  "    var grid = body.querySelector(\".js-osint-grid\");",
  "    if (!grid) return;",
  "    var card = document.getElementById(\"jsOsintAi7Card\");",
  "    if (!card) {",
  "      card = document.createElement(\"div\");",
  "      card.id = \"jsOsintAi7Card\";",
  "      card.className = \"js-ai7-card\";",
  "      grid.appendChild(card);",
  "    }",
  "    card.innerHTML =",
  "      \"<div class=\\\"js-ai7-title\\\"><span>AI SERVICE EXPOSURE & READINESS SUMMARY</span><button type=\\\"button\\\" id=\\\"jsBtnAi7\\\" class=\\\"js-ai7-btn\\\">Cek Kesiapan AI</button></div>\" +",
  "      \"<div id=\\\"jsAi7Box\\\" class=\\\"js-osint-mono\\\">\" + esc(readyOut) + \"</div>\";",
  "    var b = document.getElementById(\"jsBtnAi7\");",
  "    if (b && !b._b) {",
  "      b._b = true;",
  "      b.addEventListener(\"click\", function(){",
  "        evaluateReadiness();",
  "        var box = document.getElementById(\"jsAi7Box\");",
  "        if (box) box.textContent = readyOut;",
  "      });",
  "    }",
  "  }",
  "  setInterval(function(){",
  "    var p = document.getElementById(\"jsOsintPanel\");",
  "    if (p && p.classList.contains(\"open\") && !document.getElementById(\"jsOsintAi7Card\")) renderAi7();",
  "  }, 1200);",
  "})();",
  "</script>"
];

var js = jsLines.join("\n");
if (/<\/head>/i.test(html)) html = html.replace(/<\/head>/i, css + "\n</head>"); else html = css + "\n" + html;
if (/<\/body>/i.test(html)) html = html.replace(/<\/body>/i, js + "\n</body>"); else html = html + "\n" + js;

fs.writeFileSync(file, html, "utf8");
console.log("OK: AI Service Exposure & Readiness Summary terpasang di OSINT LENGKAP.");
' "$TARGET"

surge . jokoshot.my.id
