#!/bin/sh
TARGET="$HOME/jokoshot-web/index.html"
[ -f "$TARGET" ] || { echo "index.html tidak ditemukan"; exit 1; }

python3 - "$TARGET" <<'PY'
import sys, re

path = sys.argv[1]
with open(path, "r", encoding="utf-8", errors="ignore") as f:
    html = f.read()

hor_css = """
.spec-track {
  height: 16px !important;
  padding: 3px 5px !important;
  border-radius: 10px !important;
  background: #050914 !important;
  border: 1px solid var(--border-line) !important;
  display: flex !important;
  align-items: stretch !important;
  gap: 2px !important;
  overflow: hidden !important;
}
.led-seg {
  flex: 1 1 0 !important;
  height: 100% !important;
  border-radius: 2px !important;
  transition: opacity 0.12s linear, filter 0.12s linear, background-color 0.2s ease !important;
  will-change: opacity, filter !important;
}
.led-seg.ok { background: #22c55e !important; box-shadow: 0 0 6px rgba(34, 197, 94, 0.55) !important; }
.led-seg.warn { background: #eab308 !important; box-shadow: 0 0 6px rgba(234, 179, 8, 0.55) !important; }
.led-seg.bad { background: #ef4444 !important; box-shadow: 0 0 7px rgba(239, 68, 68, 0.65) !important; }
.led-seg.dim { opacity: 0.18 !important; filter: brightness(0.6) !important; box-shadow: none !important; }
"""

html = re.sub(r'\.spec-track\s*\{[^}]*\}\s*', '', html)
html = re.sub(r'\.led-seg\s*\{[^}]*\}\s*', '', html)
html = re.sub(r'\.led-seg\.(ok|warn|bad|dim)\s*\{[^}]*\}\s*', '', html)

if "</style>" in html:
    html = html.replace("</style>", hor_css + "\n</style>", 1)

hor_js = """
(function(){
  if (typeof ledBank === "undefined" || typeof specState === "undefined") return;
  function tickHorizontal(now){
    var t = now * 0.0085;
    Object.keys(ledBank).forEach(function(k, idx){
      var st = specState[k] || { pct: 50, lvl: "warn" };
      var segs = ledBank[k] || [];
      var litCount = Math.max(2, Math.round((st.pct / 100) * segs.length));
      var wavePos = (t * 2.4 + idx * 4.5) % (segs.length + 6);
      for (var i = 0; i < segs.length; i++){
        var el = segs[i];
        el.style.height = "100%";
        if (i < litCount){
          var dist = Math.abs(i - wavePos);
          var sweepBoost = Math.max(0, 1 - dist / 3.2);
          var op = Math.min(1, 0.52 + sweepBoost * 0.48);
          var bright = (0.85 + sweepBoost * 0.45).toFixed(2);
          el.className = "led-seg " + st.lvl;
          el.style.opacity = op.toFixed(2);
          el.style.filter = "brightness(" + bright + ")";
        } else {
          el.className = "led-seg dim";
          el.style.opacity = "0.18";
          el.style.filter = "brightness(0.6)";
        }
      }
    });
    requestAnimationFrame(tickHorizontal);
  }
  requestAnimationFrame(tickHorizontal);
})();
"""

if "tickHorizontal" not in html and "</body>" in html:
    html = html.replace("</body>", "<script>\n" + hor_js + "\n</script>\n</body>", 1)

with open(path, "w", encoding="utf-8") as f:
    f.write(html)
print("OK: Spektrum horizontal menyala terpasang.")
PY

surge . jokoshot.my.id
