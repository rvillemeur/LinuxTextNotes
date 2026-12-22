#!/bin/sh
# Compose le livre en PDF à partir des sources Markdown, au format de
# l'impression à la demande : 17,8 × 25,4 cm (format « Executive » de Lulu),
# marges alternées (2,6 cm à l'intérieur, au-dessus du minimum de Lulu de
# 2,54 cm pour 151 à 400 pages), parties et chapitres en page de droite,
# polices incorporées (gropdf -e). La couverture se fournit à part à l'imprimeur.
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
# La table des matières, composée en dernier, est placée par pdfmom juste
# avant la page de la partie I (marque MOM:TOC, mode « before » de -mom).
# Elle compte un nombre pair de pages (voir plus bas) : la partie I et la
# table des matières commencent toutes deux en page de droite.
# En tête de la page de la partie I : la marque, et dans md*tdm le numéro
# romain qu'aurait cette page, que la table des matières reprend.
partie1='.tm1 "PARTIE1 \\n%% \\n[#T_MARGIN]\n.nr md*tdm \\n%%+\\n[#PAGE_NUM_ADJ]\n.nr TOC_BH 1\n.pdfpagename MOM:TOC\n.PAGINATE\n.PAGENUM_STYLE DIGIT\n.PAGENUMBER 1\n'
n=0
for md in "$@"; do
    if [ $n = 0 ]; then
        # Pas de marques d'index dans l'avant-propos : ses pages sont
        # numérotées en romain, mais \n% y vaut 1, 2, 3… et l'index les
        # confondrait avec celles de la partie I.
        outils/md2mom.pl --papier --tdm 1 "$md" \
            | sed -e "s|^\.START\$|$avant\n&|" -e '/^\.nr md\*hys/r outils/liminaires.mom'
        printf ".special DJS\n.rchar \\\\[br]\n"
    else
        echo .md*recto
        [ $n = 1 ] && printf "$partie1"
        outils/md2mom.pl --papier --index "$md" \
            | sed -e '1,/^\.START$/d' -e '/^\.nr md\*hy/d'
    fi
    n=$((n + 1))
done > "$d/corps.mom"

# Bibliographie et index commencent, comme les chapitres, en page de droite.
outils/bibliographie.pl bibliographie.ref | sed 's/^\.NEWPAGE$/.md*recto/' > "$d/bibliographie.mom"
# La table des matières, composée en dernier, n'alterne pas ses marges
# comme le reste du livre : elle prend des marges égales, à la largeur de
# la marge intérieure (2,6 cm), quelle que soit la page. Ses entrées sont
# des liens, composés dans la couleur des liens en vigueur à la fin du
# document : noir, pour l'impression. Son titre a pour ligne de base la
# marge du haut, comme la première ligne des autres pages : par défaut,
# -mom le place une ligne plus haut (T_MARGIN - DOC_LEAD), dans la marge de
# sécurité de 0,5 in de Lulu.
printf '%s\n' '.PDF_LINK_COLOR 0 0 0' \
    '.TOC_HEADER_STRING "Table des matières"' '.TOC_FIRST_PAGENUM \n[md*tdm]' \
    '.TOC_PAGE_SETTINGS' '\!.DOC_LEFT_MARGIN 2.6c' '\!.DOC_RIGHT_MARGIN 2.6c' '.TOC_PAGE_SETTINGS END' \
    '.TOC_HEADER_V_POS \n[#T_MARGIN]u+\n[#DOC_LEAD]u' \
    '.TOC' > "$d/tdm.mom"

# Composition sans sortie, pour mesurer : le journal reçoit ce que .tm écrit.
sans_sortie() {
    cat "$d/corps.mom" "$d/bibliographie.mom" "$1" \
        | preconv -e utf8 | groff -z -Tpdf -mom -p -t -F polices 2> "$2" || true
}

# Si la table des matières compte un nombre impair de pages, une page vide
# la complète, pour que la partie I commence en page de droite.
{ printf '.tm1 "TDM-AVANT \\n%%\n'; cat "$d/tdm.mom"
  printf '.tm1 "TDM-APRES \\n%%\n'; } > "$d/tdm-mesure.mom"
sans_sortie "$d/tdm-mesure.mom" "$d/mesure.log"
pages=$(awk '/^TDM-AVANT/ { a = $2 } /^TDM-APRES/ { b = $2 } END { print b - a }' "$d/mesure.log")
[ $((pages % 2)) = 1 ] && printf '%s\n' '.NEWPAGE' '.PAGINATE OFF' '\&' >> "$d/tdm.mom"

# Les pages des marques d'index, puis l'index, puis le livre entier ;
# outils/veuves.pl corrige ensuite les lignes seules en haut de page, et
# l'on recompose (index compris, les pages ayant pu bouger), six fois au
# plus.
compose() {
    sans_sortie "$d/tdm.mom" "$d/marques.log"
    { printf '%s\n' '.if (\n%+\n[md*decalage])%2 .BLANKPAGE 1'
      outils/index.pl "$d/marques.log"; } > "$d/index.mom"
    cat "$d/corps.mom" "$d/bibliographie.mom" "$d/index.mom" "$d/tdm.mom" \
        | preconv -e utf8 > "$d/livre.utf8.mom"
    pdfmom -F polices -p -t -P-e -P-p25.4c,17.8c "$d/livre.utf8.mom" 2>"$d/final.log" >"$sortie" || true
    outils/signets.pl "$sortie"
    grep -v '^IX	\|^PP \|^PARTIE1 ' "$d/final.log" > "$journal" || true
}
compose
for passe in 1 2 3 4 5 6; do
    n=$(outils/veuves.pl "$d/corps.mom" "$d/final.log" "$sortie")
    echo "lignes seules corrigées (passe $passe) : $n"
    [ "$n" = 0 ] && break
    compose
done
if [ -s "$journal" ]; then
    echo "=== Avertissements groff ($journal) ==="; cat "$journal"
fi
