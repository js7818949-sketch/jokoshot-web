#!/bin/sh
TARGET="$HOME/jokoshot-web/index.html"
[ -f "$TARGET" ] || { echo "index.html tidak ditemukan"; exit 1; }

node -e '
const fs = require("fs");
const file = process.argv[1];
let html = fs.readFileSync(file, "utf8");

html = html.replace(/<script id="js-medok-clip-js">[\s\S]*?<\/script>/g, "");

var jsLines = [
  "<script id=\"js-medok-clip-js\">",
  "(function(){",
  "  var clipUrl = \"./medok.mp3\";",
  "  var medokAud = null;",
  "  function getMedokAudio(){",
  "    if (!medokAud) {",
  "      medokAud = document.createElement(\"audio\");",
  "      medokAud.preload = \"auto\";",
  "      medokAud.src = clipUrl;",
  "      document.body.appendChild(medokAud);",
  "    }",
  "    return medokAud;",
  "  }",
  "  function toMedokText(txt){",
  "    if (!txt) return \"\";",
  "    return txt",
  "      .replace(/\\bsaya\\b/gi, \"aku\")",
  "      .replace(/\\banda\\b|\\bkamu\\b/gi, \"kowe\")",
  "      .replace(/\\btidak\\b/gi, \"ora\")",
  "      .replace(/\\bbagaimana\\b/gi, \"piye\")",
  "      .replace(/\\bsudah\\b/gi, \"wis\")",
  "      .replace(/\\bbenar\\b/gi, \"tenan\");",
  "  }",
  "  function fallbackSpeakMedok(txt){",
  "    if (!(\"speechSynthesis\" in window)) return;",
  "    try {",
  "      window.speechSynthesis.cancel();",
  "      var u = new SpeechSynthesisUtterance(toMedokText(txt) || \"Monggo dicek sik, piye kabare?\");",
  "      u.lang = \"id-ID\";",
  "      u.pitch = 1.24;",
  "      u.rate = 1.04;",
  "      window.speechSynthesis.speak(u);",
  "    } catch (e) {}",
  "  }",
  "  function playMedokClip(){",
  "    var bar = document.getElementById(\"jsAiVoiceV2Bar\");",
  "    var root = bar ? bar.parentNode : document.body;",
  "    var sampleTxt = \"\";",
  "    if (root) {",
  "      var divs = root.querySelectorAll(\"div, p\");",
  "      for (var i = divs.length - 1; i >= 0; i--) {",
  "        var t = (divs[i].innerText || \"\").replace(/^\\s+|\\s+$/g, \"\");",
  "        if (t.length >= 6 && t.length <= 500 && t.indexOf(\"Tulis pesan...\") === -1 && t.indexOf(\"Suara AI:\") === -1) {",
  "          sampleTxt = t.replace(/^JOKO\\s*SHOT\\s*AI\\s*/i, \"\");",
  "          break;",
  "        }",
  "      }",
  "    }",
  "    var a = getMedokAudio();",
  "    try {",
  "      a.pause();",
  "      a.currentTime = 0;",
  "      var p = a.play();",
  "      if (p && p.catch) {",
  "        p.catch(function(){ fallbackSpeakMedok(sampleTxt); });",
  "      }",
  "    } catch (e) {",
  "      fallbackSpeakMedok(sampleTxt);",
  "    }",
  "  }",
  "  function mountMedokBtn(){",
  "    var bar = document.getElementById(\"jsAiVoiceV2Bar\");",
  "    if (!bar || document.getElementById(\"jsAiv2MedokBtn\")) return;",
  "    var btn = document.createElement(\"button\");",
  "    btn.type = \"button\";",
  "    btn.id = \"jsAiv2MedokBtn\";",
  "    btn.className = \"js-aiv2-btn\";",
  "    btn.textContent = \"Klip Medok\";",
  "    btn.addEventListener(\"click\", playMedokClip);",
  "    var stopBtn = document.getElementById(\"jsAiv2Stop\");",
  "    if (stopBtn && stopBtn.parentNode === bar) {",
  "      bar.insertBefore(btn, stopBtn);",
  "    } else {",
  "      bar.appendChild(btn);",
  "    }",
  "  }",
  "  setInterval(mountMedokBtn, 1000);",
  "  mountMedokBtn();",
  "})();",
  "</script>"
];

var js = jsLines.join("\n");
if (/<\/body>/i.test(html)) html = html.replace(/<\/body>/i, js + "\n</body>"); else html = html + "\n" + js;

fs.writeFileSync(file, html, "utf8");
console.log("OK: Tombol Klip Medok (./medok.mp3) terpasang.");
' "$TARGET"

surge . jokoshot.my.id
