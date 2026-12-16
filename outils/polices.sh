#!/bin/sh
# Prépare pour gropdf une police de code qui couvre les traits de boîte
# (├─┐ des arborescences et des tableaux dessinés) et les quelques caractères
# absents des polices PDF de base.
#
# Les fontes Courier (CR, CB, CI, CBI) sont remplacées par DejaVu Sans Mono,
# et DejaVu Sans (DJS) sert de police de secours pour le reste (émoji). Les
# TrueType sont trouvées par fc-match, converties en Type 1 par fontforge,
# puis décrites pour groff par afmtodit.
#
# Usage : outils/polices.sh [répertoire]   (par défaut : polices)
# Puis : groff -F polices ...

set -e
dest=${1:-polices}
dev=$dest/devpdf
carte=
for d in /usr/share/groff/current /usr/share/groff/* /usr/local/share/groff/current; do
  [ -f "$d/font/devpdf/map/text.map" ] && { carte=$d/font/devpdf/map/text.map; break; }
done
[ -n "$carte" ] || { echo "$0 : text.map de groff introuvable" >&2; exit 1; }

mkdir -p "$dev"
: > "$dev/download"
while read -r nom motif; do
  ttf=$(fc-match -f '%{file}' "$motif")
  case $ttf in
    *DejaVu*) ;;
    *) echo "$0 : « $motif » introuvable (paquet DejaVu absent ?)" >&2; exit 1 ;;
  esac
  base=$dev/$nom
  fontforge -lang=ff -c 'Open($1); Generate($2)' "$ttf" "$base.pfa" 2>/dev/null
  afmtodit -i0 "$base.afm" "$carte" "$base" 2>/dev/null
  # Pas de ligatures dans le code : « profile » ne doit pas devenir « proﬁle ».
  case $nom in C*) sed -i '/^ligatures/d' "$base" ;; esac
  interne=$(sed -n 's/^internalname //p' "$base")
  printf '\t%s\t%s\n' "$interne" "$(cd "$dev" && pwd)/$nom.pfa" >> "$dev/download"
  rm -f "$base.afm"
done <<'LISTE'
CR	DejaVu Sans Mono:style=Book
CB	DejaVu Sans Mono:style=Bold
CI	DejaVu Sans Mono:style=Oblique
CBI	DejaVu Sans Mono:style=Bold Oblique
DJS	DejaVu Sans:style=Book
LISTE
# Courier d'origine sous d'autres noms (KCR, KCB, KCI, KCBI) : les schémas
# pic ont été dessinés à sa chasse. (Pas KR, KB… : ps.tmac en fait des
# alias de Bookman.)
sys=${carte%/map/text.map}
# gropdf doit aussi savoir où trouver Courier : sans ligne dans download,
# il la remplace en silence par une autre police (Bookman).
for f in R B I BI; do
  sed "s/^name C$f\$/name KC$f/" "$sys/C$f" > "$dev/KC$f"
  interne=$(sed -n 's/^internalname //p' "$dev/KC$f")
  awk -F '\t' -v n="$interne" -v OFS='\t' '$2 == n { sub(/^\*/, "", $3); print }' "$sys/download" >> "$dev/download"
done
echo "Polices prêtes dans $dev"
