#!/bin/sh
TARGET="$HOME/jokoshot-web/index.html"
TMP_OUT="$HOME/jokoshot-web/index.html.tmp.$$"

[ -f "$TARGET" ] || { echo "index.html tidak ditemukan"; exit 1; }

awk '
BEGIN { css_done = 0 }
{
  line = $0
  if (!css_done && line ~ /<\/style>/) {
    print ".topbar { position: fixed !important; top: 0 !important; left: 0 !important; right: 0 !important; z-index: 1200 !important; }"
    print ".drawer { position: fixed !important; top: 60px !important; left: 0 !important; right: 0 !important; z-index: 1190 !important; }"
    print ".wrap { padding-top: 74px !important; }"
    print ".news-list { max-height: none !important; overflow-y: visible !important; }"
    css_done = 1
  }
  print line
}
' "$TARGET" > "$TMP_OUT" && mv "$TMP_OUT" "$TARGET"

echo "OK: Top bar dikunci fixed dan berita disetel ikut scroll halaman."
surge . jokoshot.my.id
