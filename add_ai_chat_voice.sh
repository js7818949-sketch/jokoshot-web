#!/bin/sh
TARGET="$HOME/jokoshot-web/index.html"
[ -f "$TARGET" ] || { echo "index.html tidak ditemukan"; exit 1; }

node -e '
const fs = require("fs");
const file = process.argv[1];
let html = fs.readFileSync(file, "utf8");

html = html.replace(/<style id="js-ai-voice-css">[\s\S]*?<\/style>/g, "");
html = html.replace(/<script id="js-ai-voice-js">[\s\S]*?<\/script>/g, "");

var css = [
  "<style id=\"js-ai-voice-css\">",
  ".js-aiv-bar{display:flex;align-items:center;gap:6px;flex-wrap:wrap;margin:6px 0 8px 0;padding:8px 10px;border-radius:12px;background:#0c162b;border:1px solid rgba(56,189,248,0.42)}",
  ".js-aiv-btn{height:27px;padding:0 10px;border-radius:999px;border:1px solid rgba(148,163,184,0.35);background:#13213d;color:#f1f5f9;font-size:11px;font-weight:700;cursor:pointer}",
  ".js-aiv-btn.active{border-color:#22c55e;color:#4ade80;background:rgba(34,197,94,0.16)}",
  ".js-aiv-lbl{font-size:10.5px;color:#94a3b8;font-weight:700;margin-left:auto}",
  "</style>"
].join("\n");

