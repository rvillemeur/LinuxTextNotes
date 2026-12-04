# Partie IV — groff

> Brouillon de rédaction. Ce fichier est la source de travail du chapitre ;
> la conversion vers `index.mom` (groff `-mom`) viendra ensuite.

Les trois parties précédentes décrivaient des outils qui manipulent du texte.
bash ordonnance des commandes qui lisent et écrivent des lignes. Les
utilitaires en ligne de commande découpent, filtrent et recomposent ces
lignes. Le terminal affiche le résultat, caractère par caractère, sur une
grille. À chaque étage, la même matière : des octets, organisés en lignes,
lisibles par un humain comme par un programme.

Cette partie pose la question qui conclut naturellement cette progression.
Jusqu'où peut-on aller avec cette matière-là ? Si tout ce dont on dispose est
du texte et des programmes qui le transforment, est-on condamné à produire des
listings et des pages d'aide, ou peut-on produire un livre — avec une table
des matières, des notes de bas de page, des figures numérotées, des formules
mathématiques, une typographie correcte et un PDF qui se laisse imprimer ?

La réponse est oui, et elle a plus de cinquante ans. Elle s'appelle *troff*,
elle est née aux Bell Labs au début des années soixante-dix, sa
réimplémentation libre s'appelle *groff*, et elle est installée sur la machine
que vous utilisez en ce moment : c'est elle qui met en forme les pages de
manuel. Le présent livre est composé avec elle. Cette partie est donc à la
fois une description d'outil et une description de sa propre fabrication.

Trois raisons de lui consacrer une partie entière, et non une annexe.

La première est démonstrative. groff est la preuve, par l'exemple, qu'une
chaîne d'outils en mode texte atteint un niveau de mise en page professionnel.
Pas « un niveau acceptable pour de la documentation technique » : un niveau de
livre imprimé, avec un contrôle du blanc, de la césure, des veuves et
orphelines, des flottants, des colonnes et des polices qu'un traitement de
texte graphique n'offre pas toujours.

La deuxième est historique. Beaucoup de ce qui paraît moderne dans les chaînes
de publication actuelles était déjà là en 1976 : la séparation stricte entre
le contenu et son rendu, l'indépendance vis-à-vis du périphérique de sortie,
la composition par petits langages spécialisés enchaînés en tube, le format
source en texte brut versionnable. Ces idées n'étaient pas évidentes à
l'époque. Elles étaient avant-gardistes, et elles ont été redécouvertes
plusieurs fois depuis, chaque fois sous un nom neuf.

La troisième est architecturale, et c'est celle qui donne son plan à
la partie. groff n'est pas seulement un formateur : c'est une petite machine,
avec des registres, un flux, des tampons nommés, des interruptions de position
et des procédures. Comprendre comment elle fonctionne, c'est comprendre
pourquoi la mise en page automatique est un problème difficile — et pourquoi
la solution retenue en 1971 tient encore.

Le plan suit ces trois raisons. On commence par ce que groff produit
aujourd'hui, pour établir la thèse. On remonte ensuite la généalogie, de
RUNOFF à groff 1.23, pour montrer où étaient les ruptures. On passe aux
commandes de base, c'est-à-dire au minimum qu'il faut taper pour obtenir un
PDF. On décortique alors les trois niveaux de syntaxe du langage, puis les
paquets de macros qui le rendent utilisable, puis l'écriture de ses propres
macros — ce qui est exactement la « logique de création d'un document
personnalisé ». On ouvre ensuite le capot sur la machinerie interne, parce que
c'est là que l'architecture se voit. On enchaîne sur les préprocesseurs, qui
sont la même idée que les tubes de la première partie appliquée à la
typographie. Et on termine en remettant groff dans sa chaîne d'outils réelle —
`make`, `m4`, `git`, les convertisseurs d'images — puis dans le paysage de
2026, face à TeX, Typst et Quarkdown.
