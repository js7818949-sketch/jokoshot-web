#!/bin/sh
TARGET="$HOME/jokoshot-web/index.html"
[ -f "$TARGET" ] || { echo "index.html tidak ditemukan"; exit 1; }

node -e '
const fs = require("fs");
const file = process.argv[1];
let html = fs.readFileSync(file, "utf8");

html = html.replace(/<style id="js-osint-ai2-css">[\s\S]*?<\/style>/g, "");
html = html.replace(/<script id="js-osint-ai2-js">[\s\S]*?<\/script>/g, "");

var css = [
  "<style id=\"js-osint-ai2-css\">",
  ".js-ai2-card{grid-column:1/-1;padding:13px;border-radius:14px;background:#081428;border:1px solid rgba(56,189,248,0.65)}",
  ".js-ai2-title{font-size:12px;font-weight:800;color:#38bdf8;margin-bottom:8px;display:flex;align-items:center;justify-content:space-between;gap:8px;flex-wrap:wrap}",
  ".js-ai2-btn{height:28px;padding:0 11px;border-radius:999px;border:1px solid rgba(56,189,248,0.55);background:#102948;color:#e0f2fe;font-size:11px;font-weight:700;cursor:pointer}",
  ".js-ai2-grid{display:grid;grid-template-columns:1fr;gap:8px;margin-top:8px}",
  "@media(min-width:720px){.js-ai2-grid{grid-template-columns:1fr 1fr}}",
  "</style>"
].join("\n");

