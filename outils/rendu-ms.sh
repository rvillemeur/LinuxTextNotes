#!/bin/sh
# Compose un petit document -ms, exemple du livre, sur une page A6 bordée
# d'un filet gris, pour montrer son rendu à côté de sa source.
#
# usage : outils/rendu-ms.sh source.ms sortie.pdf
#
# La page est composée comme le ferait le lecteur (groff -k -ms -mfr), au
# format A6, avec des marges réduites à cette taille. Ghostscript ajoute le
# filet (EndPage) et ramène le PDF en version 1.4, que gropdf sait inclure.
set -e
src=$1 sortie=$2
polices=
[ -d polices/devpdf ] && polices='-F polices -P-e'
tmp=${sortie%.pdf}.brut.pdf
groff -k -ms -mfr -Tpdf $polices -dpaper=a6 -P-pa6 \
    -rPO=1.2c -rLL=8.1c -rHM=1.5c -rFM=1.5c "$src" > "$tmp"
# A6 : 297,64 × 419,53 points.
gs -q -dNOPAUSE -dBATCH -sDEVICE=pdfwrite -dCompatibilityLevel=1.4 \
    -dEmbedAllFonts=true -o "$sortie" \
    -c '<</EndPage {exch pop 2 ne {gsave 0.6 setgray 0.8 setlinewidth
          0.4 0.4 296.84 418.73 rectstroke grestore true} {false} ifelse}>> setpagedevice' \
    -f "$tmp"
rm -f "$tmp"
