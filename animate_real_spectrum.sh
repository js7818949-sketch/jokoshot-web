#!/bin/sh
TARGET="$HOME/jokoshot-web/index.html"
TMP_OUT="$HOME/jokoshot-web/index.html.tmp.$$"

[ -f "$TARGET" ] || { echo "index.html tidak ditemukan"; exit 1; }

awk '
BEGIN { css_done = 0; js_done = 0 }
{
  line = $0

  if (!css_done && line ~ /<\/style>/) {
    print ".spec-track { height: 22px !important; padding: 3px 5px !important; border-radius: 10px !important; background: #050914 !important; border: 1px solid var(--border-line) !important; display: flex !important; align-items: flex-end !important; gap: 2px !important; overflow: hidden !important; }"
    print ".spec-bar { display: none !important; }"
    print ".led-seg { flex: 1 1 0; height: 35%; border-radius: 2px; transition: height 0.08s linear, background-color 0.2s ease, box-shadow 0.2s ease; will-change: height; }"
    print ".led-seg.ok { background: #22c55e; box-shadow: 0 0 6px rgba(34,197,94,0.65); }"
    print ".led-seg.warn { background: #eab308; box-shadow: 0 0 6px rgba(234,179,8,0.65); }"
    print ".led-seg.bad { background: #ef4444; box-shadow: 0 0 7px rgba(239,68,68,0.75); }"
    print ".led-seg.dim { opacity: 0.22; box-shadow: none; }"
    css_done = 1
  }

  if (!js_done && line ~ /<\/script>/) {
    print "(function(){"
    print "  var tracks = document.querySelectorAll(\".spec-track\");"
    print "  var state = {"
    print "    barConnType: { pct: 75, lvl: \"ok\" },"
    print "    barSpeed: { pct: 35, lvl: \"warn\" },"
    print "    barDns: { pct: 80, lvl: \"ok\" },"
    print "    barLoc: { pct: 60, lvl: \"warn\" },"
    print "    barSys: { pct: 70, lvl: \"ok\" }"
    print "  };"
    print "  var barsByTrack = {};"
    print "  tracks.forEach(function(tr){"
    print "    var barEl = tr.querySelector(\".spec-bar\");"
    print "    var key = barEl ? barEl.id : null;"
    print "    if (!key) return;"
    print "    tr.innerHTML = \"\";"
    print "    var segs = [];"
    print "    for (var i = 0; i < 24; i++){"
    print "      var s = document.createElement(\"span\");"
    print "      s.className = \"led-seg ok\";"
    print "      tr.appendChild(s);"
    print "      segs.push(s);"
    print "    }"
    print "    barsByTrack[key] = segs;"
    print "  });"
    print "  var origSetSpec = window.setSpec;"
    print "  window.setSpec = function(barId, pct, level){"
    print "    if (state[barId]){"
    print "      state[barId].pct = Math.max(8, Math.min(100, Number(pct) || 15));"
    print "      state[barId].lvl = level || \"warn\";"
    print "    }"
    print "    if (typeof origSetSpec === \"function\") { try { origSetSpec(barId, pct, level); } catch (_){} }"
    print "  };"
    print "  function tickSpectrum(now){"
    print "    var t = now * 0.0065;"
    print "    Object.keys(barsByTrack).forEach(function(key, idx){"
    print "      var st = state[key] || { pct: 50, lvl: \"warn\" };"
    print "      var segs = barsByTrack[key];"
    print "      var activeCount = Math.max(2, Math.round((st.pct / 100) * segs.length));"
    print "      for (var i = 0; i < segs.length; i++){"
    print "        var wave = Math.sin(t + i * 0.55 + idx * 1.3);"
    print "        var pulse = 0.55 + 0.45 * Math.abs(Math.cos(t * 1.4 - i * 0.35 + idx));"
    print "        var isLit = i < activeCount;"
    print "        var h = isLit ? Math.max(22, Math.min(100, Math.round((35 + pulse * 65) * (0.75 + 0.25 * wave)))) : 16;"
    print "        var el = segs[i];"
    print "        el.style.height = h + \"%\";"
    print "        el.className = \"led-seg \" + (isLit ? st.lvl : \"dim\");"
    print "      }"
    print "    });"
    print "    requestAnimationFrame(tickSpectrum);"
    print "  }"
    print "  requestAnimationFrame(tickSpectrum);"
    print "})();"
    js_done = 1
  }

  print line
}
' "$TARGET" > "$TMP_OUT" && mv "$TMP_OUT" "$TARGET"

echo "OK: Spektrum lampu LED bergerak real-time terpasang."
surge . jokoshot.my.id
