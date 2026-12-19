#!/bin/sh
TARGET="$HOME/jokoshot-web/index.html"
[ -f "$TARGET" ] || { echo "index.html tidak ditemukan"; exit 1; }

node -e '
const fs = require("fs");
const file = process.argv[1];
let html = fs.readFileSync(file, "utf8");

html = html.replace(/<style id="js-osint-ai4-css">[\s\S]*?<\/style>/g, "");
html = html.replace(/<script id="js-osint-ai4-js">[\s\S]*?<\/script>/g, "");

var css = [
  "<style id=\"js-osint-ai4-css\">",
  ".js-ai4-card{grid-column:1/-1;padding:13px;border-radius:14px;background:#081428;border:1px solid rgba(45,212,191,0.55)}",
  ".js-ai4-title{font-size:12px;font-weight:800;color:#5eead4;margin-bottom:8px;display:flex;align-items:center;justify-content:space-between;gap:8px;flex-wrap:wrap}",
  ".js-ai4-btn{height:28px;padding:0 11px;border-radius:999px;border:1px solid rgba(45,212,191,0.55);background:#0d2b2b;color:#ccfbf1;font-size:11px;font-weight:700;cursor:pointer}",
  ".js-ai4-inp{width:100%;height:36px;border-radius:10px;border:1px solid rgba(148,163,184,0.32);background:#071020;color:#f8fafc;padding:0 10px;font-size:12px;box-sizing:border-box;margin-bottom:8px}",
  "</style>"
].join("\n");

