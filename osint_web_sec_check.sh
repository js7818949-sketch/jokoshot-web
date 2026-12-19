#!/bin/sh
TARGET="$HOME/jokoshot-web/index.html"
[ -f "$TARGET" ] || { echo "index.html tidak ditemukan"; exit 1; }

node -e '
const fs = require("fs");
const file = process.argv[1];
let html = fs.readFileSync(file, "utf8");

html = html.replace(/<style id="js-osint-websec-css">[\s\S]*?<\/style>/g, "");
html = html.replace(/<script id="js-osint-websec-js">[\s\S]*?<\/script>/g, "");

var css = [
  "<style id=\"js-osint-websec-css\">",
  ".js-ws-card{grid-column:1/-1;padding:13px;border-radius:14px;background:#081529;border:1px solid rgba(56,189,248,0.62)}",
  ".js-ws-title{font-size:12px;font-weight:800;color:#7dd3fc;margin-bottom:8px;display:flex;align-items:center;justify-content:space-between;gap:8px;flex-wrap:wrap}",
  ".js-ws-btn{height:28px;padding:0 11px;border-radius:999px;border:1px solid rgba(56,189,248,0.55);background:#102948;color:#e0f2fe;font-size:11px;font-weight:700;cursor:pointer}",
  "</style>"
].join("\n");

