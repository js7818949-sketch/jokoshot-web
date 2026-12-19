#!/bin/sh
TARGET="$HOME/jokoshot-web/index.html"
TMP_OUT="$HOME/jokoshot-web/index.html.tmp.$$"

[ -f "$TARGET" ] || { echo "index.html tidak ditemukan"; exit 1; }

# Hapus teks kode spektrum yang sempat bocor di luar/setelah </html> atau </footer>
python3 - "$TARGET" "$TMP_OUT" <<'PY'
import sys, re

src, dst = sys.argv[1], sys.argv[2]
with open(src, "r", encoding="utf-8", errors="ignore") as f:
    html = f.read()

# Bersihkan sisa teks "(function(){ var tracks = document.querySelectorAll(".spec-track")..." jika muncul sebagai teks biasa
html = re.sub(r'\(function\(\)\{\s*var tracks = document\.querySelectorAll\("\.spec-track"\);[\s\S]*?requestAnimationFrame\(tickSpectrum\);\s*\}\)\(\);', '', html)

# Pastikan CSS segmen LED ada di dalam <style>
led_css = """
.spec-track { height: 22px !important; padding: 3px 5px !important; border-radius: 10px !important; background: #050914 !important; border: 1px solid var(--border-line) !important; display: flex !important; align-items: flex-end !important; gap: 2px !important; overflow: hidden !important; }
.spec-bar { display: none !important; }
.led-seg { flex: 1 1 0; height: 35%; border-radius: 2px; transition: height 0.08s linear, background-color 0.2s ease, box-shadow 0.2s ease; will-change: height; }
.led-seg.ok { background: #22c55e; box-shadow: 0 0 6px rgba(34,197,94,0.65); }
.led-seg.warn { background: #eab308; box-shadow: 0 0 6px rgba(234,179,8,0.65); }
.led-seg.bad { background: #ef4444; box-shadow: 0 0 7px rgba(239,68,68,0.75); }
.led-seg.dim { opacity: 0.22; box-shadow: none; }
"""
if ".led-seg" not in html and "</style>" in html:
    html = html.replace("</style>", led_css + "\n</style>", 1)

# Pasang animasi LED di dalam <script> terakhir sebelum </body>
led_js = """
(function(){
  var tracks = document.querySelectorAll(".spec-track");
  if (!tracks.length) return;
  var state = {
    barConnType: { pct: 75, lvl: "ok" },
    barSpeed: { pct: 35, lvl: "warn" },
    barDns: { pct: 80, lvl: "ok" },
    barLoc: { pct: 60, lvl: "warn" },
    barSys: { pct: 70, lvl: "ok" }
  };
  var barsByTrack = {};
  tracks.forEach(function(tr){
    var barEl = tr.querySelector(".spec-bar");
    var key = barEl ? barEl.id : null;
    if (!key) return;
    tr.innerHTML = "";
    var segs = [];
    for (var i = 0; i < 24; i++){
      var s = document.createElement("span");
      s.className = "led-seg ok";
      tr.appendChild(s);
      segs.push(s);
    }
    barsByTrack[key] = segs;
  });
  var origSetSpec = window.setSpec;
  window.setSpec = function(barId, pct, level){
    if (state[barId]){
      state[barId].pct = Math.max(8, Math.min(100, Number(pct) || 15));
      state[barId].lvl = level || "warn";
    }
    if (typeof origSetSpec === "function") { try { origSetSpec(barId, pct, level); } catch (_){} }
  };
  function tickSpectrum(now){
    var t = now * 0.0065;
    Object.keys(barsByTrack).forEach(function(key, idx){
      var st = state[key] || { pct: 50, lvl: "warn" };
      var segs = barsByTrack[key];
      var activeCount = Math.max(2, Math.round((st.pct / 100) * segs.length));
      for (var i = 0; i < segs.length; i++){
        var wave = Math.sin(t + i * 0.55 + idx * 1.3);
        var pulse = 0.55 + 0.45 * Math.abs(Math.cos(t * 1.4 - i * 0.35 + idx));
        var isLit = i < activeCount;
        var h = isLit ? Math.max(22, Math.min(100, Math.round((35 + pulse * 65) * (0.75 + 0.25 * wave)))) : 16;
        var el = segs[i];
        el.style.height = h + "%";
        el.className = "led-seg " + (isLit ? st.lvl : "dim");
      }
    });
    requestAnimationFrame(tickSpectrum);
  }
  requestAnimationFrame(tickSpectrum);
})();
"""
if "barsByTrack" not in html and "</body>" in html:
    html = html.replace("</body>", "<script>\n" + led_js + "\n</script>\n</body>", 1)

with open(dst, "w", encoding="utf-8") as f:
    f.write(html)
PY

mv "$TMP_OUT" "$TARGET"
echo "OK: Halaman dibersihkan dan spektrum LED dipasang normal."
surge . jokoshot.my.id