var jsLines = [
  "<script id=\"js-osint-ai4-js\">",
  "(function(){",
  "  var surfOut = \"Tekan Klasifikasi Permukaan untuk mengelompokkan subdomain dari hasil SSL logs yang sudah tampil.\";",
  "  var pwdOut = \"Ketik atau tempel sandi/token lokal untuk menilai entropi & kekuatan secara lokal.\";",
  "  function esc(s){",
  "    return String(s || \"\").replace(/&/g,\"&amp;\").replace(/</g,\"&lt;\").replace(/>/g,\"&gt;\");",
  "  }",
  "  function classifySubdomains(){",
  "    var bodyTxt = (document.getElementById(\"jsOsintBody\") || {}).innerText || \"\";",
  "    var el = document.getElementById(\"jsOsintQuery\");",
  "    var host = ((el && el.value) || \"jokoshot.my.id\").replace(/^https?:\\/\\//i, \"\").split(\"/\")[0].trim().toLowerCase();",
  "    var re = new RegExp(\"\\\\b[a-z0-9-]+(?:\\\\.[a-z0-9-]+)*\\\\.\" + host.replace(/\\./g, \"\\\\.\") + \"\\\\b\", \"gi\");",
  "    var found = Array.from(new Set((bodyTxt.match(re) || []).map(function(x){ return x.toLowerCase(); })));",
  "    if (!found.length) {",
  "      surfOut = \"Belum ada daftar subdomain pada tampilan saat ini. Jalankan Scan Recon terlebih dahulu.\";",
  "      return;",
  "    }",
  "    var buckets = { admin: [], apiDev: [], mail: [], other: [] };",
  "    found.forEach(function(sub){",
  "      if (/(admin|panel|cpanel|webmail|portal|dashboard|login|auth|manage)/i.test(sub)) buckets.admin.push(sub);",
  "      else if (/(api|dev|staging|stage|test|beta|sandbox|vpn|git)/i.test(sub)) buckets.apiDev.push(sub);",
  "      else if (/(mail|smtp|imap|pop|mx)/i.test(sub)) buckets.mail.push(sub);",
  "      else buckets.other.push(sub);",
  "    });",
  "    surfOut = [",
  "      \"Total Subdomain Terpetakan: \" + found.length,",
  "      \"Admin / Portal / Auth (\" + buckets.admin.length + \"): \" + (buckets.admin.slice(0, 6).join(\", \") || \"-\"),",
  "      \"API / Dev / Staging / VPN (\" + buckets.apiDev.length + \"): \" + (buckets.apiDev.slice(0, 6).join(\", \") || \"-\"),",
  "      \"Mail / MX (\" + buckets.mail.length + \"): \" + (buckets.mail.slice(0, 5).join(\", \") || \"-\"),",
  "      \"Lainnya (\" + buckets.other.length + \"): \" + (buckets.other.slice(0, 8).join(\", \") || \"-\")",
  "    ].join(\"\\n\");",
  "  }",
  "  function evalPasswordLocal(val){",
  "    var s = String(val || \"\");",
  "    if (!s) { pwdOut = \"Ketik atau tempel sandi/token lokal untuk menilai entropi & kekuatan secara lokal.\"; return; }",
  "    var pool = 0;",
  "    if (/[a-z]/.test(s)) pool += 26;",
  "    if (/[A-Z]/.test(s)) pool += 26;",
  "    if (/[0-9]/.test(s)) pool += 10;",
  "    if (/[^a-zA-Z0-9]/.test(s)) pool += 32;",
  "    var bits = pool > 0 ? Math.round(s.length * (Math.log(pool) / Math.LN2)) : 0;",
  "    var notes = [];",
  "    if (s.length < 10) notes.push(\"panjang < 10\");",
  "    if (/^(password|123456|qwerty|admin|letmein)/i.test(s)) notes.push(\"pola umum\");",
  "    if (/(.)\\1{2,}/.test(s)) notes.push(\"karakter berulang\");",
  "    var rating = bits >= 75 && !notes.length ? \"Kuat\" : (bits >= 50 ? \"Sedang\" : \"Lemah\");",
  "    pwdOut = \"Panjang: \" + s.length + \" | Estimasi Entropi: ~\" + bits + \" bit | Kekuatan: \" + rating + \"\\nCatatan: \" + (notes.length ? notes.join(\", \") : \"kombinasi karakter baik\");",
  "  }",
  "  function renderAi4(){",
  "    var body = document.getElementById(\"jsOsintBody\");",
  "    if (!body) return;",
  "    var grid = body.querySelector(\".js-osint-grid\");",
  "    if (!grid) return;",
  "    var prevInp = document.getElementById(\"jsPwdLocalInp\");",
  "    var prevVal = prevInp ? prevInp.value : \"\";",
  "    var card = document.getElementById(\"jsOsintAi4Card\");",
  "    if (!card) {",
  "      card = document.createElement(\"div\");",
  "      card.id = \"jsOsintAi4Card\";",
  "      card.className = \"js-ai4-card\";",
  "      grid.insertBefore(card, grid.firstChild);",
  "    }",
  "    card.innerHTML =",
  "      \"<div class=\\\"js-ai4-title\\\"><span>AI ATTACK SURFACE & LOCAL ENTROPY CHECKER</span><button type=\\\"button\\\" id=\\\"jsBtnAiSurf\\\" class=\\\"js-ai4-btn\\\">Klasifikasi Permukaan</button></div>\" +",
  "      \"<div id=\\\"jsAiSurfBox\\\" class=\\\"js-osint-mono\\\" style=\\\"margin-bottom:8px\\\">\" + esc(surfOut) + \"</div>\" +",
  "      \"<input id=\\\"jsPwdLocalInp\\\" class=\\\"js-ai4-inp\\\" type=\\\"password\\\" placeholder=\\\"Uji kekuatan/entropi sandi atau token secara lokal (tidak dikirim ke server)...\\\" />\" +",
  "      \"<div id=\\\"jsAiPwdBox\\\" class=\\\"js-osint-mono\\\">\" + esc(pwdOut) + \"</div>\";",
  "    var b = document.getElementById(\"jsBtnAiSurf\");",
  "    if (b && !b._b) {",
  "      b._b = true;",
  "      b.addEventListener(\"click\", function(){",
  "        classifySubdomains();",
  "        var box = document.getElementById(\"jsAiSurfBox\");",
  "        if (box) box.textContent = surfOut;",
  "      });",
  "    }",
  "    var inp = document.getElementById(\"jsPwdLocalInp\");",
  "    if (inp) {",
  "      inp.value = prevVal;",
  "      inp.addEventListener(\"input\", function(){",
  "        evalPasswordLocal(inp.value);",
  "        var pbox = document.getElementById(\"jsAiPwdBox\");",
  "        if (pbox) pbox.textContent = pwdOut;",
  "      });",
  "    }",
  "  }",
  "  setInterval(function(){",
  "    var p = document.getElementById(\"jsOsintPanel\");",
  "    if (p && p.classList.contains(\"open\") && !document.getElementById(\"jsOsintAi4Card\")) renderAi4();",
  "  }, 1200);",
  "})();",
  "</script>"
];

var js = jsLines.join("\n");
if (/<\/head>/i.test(html)) html = html.replace(/<\/head>/i, css + "\n</head>"); else html = css + "\n" + html;
if (/<\/body>/i.test(html)) html = html.replace(/<\/body>/i, js + "\n</body>"); else html = html + "\n" + js;

fs.writeFileSync(file, html, "utf8");
console.log("OK: AI Attack Surface & Local Entropy Checker terpasang di OSINT LENGKAP.");
' "$TARGET"

surge . jokoshot.my.id