var jsLines = [
  "<script id=\"js-osint-websec-js\">",
  "(function(){",
  "  var webSecOut = \"Tekan Cek Website untuk memeriksa HTTPS, RTT, DMARC, SPF, CAA, dan DNSSEC domain target.\";",
  "  function esc(s){",
  "    return String(s || \"\").replace(/&/g,\"&amp;\").replace(/</g,\"&lt;\").replace(/>/g,\"&gt;\");",
  "  }",
  "  function targetDomain(){",
  "    var el = document.getElementById(\"jsOsintQuery\");",
  "    var raw = (el && el.value) || \"jokoshot.my.id\";",
  "    return raw.replace(/^https?:\\/\\//i, \"\").split(\"/\")[0].split(\"?\")[0].split(\":\")[0].trim().toLowerCase() || \"jokoshot.my.id\";",
  "  }",
  "  function dohLookup(name, type){",
  "    return fetch(\"https://cloudflare-dns.com/dns-query?name=\" + encodeURIComponent(name) + \"&type=\" + type, {",
  "      headers: { \"Accept\": \"application/dns-json\" }",
  "    }).then(function(r){ return r.ok ? r.json() : null; }).catch(function(){ return null; });",
  "  }",
  "  function probeHttps(host){",
  "    var t0 = Date.now();",
  "    return fetch(\"https://\" + host, { mode: \"no-cors\", cache: \"no-store\" })",
  "      .then(function(){ return { ok: true, ms: Date.now() - t0 }; })",
  "      .catch(function(){ return { ok: false, ms: Date.now() - t0 }; });",
  "  }",
  "  function runWebSecurityAudit(cb){",
  "    var host = targetDomain();",
  "    webSecOut = \"Memeriksa keamanan website untuk \" + host + \"...\";",
  "    cb();",
  "    Promise.all([",
  "      probeHttps(host),",
  "      dohLookup(host, \"TXT\"),",
  "      dohLookup(\"_dmarc.\" + host, \"TXT\"),",
  "      dohLookup(host, \"CAA\"),",
  "      dohLookup(host, \"DNSKEY\")",
  "    ]).then(function(res){",
  "      var hp = res[0] || { ok: false, ms: 0 };",
  "      var txtAns = (res[1] && Array.isArray(res[1].Answer)) ? res[1].Answer.map(function(x){ return x.data; }).filter(Boolean) : [];",
  "      var dmAns = (res[2] && Array.isArray(res[2].Answer)) ? res[2].Answer.map(function(x){ return x.data; }).filter(Boolean) : [];",
  "      var caaAns = (res[3] && Array.isArray(res[3].Answer)) ? res[3].Answer.map(function(x){ return x.data; }).filter(Boolean) : [];",
  "      var dkAns = (res[4] && Array.isArray(res[4].Answer)) ? res[4].Answer.map(function(x){ return x.data; }).filter(Boolean) : [];",
  "      var hasSpf = txtAns.some(function(t){ return /v=spf1/i.test(t); });",
  "      var hasDmarc = dmAns.length > 0;",
  "      var hasCaa = caaAns.length > 0;",
  "      var hasDnssec = dkAns.length > 0 || !!(res[4] && res[4].AD);",
  "      var pts = 0;",
  "      if (hp.ok) pts += 35;",
  "      if (hasSpf) pts += 20;",
  "      if (hasDmarc) pts += 20;",
  "      if (hasCaa) pts += 10;",
  "      if (hasDnssec) pts += 15;",
  "      var notes = [];",
  "      if (!hp.ok) notes.push(\"HTTPS tidak merespons langsung dari browser\");",
  "      if (!hasSpf) notes.push(\"SPF belum ada\");",
  "      if (!hasDmarc) notes.push(\"DMARC belum ada\");",
  "      if (!hasCaa) notes.push(\"CAA belum diset\");",
  "      webSecOut = [",
  "        \"Website Target: \" + host + \" | Skor Postur: \" + pts + \"/100\",",
  "        \"HTTPS Endpoint: \" + (hp.ok ? (\"Terjangkau (~\" + hp.ms + \" ms)\") : (\"Tidak terjangkau (~\" + hp.ms + \" ms)\")),",
  "        \"SPF / DMARC: \" + (hasSpf ? \"SPF OK\" : \"SPF -\") + \" | \" + (hasDmarc ? \"DMARC OK\" : \"DMARC -\"),",
  "        \"CAA / DNSSEC: \" + (hasCaa ? \"CAA OK\" : \"CAA -\") + \" | \" + (hasDnssec ? \"DNSSEC OK\" : \"DNSSEC -\"),",
  "        \"Catatan: \" + (notes.length ? notes.join(\", \") : \"Konfigurasi dasar HTTPS, DNS email, dan keamanan domain lengkap\")",
  "      ].join(\"\\n\");",
  "      cb();",
  "    });",
  "  }",
  "  function renderWebSec(){",
  "    var body = document.getElementById(\"jsOsintBody\");",
  "    if (!body) return;",
  "    var grid = body.querySelector(\".js-osint-grid\");",
  "    if (!grid) return;",
  "    var card = document.getElementById(\"jsOsintWebSecCard\");",
  "    if (!card) {",
  "      card = document.createElement(\"div\");",
  "      card.id = \"jsOsintWebSecCard\";",
  "      card.className = \"js-ws-card\";",
  "      grid.insertBefore(card, grid.firstChild);",
  "    }",
  "    card.innerHTML =",
  "      \"<div class=\\\"js-ws-title\\\"><span>WEB SECURITY CHECKER (HTTPS • DNS AUTH • CAA • DNSSEC)</span><button type=\\\"button\\\" id=\\\"jsBtnWebSec\\\" class=\\\"js-ws-btn\\\">Cek Website</button></div>\" +",
  "      \"<div id=\\\"jsWebSecBox\\\" class=\\\"js-osint-mono\\\">\" + esc(webSecOut) + \"</div>\";",
  "    var b = document.getElementById(\"jsBtnWebSec\");",
  "    if (b && !b._b) {",
  "      b._b = true;",
  "      b.addEventListener(\"click\", function(){",
  "        runWebSecurityAudit(function(){",
  "          var box = document.getElementById(\"jsWebSecBox\");",
  "          if (box) box.textContent = webSecOut;",
  "        });",
  "      });",
  "    }",
  "  }",
  "  setInterval(function(){",
  "    var p = document.getElementById(\"jsOsintPanel\");",
  "    if (p && p.classList.contains(\"open\") && !document.getElementById(\"jsOsintWebSecCard\")) renderWebSec();",
  "  }, 1200);",
  "})();",
  "</script>"
];

var js = jsLines.join("\n");
if (/<\/head>/i.test(html)) html = html.replace(/<\/head>/i, css + "\n</head>"); else html = css + "\n" + html;
if (/<\/body>/i.test(html)) html = html.replace(/<\/body>/i, js + "\n</body>"); else html = html + "\n" + js;

fs.writeFileSync(file, html, "utf8");
console.log("OK: Web Security Checker terpasang di OSINT LENGKAP.");
' "$TARGET"

surge . jokoshot.my.id
