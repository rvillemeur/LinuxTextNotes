#!/bin/sh
# Compose le livre en PDF à partir des sources Markdown, au format de
# l'impression à la demande : 17 × 24 cm, marges alternées (intérieure plus
# large), parties et chapitres en page de droite, polices incorporées
# (gropdf -e). La couverture se fournit à part à l'imprimeur.
#
# usage : outils/compose.sh sortie.pdf fichier.md...
#
# Les avertissements de groff vont dans le fichier sortie.log.
set -e
sortie=$1; shift
d=.livre
mkdir -p "$d"
journal=${sortie%.pdf}.log

# Avant .START du premier fichier : pages liminaires numérotées en romain ;
# après .START : page de titre et mentions légales.
avant='.nr md*decalage 0\n.PAGENUM_STYLE roman\n.NO_TOC_ENTRY'
# La table des matières est insérée après la page où se trouve
# TOC_AFTER_HERE ; il faut que cette page soit paire pour que la table
# commence en page de droite, d'où une page vide (non vide pour mom).
# Cette page vide ne porte pas de numéro. md*tdm : numéro de la première
# page de la table des matières, qui poursuit la numérotation romaine.
apres='.if \\n%%2 \\{\\\n.NEWPAGE\n\\&\n.PAGINATE OFF\n.\\}\n.nr md*tdm \\n%%+\\n[#PAGE_NUM_ADJ]+1\n'
n=0
for md in "$@"; do
    if [ $n = 0 ]; then
        outils/md2mom.pl --papier --index --tdm 1 "$md" \
            | sed -e "s|^\.START\$|$avant\n&|" -e '/^\.nr md\*hys/r outils/liminaires.mom'
        printf ".special DJS\n.rchar \\\\[br]\n$apres.TOC_AFTER_HERE\n"
    else
        echo .md*recto
        [ $n = 1 ] && printf '.PAGINATE\n.PAGENUM_STYLE DIGIT\n.PAGENUMBER 1\n'
        outils/md2mom.pl --papier --index "$md" \
            | sed -e '1,/^\.START$/d' -e '/^\.nr md\*hy/d'
    fi
    n=$((n + 1))
done > "$d/corps.mom"

# Bibliographie et index commencent, comme les chapitres, en page de droite.
outils/bibliographie.pl bibliographie.ref | sed 's/^\.NEWPAGE$/.md*recto/' > "$d/bibliographie.mom"
printf '.TOC_HEADER_STRING "Table des matières"\n.TOC_FIRST_PAGENUM \\n[md*tdm]\n.TOC\n' > "$d/tdm.mom"

# Composition sans sortie, pour mesurer : le journal reçoit ce que .tm écrit.
sans_sortie() {
    cat "$d/corps.mom" "$d/bibliographie.mom" "$1" \
        | preconv -e utf8 | groff -z -Tpdf -mom -p -t -F polices 2> "$2" || true
}

# pdfmom insère la table des matières après l'avant-propos ; si
# elle compte un nombre impair de pages, les pages de droite deviennent
# paires après elle, et md*recto doit en tenir compte.
{ printf '.tm1 "TDM-AVANT \\n%%\n'; cat "$d/tdm.mom"
  printf '.tm1 "TDM-APRES \\n%%\n'; } > "$d/tdm-mesure.mom"
sans_sortie "$d/tdm-mesure.mom" "$d/mesure.log"
pages=$(awk '/^TDM-AVANT/ { a = $2 } /^TDM-APRES/ { b = $2 } END { print b - a }' "$d/mesure.log")
sed -i "s/^\.nr md\*decalage .*/.nr md*decalage $((pages % 2))/" "$d/corps.mom"

# Les pages des marques d'index, puis l'index, puis le livre entier.
sans_sortie "$d/tdm.mom" "$d/marques.log"
{ printf '%s\n' '.if (\n%+\n[md*decalage])%2 .BLANKPAGE 1'
  outils/index.pl "$d/marques.log"; } > "$d/index.mom"
cat "$d/corps.mom" "$d/bibliographie.mom" "$d/index.mom" "$d/tdm.mom" \
    | preconv -e utf8 > "$d/livre.utf8.mom"
pdfmom -F polices -p -t -P-e -P-p24c,17c "$d/livre.utf8.mom" 2>&1 >"$sortie" \
    | grep -v '^IX	' > "$journal" || true
if [ -s "$journal" ]; then
    echo "=== Avertissements groff ($journal) ==="; cat "$journal"
fi
