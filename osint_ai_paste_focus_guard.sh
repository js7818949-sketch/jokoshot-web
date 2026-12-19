#!/bin/sh
TARGET="$HOME/jokoshot-web/index.html"
[ -f "$TARGET" ] || { echo "index.html tidak ditemukan"; exit 1; }

node -e '
const fs = require("fs");
const file = process.argv[1];
let html = fs.readFileSync(file, "utf8");

html = html.replace(/<style id="js-osint-guard2-css">[\s\S]*?<\/style>/g, "");
html = html.replace(/<script id="js-osint-guard2-js">[\s\S]*?<\/script>/g, "");

var css = [
  "<style id=\"js-osint-guard2-css\">",
  ".js-gd2-card{grid-column:1/-1;padding:13px;border-radius:14px;background:#08162a;border:1px solid rgba(56,189,248,0.58)}",
  ".js-gd2-title{font-size:12px;font-weight:800;color:#7dd3fc;margin-bottom:8px;display:flex;align-items:center;justify-content:space-between;gap:8px;flex-wrap:wrap}",
  ".js-gd2-btn{height:28px;padding:0 11px;border-radius:999px;border:1px solid rgba(56,189,248,0.5);background:#0f243d;color:#e0f2fe;font-size:11px;font-weight:700;cursor:pointer}",
  "</style>"
].join("\n");

var jsLines = [
  "<script id=\"js-osint-guard2-js\">",
  "(function(){",
  "  var pasteAlert = \"Paste & Focus Guard aktif: siap memberi peringatan saat ada paste teks/token sensitif atau perpindahan fokus jendela.\";",
  "  var focusEvents = [\"[\" + new Date().toLocaleTimeString() + \"] Focus guard siap.\"];",
  "  function esc(s){",
  "    return String(s || \"\").replace(/&/g,\"&amp;\").replace(/</g,\"&lt;\").replace(/>/g,\"&gt;\");",
  "  }",
  "  function logFocus(msg){",
  "    var line = \"[\" + new Date().toLocaleTimeString() + \"] \" + msg;",
  "    if (focusEvents[0] === line) return;",
  "    focusEvents.unshift(line);",
  "    if (focusEvents.length > 6) focusEvents = focusEvents.slice(0, 6);",
  "  }",
  "  function inspectPastedText(txt){",
  "    var s = String(txt || \"\");",
  "    if (!s.trim()) return;",
  "    var warns = [];",
  "    if (/(bearer\\s+[a-z0-9._-]{8,}|api[_-]?key|secret[_-]?key|password\\s*=)/i.test(s)) warns.push(\"indikasi token/kredensial\");",
  "    if (/(eval\\s*\\(|powershell|cmd\\.exe|<script)/i.test(s)) warns.push(\"indikasi skrip/perintah aktif\");",
  "    if (/https?:\\/\\/[^\\s]+/i.test(s) && /xn--/i.test(s)) warns.push(\"URL mengandung punycode xn--\");",
  "    pasteAlert = warns.length",
  "      ? (\"Peringatan Paste AI: terdeteksi \" + warns.join(\", \") + \" pada input yang ditempel (" + s.length + " chars).\")",
  "      : (\"Paste AI: input ditempel (" + s.length + " chars), tidak ada pola kritis langsung terdeteksi.\");",
  "    logFocus(warns.length ? (\"Paste berisiko: \" + warns.join(\", \")) : (\"Paste normal (\" + s.length + \" chars)\"));",
  "    updateBox();",
  "  }",
  "  function updateBox(){",
  "    var box = document.getElementById(\"jsGuard2Box\");",
  "    if (box) box.textContent = pasteAlert + \"\\n\\nRiwayat Fokus & Paste:\\n\" + focusEvents.join(\"\\n\");",
  "  }",
  "  function bindListeners(){",
  "    if (window._jsPasteGuardBound) return;",
  "    window._jsPasteGuardBound = true;",
  "    document.addEventListener(\"paste\", function(ev){",
  "      var p = document.getElementById(\"jsOsintPanel\");",
  "      if (!p || !p.classList.contains(\"open\")) return;",
  "      var txt = \"\";",
  "      try { txt = (ev.clipboardData && ev.clipboardData.getData(\"text\")) || \"\"; } catch (e) {}",
  "      if (txt) inspectPastedText(txt);",
  "    });",
  "    window.addEventListener(\"blur\", function(){",
  "      var p = document.getElementById(\"jsOsintPanel\");",
  "      if (p && p.classList.contains(\"open\")) { logFocus(\"Jendela kehilangan fokus (blur)\"); updateBox(); }",
  "    });",
  "    window.addEventListener(\"focus\", function(){",
  "      var p = document.getElementById(\"jsOsintPanel\");",
  "      if (p && p.classList.contains(\"open\")) { logFocus(\"Jendela kembali aktif (focus)\"); updateBox(); }",
  "    });",
  "  }",
  "  function renderGuard2(){",
  "    bindListeners();",
  "    var body = document.getElementById(\"jsOsintBody\");",
  "    if (!body) return;",
  "    var grid = body.querySelector(\".js-osint-grid\");",
  "    if (!grid) return;",
  "    var card = document.getElementById(\"jsOsintGuard2Card\");",
  "    if (!card) {",
  "      card = document.createElement(\"div\");",
  "      card.id = \"jsOsintGuard2Card\";",
  "      card.className = \"js-gd2-card\";",
  "      grid.appendChild(card);",
  "    }",
  "    card.innerHTML =",
  "      \"<div class=\\\"js-gd2-title\\\"><span>AI PASTE & SESSION FOCUS GUARD</span><button type=\\\"button\\\" id=\\\"jsBtnClearFocus\\\" class=\\\"js-gd2-btn\\\">Reset Log</button></div>\" +",
  "      \"<div id=\\\"jsGuard2Box\\\" class=\\\"js-osint-mono\\\">\" + esc(pasteAlert + \"\\n\\nRiwayat Fokus & Paste:\\n\" + focusEvents.join(\"\\n\")) + \"</div>\";",
  "    var b = document.getElementById(\"jsBtnClearFocus\");",
  "    if (b && !b._b) {",
  "      b._b = true;",
  "      b.addEventListener(\"click\", function(){",
  "        focusEvents = [\"[\" + new Date().toLocaleTimeString() + \"] Log direset.\"];",
  "        pasteAlert = \"Paste & Focus Guard siap memantau input & fokus sesi.\";",
  "        updateBox();",
  "      });",
  "    }",
  "  }",
  "  setInterval(function(){",
  "    bindListeners();",
  "    var p = document.getElementById(\"jsOsintPanel\");",
  "    if (p && p.classList.contains(\"open\") && !document.getElementById(\"jsOsintGuard2Card\")) renderGuard2();",
  "  }, 1200);",
  "})();",
  "</script>"
];

var js = jsLines.join("\n");
if (/<\/head>/i.test(html)) html = html.replace(/<\/head>/i, css + "\n</head>"); else html = css + "\n" + html;
if (/<\/body>/i.test(html)) html = html.replace(/<\/body>/i, js + "\n</body>"); else html = html + "\n" + js;

fs.writeFileSync(file, html, "utf8");
console.log("OK: AI Paste & Session Focus Guard terpasang di OSINT LENGKAP.");
' "$TARGET"

surge . jokoshot.my.id
