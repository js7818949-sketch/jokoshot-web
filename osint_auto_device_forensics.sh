#!/bin/sh
TARGET="$HOME/jokoshot-web/index.html"
[ -f "$TARGET" ] || { echo "index.html tidak ditemukan"; exit 1; }

node -e '
const fs = require("fs");
const file = process.argv[1];
let html = fs.readFileSync(file, "utf8");

html = html.replace(/<style id="js-osint-adf-css">[\s\S]*?<\/style>/g, "");
html = html.replace(/<script id="js-osint-adf-js">[\s\S]*?<\/script>/g, "");

var css = [
  "<style id=\"js-osint-adf-css\">",
  ".js-adf-card{grid-column:1/-1;padding:13px;border-radius:14px;background:#081529;border:1px solid rgba(251,146,60,0.72);box-shadow:0 0 0 1px rgba(251,146,60,0.14)}",
  ".js-adf-title{font-size:12px;font-weight:800;color:#fdba74;margin-bottom:8px;display:flex;align-items:center;justify-content:space-between;gap:8px;flex-wrap:wrap}",
  ".js-adf-pill{font-size:10.5px;font-weight:800;padding:3px 9px;border-radius:999px;background:rgba(251,146,60,0.16);color:#fed7aa;border:1px solid rgba(251,146,60,0.45)}",
  ".js-adf-btn{height:28px;padding:0 11px;border-radius:999px;border:1px solid rgba(251,146,60,0.55);background:#2b1508;color:#ffedd5;font-size:11px;font-weight:700;cursor:pointer}",
  ".js-adf-grid{display:grid;grid-template-columns:1fr;gap:8px;margin-top:8px}",
  "@media(min-width:720px){.js-adf-grid{grid-template-columns:1fr 1fr}}",
  "</style>"
].join("\n");

