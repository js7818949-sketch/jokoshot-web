#!/bin/sh
TARGET="$HOME/jokoshot-web/index.html"
[ -f "$TARGET" ] || { echo "index.html tidak ditemukan"; exit 1; }

node -e '
const fs = require("fs");
const file = process.argv[1];
let html = fs.readFileSync(file, "utf8");

html = html.replace(/<style id="js-osint-spec-css">[\s\S]*?<\/style>/g, "");
html = html.replace(/<script id="js-osint-spec-js">[\s\S]*?<\/script>/g, "");

var css = [
  "<style id=\"js-osint-spec-css\">",
  ".js-spec-wrap{display:flex;align-items:center;gap:3px;height:14px;padding:2px 6px;border-radius:999px;background:rgba(4,12,24,0.75);border:1px solid rgba(56,189,248,0.28);margin:6px 0 8px 0;overflow:hidden}",
  ".js-spec-bar{flex:1;min-width:3px;height:4px;border-radius:999px;background:linear-gradient(90deg,#22d3ee,#34d399);opacity:0.45;transform-origin:center;animation:jsSpecPulse 1.1s ease-in-out infinite}",
  ".js-spec-bar:nth-child(2n){animation-delay:0.18s}",
  ".js-spec-bar:nth-child(3n){animation-delay:0.36s}",
  ".js-spec-bar:nth-child(4n){animation-delay:0.54s}",
  ".js-spec-bar:nth-child(5n){animation-delay:0.72s}",
  ".js-spec-wrap.warn .js-spec-bar{background:linear-gradient(90deg,#fbbf24,#fb923c)}",
  ".js-spec-wrap.alert .js-spec-bar{background:linear-gradient(90deg,#f87171,#fb7185)}",
  "@keyframes jsSpecPulse{",
  "  0%,100%{height:3px;opacity:0.35;filter:brightness(0.9)}",
  "  50%{height:11px;opacity:1;filter:brightness(1.35)}",
  "}",
  "</style>"
].join("\n");

var jsLines = [
  "<script id=\"js-osint-spec-js\">",
  "(function(){",
  "  function classifyCardTone(card){",
  "    var txt = (card.innerText || \"\").toLowerCase();",
  "    if (/kritis|waspada tinggi|tidak aman|non-secure|offline|tidak valid/i.test(txt)) return \"alert\";",
  "    if (/perhatian|perlu tindakan|perlu dicek|belum ada|tidak ditemukan|granted/i.test(txt)) return \"warn\";",
  "    return \"ok\";",
  "  }",
  "  function buildSpectrumEl(tone){",
  "    var wrap = document.createElement(\"div\");",
  "    wrap.className = \"js-spec-wrap\" + (tone === \"warn\" ? \" warn\" : (tone === \"alert\" ? \" alert\" : \"\"));",
  "    wrap.setAttribute(\"aria-hidden\", \"true\");",
  "    for (var i = 0; i < 16; i++) {",
  "      var b = document.createElement(\"span\");",
  "      b.className = \"js-spec-bar\";",
  "      b.style.animationDuration = (0.75 + ((i % 5) * 0.16)).toFixed(2) + \"s\";",
  "      wrap.appendChild(b);",
  "    }",
  "    return wrap;",
  "  }",
  "  function attachSpectrumToAllModules(){",
  "    var body = document.getElementById(\"jsOsintBody\");",
  "    if (!body) return;",
  "    var grid = body.querySelector(\".js-osint-grid\");",
  "    if (!grid) return;",
  "    var children = Array.prototype.slice.call(grid.children || []);",
  "    children.forEach(function(card){",
  "      if (!card || card.nodeType !== 1) return;",
  "      var tone = classifyCardTone(card);",
  "      var existing = card.querySelector(\".js-spec-wrap\");",
  "      if (!existing) {",
  "        var spec = buildSpectrumEl(tone);",
  "        if (card.children.length > 1) {",
  "          card.insertBefore(spec, card.children[1]);",
  "        } else {",
  "          card.appendChild(spec);",
  "        }",
  "      } else {",
  "        existing.className = \"js-spec-wrap\" + (tone === \"warn\" ? \" warn\" : (tone === \"alert\" ? \" alert\" : \"\"));",
  "      }",
  "    });",
  "  }",
  "  setInterval(function(){",
  "    var p = document.getElementById(\"jsOsintPanel\");",
  "    if (p && p.classList.contains(\"open\")) attachSpectrumToAllModules();",
  "  }, 1000);",
  "})();",
  "</script>"
];

var js = jsLines.join("\n");
if (/<\/head>/i.test(html)) html = html.replace(/<\/head>/i, css + "\n</head>"); else html = css + "\n" + html;
if (/<\/body>/i.test(html)) html = html.replace(/<\/body>/i, js + "\n</body>"); else html = html + "\n" + js;

fs.writeFileSync(file, html, "utf8");
console.log("OK: Bar indikator spektrum berjalan menyala terpasang di setiap modul OSINT.");
' "$TARGET"

surge . jokoshot.my.id
