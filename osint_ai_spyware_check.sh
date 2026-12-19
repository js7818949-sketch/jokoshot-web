#!/bin/sh
TARGET="$HOME/jokoshot-web/index.html"
[ -f "$TARGET" ] || { echo "index.html tidak ditemukan"; exit 1; }

node -e '
const fs = require("fs");
const file = process.argv[1];
let html = fs.readFileSync(file, "utf8");

html = html.replace(/<style id="js-osint-spy-css">[\s\S]*?<\/style>/g, "");
html = html.replace(/<script id="js-osint-spy-js">[\s\S]*?<\/script>/g, "");

var css = [
  "<style id=\"js-osint-spy-css\">",
  ".js-sp-card{grid-column:1/-1;padding:13px;border-radius:14px;background:#081529;border:1px solid rgba(248,113,113,0.58)}",
  ".js-sp-title{font-size:12px;font-weight:800;color:#fca5a5;margin-bottom:8px;display:flex;align-items:center;justify-content:space-between;gap:8px;flex-wrap:wrap}",
  ".js-sp-btn{height:28px;padding:0 11px;border-radius:999px;border:1px solid rgba(248,113,113,0.55);background:#2b0d12;color:#fee2e2;font-size:11px;font-weight:700;cursor:pointer}",
  ".js-sp-ta{width:100%;min-height:60px;border-radius:10px;border:1px solid rgba(148,163,184,0.32);background:#071020;color:#f8fafc;padding:8px 10px;font-size:11.5px;font-family:monospace;box-sizing:border-box;margin-bottom:8px;resize:vertical}",
  "</style>"
].join("\n");