var jsLines = [
  "<script id=\"js-osint-ai2-js\">",
  "(function(){",
  "  var snapKey = \"jokoshot_ai_snap_v1\";",
  "  var driftText = \"Belum ada baseline snapshot. Tekan AI Deep Scan untuk menyimpan & membandingkan perubahan.\";",
  "  var iocText = \"Tempelkan log atau teks di kotak AI Security Analyzer untuk mengekstrak IP, Domain, Email, dan Hash secara otomatis.\";",
  "  function esc(s){",
  "    return String(s || \"\").replace(/&/g,\"&amp;\").replace(/</g,\"&lt;\").replace(/>/g,\"&gt;\");",
  "  }",
  "  function currentHost(){",
  "    var el = document.getElementById(\"jsOsintQuery\");",
  "    var raw = (el && el.value) || \"jokoshot.my.id\";",
  "    return raw.replace(/^https?:\\/\\//i, \"\").split(\"/\")[0].split(\"?\")[0].trim() || \"jokoshot.my.id\";",
  "  }",
  "  function extractIocs(raw){",
  "    var txt = String(raw || \"\");",
  "    if (!txt.trim()) return \"Tidak ada teks input untuk diekstrak IOC-nya.\";",
  "    var ips = Array.from(new Set(txt.match(/\\b(?:\\d{1,3}\\.){3}\\d{1,3}\\b/g) || [])).slice(0, 12);",
  "    var doms = Array.from(new Set((txt.match(/\\b[a-z0-9-]+(?:\\.[a-z0-9-]+)+\\b/gi) || []).map(function(x){ return x.toLowerCase(); }))).slice(0, 12);",
  "    var mails = Array.from(new Set(txt.match(/[a-z0-9._%+-]+@[a-z0-9.-]+\\.[a-z]{2,}/gi) || [])).slice(0, 10);",
  "    var hashes = Array.from(new Set((txt.match(/\\b[a-f0-9]{32,64}\\b/gi) || []).map(function(x){ return x.toLowerCase(); }))).slice(0, 8);",
  "    return [",
  "      \"IPv4 (\" + ips.length + \"): \" + (ips.length ? ips.join(\", \") : \"-\"),",
  "      \"Domain/Host (\" + doms.length + \"): \" + (doms.length ? doms.join(\", \") : \"-\"),",
  "      \"Email (\" + mails.length + \"): \" + (mails.length ? mails.join(\", \") : \"-\"),",
  "      \"Hash Hex (\" + hashes.length + \"): \" + (hashes.length ? hashes.join(\", \") : \"-\")",
  "    ].join(\"\\n\");",
  "  }",
  "  function loadSnaps(){",
  "    try { return JSON.parse(localStorage.getItem(snapKey) || \"{}\") || {}; } catch (e) { return {}; }",
  "  }",
  "  function saveSnaps(obj){",
  "    try { localStorage.setItem(snapKey, JSON.stringify(obj)); } catch (e) {}",
  "  }",
  "  function runAiDeepScan(){",
  "    var host = currentHost();",
  "    var bodyTxt = (document.getElementById(\"jsOsintBody\") || {}).innerText || \"\";",
  "    var sampleEl = document.getElementById(\"jsAiSampleInput\");",
  "    var sampleVal = sampleEl ? sampleEl.value : \"\";",
  "    iocText = extractIocs(sampleVal || bodyTxt);",
  "    var aMatches = Array.from(new Set(bodyTxt.match(/\\b(?:\\d{1,3}\\.){3}\\d{1,3}\\b/g) || []));",
  "    var signature = aMatches.slice(0, 6).join(\",\") + \"|\" + (navigator.onLine ? \"1\" : \"0\") + \"|\" + location.protocol;",
  "    var snaps = loadSnaps();",
  "    var prev = snaps[host];",
  "    var nowObj = { sig: signature, ips: aMatches.slice(0, 6), time: new Date().toLocaleTimeString() };",
  "    snaps[host] = nowObj;",
  "    saveSnaps(snaps);",
  "    if (!prev) {",
  "      driftText = \"Baseline baru disimpan untuk \" + host + \" (\" + nowObj.time + \")\\nIP terdeteksi: \" + (nowObj.ips.length ? nowObj.ips.join(\", \") : \"-\");",
  "    } else if (prev.sig === nowObj.sig) {",
  "      driftText = \"Status Stabil (Tidak ada perubahan anomali pada \" + host + \")\\nBaseline: \" + prev.time + \" | Cek: \" + nowObj.time;",
  "    } else {",
  "      driftText = \"Perubahan Terdeteksi pada \" + host + \"!\\nSebelumnya (\" + prev.time + \"): \" + (prev.ips.join(\", \") || \"-\") + \"\\nSekarang (\" + nowObj.time + \"): \" + (nowObj.ips.join(\", \") || \"-\");",
  "    }",
  "  }",
  "  function renderAi2(){",
  "    var body = document.getElementById(\"jsOsintBody\");",
  "    if (!body) return;",
  "    var grid = body.querySelector(\".js-osint-grid\");",
  "    if (!grid) return;",
  "    var card = document.getElementById(\"jsOsintAi2Card\");",
  "    if (!card) {",
  "      card = document.createElement(\"div\");",
  "      card.id = \"jsOsintAi2Card\";",
  "      card.className = \"js-ai2-card\";",
  "      grid.insertBefore(card, grid.firstChild);",
  "    }",
  "    card.innerHTML =",
  "      \"<div class=\\\"js-ai2-title\\\"><span>AI ANOMALY DRIFT & IOC EXTRACTOR</span><button type=\\\"button\\\" id=\\\"jsBtnAiDeep\\\" class=\\\"js-ai2-btn\\\">AI Deep Scan</button></div>\" +",
  "      \"<div class=\\\"js-ai2-grid\\\">\" +",
  "      \"<div id=\\\"jsAiDriftBox\\\" class=\\\"js-osint-mono\\\">\" + esc(driftText) + \"</div>\" +",
  "      \"<div id=\\\"jsAiIocBox\\\" class=\\\"js-osint-mono\\\">\" + esc(iocText) + \"</div>\" +",
  "      \"</div>\";",
  "    var b = document.getElementById(\"jsBtnAiDeep\");",
  "    if (b && !b._b) {",
  "      b._b = true;",
  "      b.addEventListener(\"click\", function(){",
  "        runAiDeepScan();",
  "        renderAi2();",
  "      });",
  "    }",
  "  }",
  "  setInterval(function(){",
  "    var p = document.getElementById(\"jsOsintPanel\");",
  "    if (p && p.classList.contains(\"open\") && !document.getElementById(\"jsOsintAi2Card\")) renderAi2();",
  "  }, 1200);",
  "})();",
  "</script>"
];

var js = jsLines.join("\n");
if (/<\/head>/i.test(html)) html = html.replace(/<\/head>/i, css + "\n</head>"); else html = css + "\n" + html;
if (/<\/body>/i.test(html)) html = html.replace(/<\/body>/i, js + "\n</body>"); else html = html + "\n" + js;

fs.writeFileSync(file, html, "utf8");
console.log("OK: AI Anomaly Drift & IOC Extractor terpasang di OSINT LENGKAP.");
' "$TARGET"

surge . jokoshot.my.id
