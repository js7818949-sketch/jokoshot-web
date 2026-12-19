#!/bin/sh
TARGET="$HOME/jokoshot-web/index.html"
[ -f "$TARGET" ] || { echo "index.html tidak ditemukan"; exit 1; }

node -e '
const fs = require("fs");
const file = process.argv[1];
let html = fs.readFileSync(file, "utf8");

html = html.replace(/<script id="js-suara-wanita-ai">[\s\S]*?<\/script>/g, "");

var jsLines = [
  "<script id=\"js-suara-wanita-ai\">",
  "(function(){",
  "  var srcUrl = \"./suara_ai.mp3\";",
  "  var elAud = null;",
  "  function getAud(){",
  "    if (!elAud) {",
  "      elAud = document.createElement(\"audio\");",
  "      elAud.preload = \"auto\";",
  "      elAud.src = srcUrl;",
  "      document.body.appendChild(elAud);",
  "    }",
  "    return elAud;",
  "  }",
  "  function playWanita(){",
  "    var a = getAud();",
  "    try {",
  "      a.pause();",
  "      a.currentTime = 0;",
  "      var p = a.play();",
  "      if (p && p.catch) p.catch(function(){});",
  "    } catch (e) {}",
  "  }",
  "  function mountBtn(){",
  "    var bar = document.getElementById(\"jsAiVoiceV2Bar\");",
  "    if (!bar || document.getElementById(\"jsSuaraWanitaBtn\")) return;",
  "    var btn = document.createElement(\"button\");",
  "    btn.type = \"button\";",
  "    btn.id = \"jsSuaraWanitaBtn\";",
  "    btn.className = \"js-aiv2-btn active\";",
  "    btn.textContent = \"Suara Wanita\";",
  "    btn.addEventListener(\"click\", playWanita);",
  "    var stopBtn = document.getElementById(\"jsAiv2Stop\");",
  "    if (stopBtn && stopBtn.parentNode === bar) bar.insertBefore(btn, stopBtn);",
  "    else bar.appendChild(btn);",
  "  }",
  "  setInterval(mountBtn, 1000);",
  "  mountBtn();",
  "})();",
  "</script>"
];

var js = jsLines.join("\n");
if (/<\/body>/i.test(html)) html = html.replace(/<\/body>/i, js + "\n</body>"); else html = html + "\n" + js;

fs.writeFileSync(file, html, "utf8");
console.log("OK: Tombol Suara Wanita terpasang.");
' "$TARGET"

surge . jokoshot.my.id