var jsLines = [
  "<script id=\"js-ai-voice-js\">",
  "(function(){",
  "  var autoSpeak = true;",
  "  var lastSpoken = \"\";",
  "  var observerBound = false;",
  "  function isAiChatVisible(){",
  "    var txt = document.body ? (document.body.innerText || \"\") : \"\";",
  "    return txt.indexOf(\"JOKOSHOT AI CHAT\") !== -1 && txt.indexOf(\"Tulis pesan...\") !== -1;",
  "  }",
  "  function findAiChatContainer(){",
  "    var all = document.querySelectorAll(\"section, div, article, main\");",
  "    var best = null;",
  "    var bestLen = Infinity;",
  "    for (var i = 0; i < all.length; i++) {",
  "      var el = all[i];",
  "      if (!el || el.id === \"jsAiVoiceBar\") continue;",
  "      var t = el.innerText || \"\";",
  "      if (t.indexOf(\"JOKOSHOT AI CHAT\") !== -1 && t.indexOf(\"Tulis pesan...\") !== -1 && t.length < bestLen) {",
  "        best = el;",
  "        bestLen = t.length;",
  "      }",
  "    }",
  "    return best;",
  "  }",
  "  function getLatestAiReply(container){",
  "    if (!container) return \"\";",
  "    var nodes = container.querySelectorAll(\"div, p, li, article\");",
  "    for (var i = nodes.length - 1; i >= 0; i--) {",
  "      var n = nodes[i];",
  "      var raw = (n.innerText || \"\").replace(/^\\s+|\\s+$/g, \"\");",
  "      if (!raw || raw.length < 6 || raw.length > 900) continue;",
  "      if (raw.indexOf(\"JOKO SHOT AI\") !== -1 || raw.indexOf(\"JOKOSHOT AI CHAT\") === -1) {",
  "        if (raw.indexOf(\"Tulis pesan...\") === -1 && raw.indexOf(\"Suara AI:\") === -1) {",
  "          var cleaned = raw.replace(/^JOKO\\s*SHOT\\s*AI\\s*/i, \"\").replace(/^\\s+|\\s+$/g, \"\");",
  "          if (cleaned.length >= 6) return cleaned;",
  "        }",
  "      }",
  "    }",
  "    return \"\";",
  "  }",
  "  function speakText(txt, force){",
  "    if (!txt) return;",
  "    if (!force && (!autoSpeak || txt === lastSpoken)) return;",
  "    if (!(\"speechSynthesis\" in window)) return;",
  "    try {",
  "      window.speechSynthesis.cancel();",
  "      var u = new SpeechSynthesisUtterance(txt);",
  "      u.lang = \"id-ID\";",
  "      u.rate = 1.0;",
  "      u.pitch = 1.02;",
  "      var voices = window.speechSynthesis.getVoices ? window.speechSynthesis.getVoices() : [];",
  "      for (var i = 0; i < voices.length; i++) {",
  "        if (voices[i] && /id(-|_|$)/i.test(voices[i].lang || \"\")) {",
  "          u.voice = voices[i];",
  "          break;",
  "        }",
  "      }",
  "      lastSpoken = txt;",
  "      window.speechSynthesis.speak(u);",
  "    } catch (e) {}",
  "  }",
  "  function mountVoiceBar(){",
  "    var host = findAiChatContainer();",
  "    var existing = document.getElementById(\"jsAiVoiceBar\");",
  "    if (!isAiChatVisible() || !host) {",
  "      if (existing && existing.parentNode) existing.parentNode.removeChild(existing);",
  "      return;",
  "    }",
  "    if (!existing) {",
  "      existing = document.createElement(\"div\");",
  "      existing.id = \"jsAiVoiceBar\";",
  "      existing.className = \"js-aiv-bar\";",
  "      existing.innerHTML =",
  "        \"<button type=\\\"button\\\" id=\\\"jsAivAuto\\\" class=\\\"js-aiv-btn active\\\">Suara AI: ON</button>\" +",
  "        \"<button type=\\\"button\\\" id=\\\"jsAivRead\\\" class=\\\"js-aiv-btn\\\">Bacakan</button>\" +",
  "        \"<button type=\\\"button\\\" id=\\\"jsAivStop\\\" class=\\\"js-aiv-btn\\\">Stop</button>\" +",
  "        \"<span id=\\\"jsAivStatus\\\" class=\\\"js-aiv-lbl\\\">TTS id-ID</span>\";",
  "      var inp = host.querySelector(\"input[placeholder*=\\\"Tulis pesan\\\"], textarea[placeholder*=\\\"Tulis pesan\\\"]\");",
  "      var inpWrap = inp ? inp.parentNode : null;",
  "      while (inpWrap && inpWrap.parentNode && inpWrap.parentNode !== host && inpWrap.children.length < 2) {",
  "        inpWrap = inpWrap.parentNode;",
  "      }",
  "      if (inpWrap && inpWrap.parentNode === host) {",
  "        host.insertBefore(existing, inpWrap);",
  "      } else {",
  "        host.appendChild(existing);",
  "      }",
  "      document.getElementById(\"jsAivAuto\").addEventListener(\"click\", function(){",
  "        autoSpeak = !autoSpeak;",
  "        this.className = autoSpeak ? \"js-aiv-btn active\" : \"js-aiv-btn\";",
  "        this.textContent = \"Suara AI: \" + (autoSpeak ? \"ON\" : \"OFF\");",
  "        if (!autoSpeak && \"speechSynthesis\" in window) { try { window.speechSynthesis.cancel(); } catch (e) {} }",
  "      });",
  "      document.getElementById(\"jsAivRead\").addEventListener(\"click\", function(){",
  "        var latest = getLatestAiReply(host);",
  "        if (latest) speakText(latest, true);",
  "      });",
  "      document.getElementById(\"jsAivStop\").addEventListener(\"click\", function(){",
  "        if (\"speechSynthesis\" in window) { try { window.speechSynthesis.cancel(); } catch (e) {} }",
  "      });",
  "    }",
  "    if (!observerBound && typeof MutationObserver !== \"undefined\") {",
  "      observerBound = true;",
  "      var mo = new MutationObserver(function(){",
  "        if (!isAiChatVisible()) return;",
  "        var curHost = findAiChatContainer();",
  "        var latest = getLatestAiReply(curHost);",
  "        if (latest && latest !== lastSpoken) speakText(latest, false);",
  "      });",
  "      mo.observe(host, { childList: true, subtree: true, characterData: true });",
  "    }",
  "  }",
  "  setInterval(mountVoiceBar, 1000);",
  "  mountVoiceBar();",
  "})();",
  "</script>"
];

var js = jsLines.join("\n");
if (/<\/head>/i.test(html)) html = html.replace(/<\/head>/i, css + "\n</head>"); else html = css + "\n" + html;
if (/<\/body>/i.test(html)) html = html.replace(/<\/body>/i, js + "\n</body>"); else html = html + "\n" + js;

fs.writeFileSync(file, html, "utf8");
console.log("OK: Fitur Audio AI khusus JOKOSHOT AI CHAT terpasang.");
' "$TARGET"

surge . jokoshot.my.id
