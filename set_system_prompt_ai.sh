#!/bin/sh
TARGET="$HOME/jokoshot-web/index.html"
[ -f "$TARGET" ] || { echo "index.html tidak ditemukan"; exit 1; }

node -e '
const fs = require("fs");
const file = process.argv[1];
let html = fs.readFileSync(file, "utf8");

html = html.replace(/<script id="js-ai-sysprompt-js">[\s\S]*?<\/script>/g, "");

var sysPrompt = "Kamu adalah JOKOSHOT AI, asisten keamanan, pemantauan, dan analisis di jokoshot.my.id. Jawab dengan jelas, ringkas, dan membantu dalam bahasa Indonesia. Jangan menyebut nama model dasar internal secara mentah kecuali ditanya teknis konfigurasi.";

var js = [
  "<script id=\"js-ai-sysprompt-js\">",
  "(function(){",
  "  var SYS = " + JSON.stringify(sysPrompt) + ";",
  "  if (!window._jsSysPatched && typeof window.fetch === \"function\") {",
  "    window._jsSysPatched = true;",
  "    var origFetch = window.fetch.bind(window);",
  "    window.fetch = function(input, init){",
  "      try {",
  "        if (init && typeof init.body === \"string\") {",
  "          var data = JSON.parse(init.body);",
  "          if (data && typeof data === \"object\") {",
  "            if (!data.system) data.system = SYS;",
  "            if (Array.isArray(data.messages)) {",
  "              var hasSys = data.messages.some(function(m){ return m && m.role === \"system\"; });",
  "              if (!hasSys) data.messages.unshift({ role: \"system\", content: SYS });",
  "            }",
  "            init = Object.assign({}, init, { body: JSON.stringify(data) });",
  "          }",
  "        }",
  "      } catch (e) {}",
  "      return origFetch(input, init);",
  "    };",
  "  }",
  "})();",
  "</script>"
].join("\n");

if (/<\/body>/i.test(html)) html = html.replace(/<\/body>/i, js + "\n</body>");
else html = html + "\n" + js;

fs.writeFileSync(file, html, "utf8");
console.log("OK: System prompt identitas JOKOSHOT AI ditambahkan.");
' "$TARGET"

surge . jokoshot.my.id
