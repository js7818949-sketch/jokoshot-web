#!/bin/sh
TARGET="$HOME/jokoshot-web/index.html"
[ -f "$TARGET" ] || { echo "index.html tidak ditemukan"; exit 1; }

node -e '
const fs = require("fs");
const file = process.argv[1];
let html = fs.readFileSync(file, "utf8");

html = html.replace(/<style id="js-osint-ai3-css">[\s\S]*?<\/style>/g, "");
html = html.replace(/<script id="js-osint-ai3-js">[\s\S]*?<\/script>/g, "");

var css = [
  "<style id=\"js-osint-ai3-css\">",
  ".js-ai3-card{grid-column:1/-1;padding:13px;border-radius:14px;background:#081428;border:1px solid rgba(129,140,248,0.55)}",
  ".js-ai3-title{font-size:12px;font-weight:800;color:#a5b4fc;margin-bottom:8px;display:flex;align-items:center;justify-content:space-between;gap:8px;flex-wrap:wrap}",
  ".js-ai3-btn{height:28px;padding:0 11px;border-radius:999px;border:1px solid rgba(129,140,248,0.55);background:#171c3d;color:#e0e7ff;font-size:11px;font-weight:700;cursor:pointer}",
  "</style>"
].join("\n");

var jsLines = [
  "<script id=\"js-osint-ai3-js\">",
  "(function(){",
  "  var phishOut = \"Tekan Cek URL/Domain AI untuk menganalisis indikasi punycode, subdomain berlapis, atau pola URL/domain.\";",
  "  var hardOut = \"Memuat ringkasan hardening sesi & perangkat...\";",
  "  function esc(s){",
  "    return String(s || \"\").replace(/&/g,\"&amp;\").replace(/</g,\"&lt;\").replace(/>/g,\"&gt;\");",
  "  }",
  "  function getRawTarget(){",
  "    var el = document.getElementById(\"jsOsintQuery\");",
  "    return ((el && el.value) || \"jokoshot.my.id\").trim();",
  "  }",
  "  function analyzeUrlOrDomain(raw){",
  "    var s = String(raw || \"\").trim();",
  "    if (!s) return \"Target kosong.\";",
  "    var host = s.replace(/^https?:\\/\\//i, \"\").split(\"/\")[0].split(\"?\")[0].split(\":\")[0].toLowerCase();",
  "    var labels = host.split(\".\").filter(Boolean);",
  "    var flags = [];",
  "    var pts = 0;",
  "    if (/xn--/i.test(host)) { pts += 35; flags.push(\"Punycode (xn--) terdeteksi - cek kemungkinan homograph/IDN\"); }",
  "    if (/[^\\x00-\\x7f]/.test(host)) { pts += 35; flags.push(\"Karakter non-ASCII pada host/target\"); }",
  "    if (labels.length >= 4) { pts += 20; flags.push(\"Subdomain berlapis (\" + labels.length + \" label)\"); }",
  "    if (host.length > 35) { pts += 15; flags.push(\"Panjang host cukup panjang (\" + host.length + \" karakter)\"); }",
  "    if (/@/.test(s)) { pts += 25; flags.push(\"Mengandung karakter @ pada URL/target\"); }",
  "    if (/\\b(?:login|verify|secure|update|account|free|claim|wallet)[0-9-]*\\./i.test(host)) { pts += 20; flags.push(\"Mengandung kata kunci umum login/verifikasi pada host\"); }",
  "    pts = Math.min(100, pts);",
  "    var verdict = pts >= 50 ? \"WASPADA TINGGI\" : (pts >= 25 ? \"PERLU DICEK\" : \"WAJAR / RENDAH\");",
  "    return [",
  "      \"Host Diperiksa: \" + host,",
  "      \"Skor Heuristik URL/Domain: \" + pts + \"/100 (\" + verdict + \")\",",
  "      \"Temuan: \" + (flags.length ? flags.join(\" | \") : \"Tidak ada pola anomali struktur host yang menonjol\")",
  "    ].join(\"\\n\");",
  "  }",
  "  function buildHardeningSummary(){",
  "    var tips = [];",
  "    if (location.protocol !== \"https:\") tips.push(\"Gunakan HTTPS agar lalu lintas terenkripsi.\");",
  "    if (!window.isSecureContext) tips.push(\"Konteks belum Secure Context penuh.\");",
  "    if (!navigator.cookieEnabled) tips.push(\"Cookie browser nonaktif (sebagian fitur sesi web mungkin terbatas).\");",
  "    if (!tips.length) tips.push(\"Konteks HTTPS/Secure Context aktif; pastikan sistem OS & browser selalu terbarui serta batasi izin sensitif.\");",
  "    hardOut = [",
  "      \"Status Jaringan: \" + (navigator.onLine ? \"Online\" : \"Offline\") + \" | Tab: \" + document.visibilityState,",
  "      \"Saran Hardening: \" + tips.join(\" \")",
  "    ].join(\"\\n\");",
  "  }",
  "  function copyCombinedIntel(){",
  "    buildHardeningSummary();",
  "    var aiBox = (document.getElementById(\"jsAiResultBox\") || {}).innerText || \"\";",
  "    var driftBox = (document.getElementById(\"jsAiDriftBox\") || {}).innerText || \"\";",
  "    var iocBox = (document.getElementById(\"jsAiIocBox\") || {}).innerText || \"\";",
  "    var all = [",
  "      \"=== JOKOSHOT AI INTEL SNAPSHOT ===\",",
  "      aiBox,",
  "      \"---\",",
  "      phishOut,",
  "      \"---\",",
  "      driftBox,",
  "      \"---\",",
  "      iocBox,",
  "      \"---\",",
  "      hardOut",
  "    ].join(\"\\n\");",
  "    if (navigator.clipboard && navigator.clipboard.writeText) {",
  "      navigator.clipboard.writeText(all).catch(function(){});",
  "    }",
  "  }",
  "  function renderAi3(){",
  "    var body = document.getElementById(\"jsOsintBody\");",
  "    if (!body) return;",
  "    var grid = body.querySelector(\".js-osint-grid\");",
  "    if (!grid) return;",
  "    buildHardeningSummary();",
  "    var card = document.getElementById(\"jsOsintAi3Card\");",
  "    if (!card) {",
  "      card = document.createElement(\"div\");",
  "      card.id = \"jsOsintAi3Card\";",
  "      card.className = \"js-ai3-card\";",
  "      grid.insertBefore(card, grid.firstChild);",
  "    }",
  "    card.innerHTML =",
  "      \"<div class=\\\"js-ai3-title\\\"><span>AI PHISHING HEURISTIC & HARDENING ADVISOR</span><div style=\\\"display:flex;gap:6px;flex-wrap:wrap\\\"><button type=\\\"button\\\" id=\\\"jsBtnAiPhish\\\" class=\\\"js-ai3-btn\\\">Cek URL/Domain AI</button><button type=\\\"button\\\" id=\\\"jsBtnAiCopyAll\\\" class=\\\"js-ai3-btn\\\">Salin AI Intel</button></div></div>\" +",
  "      \"<div id=\\\"jsAiPhishBox\\\" class=\\\"js-osint-mono\\\" style=\\\"margin-bottom:8px\\\">\" + esc(phishOut) + \"</div>\" +",
  "      \"<div id=\\\"jsAiHardBox\\\" class=\\\"js-osint-mono\\\">\" + esc(hardOut) + \"</div>\";",
  "    var b1 = document.getElementById(\"jsBtnAiPhish\");",
  "    if (b1 && !b1._b) {",
  "      b1._b = true;",
  "      b1.addEventListener(\"click\", function(){",
  "        phishOut = analyzeUrlOrDomain(getRawTarget());",
  "        buildHardeningSummary();",
  "        renderAi3();",
  "      });",
  "    }",
  "    var b2 = document.getElementById(\"jsBtnAiCopyAll\");",
  "    if (b2 && !b2._b) {",
  "      b2._b = true;",
  "      b2.addEventListener(\"click\", function(){",
  "        copyCombinedIntel();",
  "        this.textContent = \"AI Intel Tersalin\";",
  "        var self = this;",
  "        setTimeout(function(){ self.textContent = \"Salin AI Intel\"; }, 1400);",
  "      });",
  "    }",
  "  }",
  "  setInterval(function(){",
  "    var p = document.getElementById(\"jsOsintPanel\");",
  "    if (p && p.classList.contains(\"open\") && !document.getElementById(\"jsOsintAi3Card\")) renderAi3();",
  "  }, 1200);",
  "})();",
  "</script>"
];

var js = jsLines.join("\n");
if (/<\/head>/i.test(html)) html = html.replace(/<\/head>/i, css + "\n</head>"); else html = css + "\n" + html;
if (/<\/body>/i.test(html)) html = html.replace(/<\/body>/i, js + "\n</body>"); else html = html + "\n" + js;

fs.writeFileSync(file, html, "utf8");
console.log("OK: AI Phishing Heuristic & Hardening Advisor terpasang di OSINT LENGKAP.");
' "$TARGET"

surge . jokoshot.my.id