var jsLines = [
  "<script id=\"js-osint-adf-js\">",
  "(function(){",
  "  var dfState = { hwText: \"Memindai forensik perangkat otomatis...\", stText: \"Memeriksa storage, cache & service worker...\", fpHash: \"-\", lastScan: \"-\" };",
  "  var lastSig = \"\";",
  "  function esc(s){",
  "    return String(s || \"\").replace(/&/g,\"&amp;\").replace(/</g,\"&lt;\").replace(/>/g,\"&gt;\");",
  "  }",
  "  function shortSha256(str){",
  "    if (!window.crypto || !window.crypto.subtle) return Promise.resolve(\"N/A\");",
  "    var enc = new TextEncoder().encode(String(str || \"\"));",
  "    return window.crypto.subtle.digest(\"SHA-256\", enc).then(function(buf){",
  "      var u = new Uint8Array(buf);",
  "      var h = \"\";",
  "      for (var i = 0; i < u.length; i++) h += u[i].toString(16).padStart(2, \"0\");",
  "      return h.slice(0, 20);",
  "    }).catch(function(){ return \"ERR\"; });",
  "  }",
  "  function getWebglInfo(){",
  "    try {",
  "      var c = document.createElement(\"canvas\");",
  "      var gl = c.getContext(\"webgl\") || c.getContext(\"experimental-webgl\");",
  "      if (!gl) return \"WebGL tidak aktif\";",
  "      var dbg = gl.getExtension(\"WEBGL_debug_renderer_info\");",
  "      if (dbg) {",
  "        var ren = gl.getParameter(dbg.UNMASKED_RENDERER_WEBGL) || \"-\";",
  "        return String(ren).slice(0, 64);",
  "      }",
  "      return \"WebGL aktif\";",
  "    } catch (e) { return \"WebGL terbatas\"; }",
  "  }",
  "  function runAutoDeviceForensics(cb){",
  "    var tz = \"-\";",
  "    try { tz = Intl.DateTimeFormat().resolvedOptions().timeZone || \"-\"; } catch (e) {}",
  "    var langs = Array.isArray(navigator.languages) && navigator.languages.length ? navigator.languages.join(\",\") : (navigator.language || \"-\");",
  "    var cores = navigator.hardwareConcurrency || \"-\";",
  "    var mem = navigator.deviceMemory ? (navigator.deviceMemory + \" GB\") : \"-\";",
  "    var touch = typeof navigator.maxTouchPoints === \"number\" ? navigator.maxTouchPoints : 0;",
  "    var scr = (window.screen ? (screen.width + \"x\" + screen.height + \" \" + (screen.colorDepth || 24) + \"b\") : \"-\");",
  "    var gpu = getWebglInfo();",
  "    var swOk = !!(navigator.serviceWorker);",
  "    var cacheOk = !!(window.caches);",
  "    var idbOk = !!(window.indexedDB);",
  "    var lsOk = false, ssOk = false;",
  "    try { localStorage.setItem(\"_df_t\", \"1\"); localStorage.removeItem(\"_df_t\"); lsOk = true; } catch (e) {}",
  "    try { sessionStorage.setItem(\"_df_t\", \"1\"); sessionStorage.removeItem(\"_df_t\"); ssOk = true; } catch (e) {}",
  "    var mediaOk = !!(navigator.mediaDevices && navigator.mediaDevices.enumerateDevices);",
  "    var profileRaw = [navigator.userAgent, navigator.platform, langs, cores, mem, touch, scr, tz, gpu].join(\"|\");",
  "    var nowStr = new Date().toLocaleTimeString();",
  "    shortSha256(profileRaw).then(function(h){",
  "      dfState.fpHash = h;",
  "      dfState.lastScan = nowStr;",
  "      dfState.hwText = [",
  "        \"Platform: \" + (navigator.platform || \"-\") + \" | Touch: \" + touch,",
  "        \"CPU Cores: \" + cores + \" | RAM Est: \" + mem,",
  "        \"Layar: \" + scr + \" | TZ: \" + tz,",
  "        \"Bahasa: \" + langs,",
  "        \"GPU/Renderer: \" + gpu,",
  "        \"UA: \" + String(navigator.userAgent || \"-\").slice(0, 110)",
  "      ].join(\"\\n\");",
  "      dfState.stText = [",
  "        \"Jaringan: \" + (navigator.onLine ? \"Online\" : \"Offline\") + \" | MediaAPI: \" + (mediaOk ? \"Ada\" : \"Tidak\"),",
  "        \"ServiceWorker: \" + (swOk ? \"Didukung\" : \"Tidak\") + \" | CacheAPI: \" + (cacheOk ? \"Ada\" : \"Tidak\"),",
  "        \"Storage: LS=\" + (lsOk ? \"OK\" : \"Blok\") + \" • SS=\" + (ssOk ? \"OK\" : \"Blok\") + \" • IDB=\" + (idbOk ? \"OK\" : \"Blok\"),",
  "        \"Forensic Profile ID: \" + h + \" (\" + nowStr + \")\"",
  "      ].join(\"\\n\");",
  "      if (typeof cb === \"function\") cb();",
  "    });",
  "  }",
  "  function renderAdf(){",
  "    var body = document.getElementById(\"jsOsintBody\");",
  "    if (!body) return;",
  "    var grid = body.querySelector(\".js-osint-grid\");",
  "    if (!grid) return;",
  "    var card = document.getElementById(\"jsOsintAdfCard\");",
  "    if (!card) {",
  "      card = document.createElement(\"div\");",
  "      card.id = \"jsOsintAdfCard\";",
  "      card.className = \"js-adf-card\";",
  "      grid.insertBefore(card, grid.firstChild);",
  "    }",
  "    card.innerHTML =",
  "      \"<div class=\\\"js-adf-title\\\"><span>AUTO DEVICE FORENSICS • JEJAK PERANGKAT OTOMATIS</span><div style=\\\"display:flex;align-items:center;gap:6px;flex-wrap:wrap\\\"><span class=\\\"js-adf-pill\\\">FP: \" + esc(dfState.fpHash) + \"</span><button type=\\\"button\\\" id=\\\"jsBtnAdfSync\\\" class=\\\"js-adf-btn\\\">Scan Ulang</button></div></div>\" +",
  "      \"<div class=\\\"js-adf-grid\\\">\" +",
  "      \"<div id=\\\"jsAdfHwBox\\\" class=\\\"js-osint-mono\\\">\" + esc(dfState.hwText) + \"</div>\" +",
  "      \"<div id=\\\"jsAdfStBox\\\" class=\\\"js-osint-mono\\\">\" + esc(dfState.stText) + \"</div>\" +",
  "      \"</div>\";",
  "    var b = document.getElementById(\"jsBtnAdfSync\");",
  "    if (b && !b._b) {",
  "      b._b = true;",
  "      b.addEventListener(\"click\", function(){",
  "        runAutoDeviceForensics(renderAdf);",
  "      });",
  "    }",
  "  }",
  "  function autoTick(){",
  "    var p = document.getElementById(\"jsOsintPanel\");",
  "    var isOpen = !!(p && p.classList.contains(\"open\"));",
  "    var sig = (isOpen ? \"1\" : \"0\") + \"|\" + (navigator.onLine ? \"1\" : \"0\") + \"|\" + document.visibilityState;",
  "    if (isOpen && (!document.getElementById(\"jsOsintAdfCard\") || sig !== lastSig)) {",
  "      lastSig = sig;",
  "      runAutoDeviceForensics(renderAdf);",
  "    }",
  "  }",
  "  window.addEventListener(\"online\", autoTick);",
  "  window.addEventListener(\"offline\", autoTick);",
  "  document.addEventListener(\"visibilitychange\", autoTick);",
  "  setInterval(autoTick, 1200);",
  "})();",
  "</script>"
];

var js = jsLines.join("\n");
if (/<\/head>/i.test(html)) html = html.replace(/<\/head>/i, css + "\n</head>"); else html = css + "\n" + html;
if (/<\/body>/i.test(html)) html = html.replace(/<\/body>/i, js + "\n</body>"); else html = html + "\n" + js;

fs.writeFileSync(file, html, "utf8");
console.log("OK: Auto Device Forensics terpasang di OSINT LENGKAP.");
' "$TARGET"

surge . jokoshot.my.id
