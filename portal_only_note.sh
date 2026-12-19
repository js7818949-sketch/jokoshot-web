#!/bin/sh
TARGET="$HOME/jokoshot-web/index.html"
TMP_OUT="$HOME/jokoshot-web/index.html.tmp.$$"

[ -f "$TARGET" ] || { echo "index.html tidak ditemukan"; exit 1; }

awk '
BEGIN { added_note = 0; added_js = 0 }
{
  line = $0
  if (!added_note && line ~ /<\/form>/) {
    print line
    print "<div id=\"portalFooterNote\" style=\"margin-top:10px;font-size:11px;color:var(--text-muted);line-height:1.45;\">Sumber otomatis: Feed publik &amp; catatan portal (hanya tampil di PORTAL BERITA).</div>"
    added_note = 1
    next
  }
  if (!added_js && line ~ /navBtns\.forEach\(function\(b\)/) {
    print "      var portalNoteEl = document.getElementById(\"portalFooterNote\");"
    print "      var origSwitchMod = switchMod;"
    print "      switchMod = function(name) {"
    print "        origSwitchMod(name);"
    print "        if (portalNoteEl) { portalNoteEl.style.display = (name === \"home\") ? \"block\" : \"none\"; }"
    print "      };"
    added_js = 1
  }
  print line
}
' "$TARGET" > "$TMP_OUT" && mv "$TMP_OUT" "$TARGET"

echo "OK: Keterangan portal disetel hanya tampil di modul PORTAL BERITA."
surge . jokoshot.my.id
