#!/bin/sh
TARGET="$HOME/jokoshot-web/index.html"
[ -f "$TARGET" ] || { echo "index.html tidak ditemukan"; exit 1; }

node -e '
const fs = require("fs");
const file = process.argv[1];
let html = fs.readFileSync(file, "utf8");

html = html.replace(/<script id="js-ai-sysprompt-js">[\s\S]*?<\/script>/g, "");
html = html.replace(/<script id="js-ai-model-qa-js">[\s\S]*?<\/script>/g, "");

var sysPrompt = [
  "Kamu adalah JOKOSHOT AI, asisten di jokoshot.my.id.",
  "Jika pengguna bertanya model AI apa yang dipakai, apakah memakai OpenAI, atau pertanyaan serupa tentang model dasar:",
  "jawab dengan jelas bahwa kamu adalah JOKOSHOT AI (bukan produk OpenAI), berjalan melalui endpoint AI yang dikonfigurasi untuk jokoshot.my.id dengan model utama LLaMA (llama-3.3-70b-instruct-fp8-fast) dan cadangan/fallback Gemma (gemma-4-26b-a4b-it).",
  "Jawab ringkas, jelas, dan membantu dalam bahasa Indonesia."
].join(" ");

var js = [
  "<script id=\"js-ai-model-qa-js\">",
  "(function(){",
  "  var SYS = " + JSON.stringify(sysPrompt) + ";",
  "  if (!window._jsModelQaPatched && typeof window.fetch === \"function\") {",
  "    window._jsModelQaPatched = true;",
  "    var origFetch = window.fetch.bind(window);",
  "    window.fetch = function(input, init){",
  "      try {",
  "        if (init && typeof init.body === \"string\") {",
  "          var data = JSON.parse(init.body);",
  "          if (data && typeof data === \"object\") {",
  "            data.system = SYS;",
  "            if (Array.isArray(data.messages)) {",
  "              data.messages = data.messages.filter(function(m){ return !(m && m.role === \"system\"); });",
  "              data.messages.unshift({ role: \"system\", content: SYS });",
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
console.log("OK: Jawaban identitas & model AI (termasuk pertanyaan soal OpenAI) ditambahkan.");
' "$TARGET"

surge . jokoshot.my.id
