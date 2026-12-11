# Partie IV — groff

> Brouillon de rédaction. Ce fichier est la source de travail du chapitre ;
> la conversion vers `index.mom` (groff `-mom`) viendra ensuite.

Les trois premières parties décrivaient des outils qui manipulent des lignes
de texte : bash enchaîne les commandes, les utilitaires filtrent et
recomposent les lignes, le terminal les affiche sur une grille. Avec ce seul
matériau, on peut aussi produire un livre, avec une table des matières, des
notes de bas de page, des figures numérotées, des formules mathématiques et un
PDF prêt à imprimer.

L'outil existe depuis le début des années soixante-dix. *troff* est né aux
Bell Labs ; sa réimplémentation libre, *groff*, est installée sur presque
toutes les machines Linux, puisque c'est elle qui met en forme les pages de
manuel. Ce livre est composé avec groff, et cette partie décrit donc aussi sa
propre fabrication.

groff atteint la qualité d'un livre imprimé. Il règle les blancs, la césure,
les veuves et les orphelines, les flottants, les colonnes et les polices, avec
un contrôle qu'un traitement de texte graphique n'offre pas toujours.
Plusieurs idées qu'on croit récentes y figuraient dès 1976 : la séparation
entre le contenu et son rendu, l'indépendance vis-à-vis du périphérique de
sortie, la composition par petits langages enchaînés en tube, une source en
texte brut qu'on peut versionner. groff fonctionne enfin comme une petite
machine, avec des registres, un flux, des tampons nommés, des trappes de
position et des procédures, et son fonctionnement montre pourquoi la mise en
page automatique est difficile.

Le chapitre *Composer avec groff* montre ce que groff produit aujourd'hui,
retrace sa généalogie de RUNOFF à groff 1.23, puis présente les commandes de
base, les trois niveaux de syntaxe et les paquets de macros, avec un premier
document complet. Le chapitre *La chaîne de composition autour de groff*
décrit les préprocesseurs, qui appliquent à la typographie l'idée des tubes,
le dessin, les programmes qu'on assemble autour du formateur (`make`, `m4`,
`git`, les convertisseurs d'images), et la place de groff à côté de TeX,
Typst et Quarkdown. La machinerie interne du formateur et l'écriture de ses
propres macros sont décrites en annexe, dans *Les mécanismes internes de
groff*.