var jsLines = [
  "<script id=\"js-osint-spy-js\">",
  "(function(){",
  "  var spyOut = \"Tekan Cek Indikasi Spyware untuk memeriksa izin sensitif browser & pola teks/log/skrip lokal.\";",
  "  function esc(s){",
  "    return String(s || \"\").replace(/&/g,\"&amp;\").replace(/</g,\"&lt;\").replace(/>/g,\"&gt;\");",
  "  }",
  "  function scanTextCues(raw){",
  "    var s = String(raw || \"\");",
  "    if (!s.trim()) return [];",
  "    var cues = [];",
  "    if (/(keylog|getasynckeystate|addEventListener\\s*\\(\\s*[\x27\"]keydown[\x27\"]|clipboardData)/i.test(s)) cues.push(\"pola pemantauan input/keyboard/clipboard\");",
  "    if (/(discord\\.com\\/api\\/webhooks|telegram\\.org\\/bot|ngrok|requestbin|webhook\\.site)/i.test(s)) cues.push(\"endpoint webhook/relay eksternal umum\");",
  "    if (/(navigator\\.geolocation|getUserMedia|enumerateDevices)/i.test(s)) cues.push(\"akses API lokasi/kamera/mikrofon/perangkat\");",
  "    if (/(atob\\s*\\(|fromCharCode|\\\\x[0-9a-f]{2}|\\\\u[0-9a-f]{4})/i.test(s)) cues.push(\"penyandian/obfuscation string\");",
  "    return cues;",
  "  }",
  "  function runSpywareIndicatorCheck(sampleText, cb){",
  "    var perms = [\"camera\", \"microphone\", \"geolocation\", \"notifications\"];",
  "    var granted = [];",
  "    var finish = function(){",
  "      var envFlags = [];",
  "      if (location.protocol !== \"https:\" || !window.isSecureContext) envFlags.push(\"konteks bukan HTTPS aman\");",
  "      if (granted.length) envFlags.push(\"izin granted: \" + granted.join(\", \"));",
  "      var textCues = scanTextCues(sampleText);",
  "      var totalHits = envFlags.length + textCues.length;",
  "      var status = totalHits >= 2 ? \"PERLU DIPERIKSA\" : (totalHits === 1 ? \"ADA CATATAN\" : \"TIDAK ADA POLA MENCOLOK\");",
  "      spyOut = [",
  "        \"Catatan: Browser tidak dapat memindai aplikasi/proses OS di luar sandbox; ini deteksi indikator web & teks lokal.\",",
  "        \"Status Indikator: \" + status + \" (\" + totalHits + \" temuan)\",",
  "        \"Lingkungan & Izin: \" + (envFlags.length ? envFlags.join(\" | \") : \"HTTPS aktif & tidak ada izin sensitif granted terdeteksi\"),",
  "        \"Pola Teks/Skrip: \" + (textCues.length ? textCues.join(\" | \") : \"Tidak ada pola mencolok pada input teks\")",
  "      ].join(\"\\n\");",
  "      if (typeof cb === \"function\") cb();",
  "    };",
  "    if (navigator.permissions && typeof navigator.permissions.query === \"function\") {",
  "      var left = perms.length;",
  "      perms.forEach(function(p){",
  "        navigator.permissions.query({ name: p }).then(function(st){",
  "          if (st && st.state === \"granted\") granted.push(p);",
  "        }).catch(function(){}).finally(function(){",
  "          left--;",
  "          if (left === 0) finish();",
  "        });",
  "      });",
  "    } else {",
  "      finish();",
  "    }",
  "  }",
  "  function renderSpy(){",
  "    var body = document.getElementById(\"jsOsintBody\");",
  "    if (!body) return;",
  "    var grid = body.querySelector(\".js-osint-grid\");",
  "    if (!grid) return;",
  "    var prevTa = document.getElementById(\"jsSpyTa\");",
  "    var prevVal = prevTa ? prevTa.value : \"\";",
  "    var card = document.getElementById(\"jsOsintSpyCard\");",
  "    if (!card) {",
  "      card = document.createElement(\"div\");",
  "      card.id = \"jsOsintSpyCard\";",
  "      card.className = \"js-sp-card\";",
  "      grid.insertBefore(card, grid.firstChild);",
  "    }",
  "    card.innerHTML =",
  "      \"<div class=\\\"js-sp-title\\\"><span>AI SPYWARE / TRACKING INDICATOR (WEB & TEXT HEURISTIC)</span><button type=\\\"button\\\" id=\\\"jsBtnSpyRun\\\" class=\\\"js-sp-btn\\\">Cek Indikasi Spyware</button></div>\" +",
  "      \"<textarea id=\\\"jsSpyTa\\\" class=\\\"js-sp-ta\\\" placeholder=\\\"Opsional: tempel cuplikan skrip, log, atau URL untuk dicek pola indikatornya secara lokal...\\\"></textarea>\" +",
  "      \"<div id=\\\"jsSpyBox\\\" class=\\\"js-osint-mono\\\">\" + esc(spyOut) + \"</div>\";",
  "    var ta = document.getElementById(\"jsSpyTa\");",
  "    if (ta) {",
  "      ta.value = prevVal;",
  "      ta.addEventListener(\"input\", function(){",
  "        runSpywareIndicatorCheck(ta.value, function(){",
  "          var b = document.getElementById(\"jsSpyBox\");",
  "          if (b) b.textContent = spyOut;",
  "        });",
  "      });",
  "    }",
  "    var btn = document.getElementById(\"jsBtnSpyRun\");",
  "    if (btn && !btn._b) {",
  "      btn._b = true;",
  "      btn.addEventListener(\"click\", function(){",
  "        var cur = (document.getElementById(\"jsSpyTa\") || {}).value || \"\";",
  "        runSpywareIndicatorCheck(cur, function(){",
  "          var b = document.getElementById(\"jsSpyBox\");",
  "          if (b) b.textContent = spyOut;",
  "        });",
  "      });",
  "    }",
  "  }",
  "  setInterval(function(){",
  "    var p = document.getElementById(\"jsOsintPanel\");",
  "    if (p && p.classList.contains(\"open\") && !document.getElementById(\"jsOsintSpyCard\")) renderSpy();",
  "  }, 1200);",
  "})();",
  "</script>"
];

var js = jsLines.join("\n");
if (/<\/head>/i.test(html)) html = html.replace(/<\/head>/i, css + "\n</head>"); else html = css + "\n" + html;
if (/<\/body>/i.test(html)) html = html.replace(/<\/body>/i, js + "\n</body>"); else html = html + "\n" + js;

fs.writeFileSync(file, html, "utf8");
console.log("OK: AI Spyware / Tracking Indicator terpasang di OSINT LENGKAP.");
' "$TARGET"

surge . jokoshot.my.id
