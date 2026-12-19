#!/bin/sh
TARGET="$HOME/jokoshot-web/index.html"
[ -f "$TARGET" ] || { echo "index.html tidak ditemukan"; exit 1; }

node -e '
const fs = require("fs");
const file = process.argv[1];
let html = fs.readFileSync(file, "utf8");

html = html.replace(/<style id="js-osint-ai9-css">[\s\S]*?<\/style>/g, "");
html = html.replace(/<script id="js-osint-ai9-js">[\s\S]*?<\/script>/g, "");

var css = [
  "<style id=\"js-osint-ai9-css\">",
  ".js-ai9-card{grid-column:1/-1;padding:13px;border-radius:14px;background:#081428;border:1px solid rgba(56,189,248,0.65)}",
  ".js-ai9-title{font-size:12px;font-weight:800;color:#7dd3fc;margin-bottom:8px;display:flex;align-items:center;justify-content:space-between;gap:8px;flex-wrap:wrap}",
  ".js-ai9-btn{height:28px;padding:0 11px;border-radius:999px;border:1px solid rgba(56,189,248,0.55);background:#102948;color:#e0f2fe;font-size:11px;font-weight:700;cursor:pointer}",
  ".js-ai9-ta{width:100%;min-height:58px;border-radius:10px;border:1px solid rgba(148,163,184,0.32);background:#071020;color:#f8fafc;padding:8px 10px;font-size:11.5px;font-family:monospace;box-sizing:border-box;margin-bottom:8px;resize:vertical}",
  "</style>"
].join("\n");

var jsLines = [
  "<script id=\"js-osint-ai9-js\">",
  "(function(){",
  "  var triageOut = \"Tekan AI Triage & Obfuscation untuk mengelompokkan tingkat keparahan temuan & mendeteksi pola penyamaran teks.\";",
  "  function esc(s){",
  "    return String(s || \"\").replace(/&/g,\"&amp;\").replace(/</g,\"&lt;\").replace(/>/g,\"&gt;\");",
  "  }",
  "  function detectObfuscation(raw){",
  "    var s = String(raw || \"\");",
  "    if (!s.trim()) return \"Obfuscation Check: tidak ada teks input.\";",
  "    var cues = [];",
  "    if (/(\\\\x[0-9a-f]{2}){4,}/i.test(s)) cues.push(\"hex-escape beruntun (\\\\x..)\");",
  "    if (/(\\\\u[0-9a-f]{4}){4,}/i.test(s)) cues.push(\"unicode-escape beruntun (\\\\u....)\");",
  "    if (/(?:[0-9a-f]{2}\\s*){16,}/i.test(s)) cues.push(\"blok heksadesimal panjang\");",
  "    if (/[A-Za-z0-9+/_-]{80,}={0,2}/.test(s)) cues.push(\"string berkode panjang (80+ chars)\");",
  "    if (/fromCharCode|atob\\s*\\(|unescape\\s*\\(|decodeURIComponent/i.test(s)) cues.push(\"fungsi decode/konstruksi karakter\");",
  "    var level = cues.length >= 2 ? \"TINGGI\" : (cues.length === 1 ? \"SEDANG\" : \"RENDAH\");",
  "    return \"Obfuscation Level: \" + level + \"\\nIndikasi: \" + (cues.length ? cues.join(\", \") : \"tidak ada pola penyamaran mencolok\");",
  "  }",
  "  function runAiTriageAndObf(rawText){",
  "    var bodyTxt = (document.getElementById(\"jsOsintBody\") || {}).innerText || \"\";",
  "    var critical = [];",
  "    var warnings = [];",
  "    var info = [];",
  "    if (location.protocol !== \"https:\" || !window.isSecureContext) {",
  "      critical.push(\"Koneksi tidak menggunakan HTTPS / Secure Context penuh\");",
  "    } else {",
  "      info.push(\"HTTPS & Secure Context aktif\");",
  "    }",
  "    if (/Peringatan Paste AI: terdeteksi/i.test(bodyTxt) || /Perubahan Terdeteksi/i.test(bodyTxt)) {",
  "      warnings.push(\"Terdeteksi anomali pada riwayat paste/input atau perubahan snapshot\");",
  "    }",
  "    if (/DMARC \\(_dmarc\\):\\s*Tidak ditemukan/i.test(bodyTxt)) {",
  "      warnings.push(\"Domain belum memiliki record _dmarc\");",
  "    }",
  "    if (/SPF \\(TXT\\):\\s*Tidak terdeteksi/i.test(bodyTxt)) {",
  "      warnings.push(\"Domain belum memiliki record SPF (v=spf1)\");",
  "    }",
  "    var sev = critical.length ? \"KRITIS\" : (warnings.length ? \"PERHATIAN\" : \"INFO\");",
  "    var obf = detectObfuscation(rawText);",
  "    triageOut = [",
  "      \"AI Triage Severity: \" + sev,",
  "      \"Kritis (\" + critical.length + \"): \" + (critical.join(\"; \") || \"-\"),",
  "      \"Perhatian (\" + warnings.length + \"): \" + (warnings.join(\"; \") || \"-\"),",
  "      \"Info (\" + info.length + \"): \" + (info.join(\"; \") || \"-\"),",
  "      \"---\",",
  "      obf",
  "    ].join(\"\\n\");",
  "  }",
  "  function renderAi9(){",
  "    var body = document.getElementById(\"jsOsintBody\");",
  "    if (!body) return;",
  "    var grid = body.querySelector(\".js-osint-grid\");",
  "    if (!grid) return;",
  "    var prevTa = document.getElementById(\"jsObfTa\");",
  "    var prevVal = prevTa ? prevTa.value : \"\";",
  "    var card = document.getElementById(\"jsOsintAi9Card\");",
  "    if (!card) {",
  "      card = document.createElement(\"div\");",
  "      card.id = \"jsOsintAi9Card\";",
  "      card.className = \"js-ai9-card\";",
  "      grid.insertBefore(card, grid.firstChild);",
  "    }",
  "    card.innerHTML =",
  "      \"<div class=\\\"js-ai9-title\\\"><span>AI INCIDENT TRIAGE & OBFUSCATION DETECTOR</span><button type=\\\"button\\\" id=\\\"jsBtnAi9Run\\\" class=\\\"js-ai9-btn\\\">AI Triage & Obf</button></div>\" +",
  "      \"<textarea id=\\\"jsObfTa\\\" class=\\\"js-ai9-ta\\\" placeholder=\\\"Opsional: tempel skrip, payload, atau teks untuk mengecek indikasi obfuscation/encoding...\\\"></textarea>\" +",
  "      \"<div id=\\\"jsAi9Box\\\" class=\\\"js-osint-mono\\\">\" + esc(triageOut) + \"</div>\";",
  "    var ta = document.getElementById(\"jsObfTa\");",
  "    if (ta) {",
  "      ta.value = prevVal;",
  "      ta.addEventListener(\"input\", function(){",
  "        runAiTriageAndObf(ta.value);",
  "        var b = document.getElementById(\"jsAi9Box\");",
  "        if (b) b.textContent = triageOut;",
  "      });",
  "    }",
  "    var btn = document.getElementById(\"jsBtnAi9Run\");",
  "    if (btn && !btn._b) {",
  "      btn._b = true;",
  "      btn.addEventListener(\"click\", function(){",
  "        var cur = (document.getElementById(\"jsObfTa\") || {}).value || \"\";",
  "        runAiTriageAndObf(cur);",
  "        var b = document.getElementById(\"jsAi9Box\");",
  "        if (b) b.textContent = triageOut;",
  "      });",
  "    }",
  "  }",
  "  setInterval(function(){",
  "    var p = document.getElementById(\"jsOsintPanel\");",
  "    if (p && p.classList.contains(\"open\") && !document.getElementById(\"jsOsintAi9Card\")) renderAi9();",
  "  }, 1200);",
  "})();",
  "</script>"
];

var js = jsLines.join("\n");
if (/<\/head>/i.test(html)) html = html.replace(/<\/head>/i, css + "\n</head>"); else html = css + "\n" + html;
if (/<\/body>/i.test(html)) html = html.replace(/<\/body>/i, js + "\n</body>"); else html = html + "\n" + js;

fs.writeFileSync(file, html, "utf8");
console.log("OK: AI Incident Triage & Obfuscation Detector terpasang di OSINT LENGKAP.");
' "$TARGET"

surge . jokoshot.my.id
