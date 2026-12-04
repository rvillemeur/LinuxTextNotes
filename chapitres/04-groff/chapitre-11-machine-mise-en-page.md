# Chapitre 11 — La machine à mettre en page

> Brouillon de rédaction. Ce fichier est la source de travail du chapitre ;
> la conversion vers `index.mom` (groff `-mom`) viendra ensuite.

Le capot ouvert. groff n'est pas seulement un formateur : c'est une petite
machine, avec des registres, un flux, des tampons nommés, des interruptions de
position et des procédures. Ce chapitre la décrit, enchaîne sur les
préprocesseurs — la même idée que les tubes, appliquée à la typographie — puis
remet groff dans sa chaîne d'outils réelle et dans le paysage de 2026.

---

## 11.1 Sous le capot : la machine à mettre en page

Les sections précédentes suffisent à écrire un livre. Celle-ci explique
pourquoi ça marche, et c'est le cœur architectural du chapitre.

Le problème à résoudre est le suivant. Une note de bas de page doit se placer
en bas de la page où se trouve son appel. Mais au moment où l'auteur écrit
l'appel, on ne sait pas encore sur quelle page il tombera, ni combien de place
la note occupera, ni si une autre note la précède, ni si elle va déborder. La
mise en page n'est donc pas une traduction ligne par ligne : c'est un
processus qui doit mesurer, décider, et parfois revenir en arrière.

groff résout ce problème avec quatre mécanismes, et quatre seulement.

### Les environnements : des piles d'état typographique

Un *environnement* est un jeu complet d'état typographique : police, corps,
interligne, longueur de ligne, retrait, alignement, centrage, mode
remplissage, tabulations — **et le tampon de ligne partiellement rempli**.

```
.ev notes          bascule dans l'environnement « notes »
.ev                revient au précédent
.evc source        copie l'état de « source » dans l'environnement courant
```

Les environnements forment une pile. `.ev nom` empile, `.ev` sans argument
dépile. On peut en créer autant qu'on veut, par simple mention d'un nom neuf.

Ce qui est *dans* l'environnement : tout ce qui concerne la fabrication des
lignes. Ce qui n'y est **pas** : les registres, les chaînes, les macros, le
numéro de page et la position verticale. Ceux-là restent globaux. La
distinction est exactement celle qu'il faut pour le travail à faire : on veut
composer une note de bas de page en corps 9 sur une longueur réduite sans
perturber le paragraphe en cours, et on veut que le compteur de notes, lui,
soit partagé.

`-ms` déclare six environnements, dont les noms disent l'usage : `0` pour le
corps du texte, `h` pour les titres, `fn` pour les notes, `k` pour les blocs
insécables, `nf` pour le texte non rempli.

Le piège classique mérite d'être isolé, parce qu'il produit un symptôme
incompréhensible. Le tampon de ligne en cours appartient à l'environnement. Si
on bascule au milieu d'une ligne, ce tampon n'est pas vidé : il est
*suspendu*. Au retour dans l'environnement, les mots laissés en suspens
reprennent leur place et se mélangent avec ce qui a été écrit entre-temps.
D'où le `.br` qui précède presque chaque `.ev` dans `s.tmac`. Règle : rompre
avant de basculer.

L'idiome avancé, qu'on trouve dans `s.tmac` et qui surprend la première fois,
utilise le nom de l'environnement courant comme clé d'espace de noms. Le
registre `\n[.ev]` contient ce nom, et on peut construire un nom de registre
avec :

```
.nr \n[.ev]:il 0
```

Dans l'environnement `fn`, cela pose le registre `fn:il` ; dans `h`, `h:il`.
Un seul code source gère un registre distinct par environnement. La requête
`.aln`, qui crée un alias de registre, complète le dispositif : `.aln
\n[.ev]:PS PS` fait que le nom public `PS` résout vers le registre privé de
l'environnement courant. C'est, à la main, l'équivalent d'une variable à
portée locale — et cela dit assez clairement ce que le langage n'a pas.

### Les diversions : capturer pour mesurer

Une *diversion* est un tampon nommé qui reçoit du texte **déjà formaté** au
lieu de la page.

```
.di NOM        détourne la sortie vers NOM, en écrasant
.da NOM        détourne en ajoutant à la fin
.di            ferme la diversion courante
.NOM           rejoue la diversion, comme une macro
.rm NOM        libère le tampon
.rn A B        renomme
```

La propriété décisive est qu'à la fermeture, groff renseigne deux registres :

```
\n[dn]         hauteur de ce qui vient d'être capturé
\n[dl]         largeur maximale rencontrée
```

Et `\n[.z]` donne le nom de la diversion en cours d'écriture, ou la chaîne
vide si on écrit sur la page.

Le cycle est toujours le même, et il n'y en a pas d'autre :

```
capturer  →  mesurer  →  décider  →  rejouer  →  libérer
```

En code, pour un bloc qu'on veut garder entier :

```
.de BLOC_INSECABLE
.br
.di bloc*div
..
.de BLOC_INSECABLE_FIN
.br
.di
.ie \\n[dn]>\\n[.t] \{\
.  bp
.  bloc*div
.\}
.el .bloc*div
.rm bloc*div
..
```

Traduction : capture le bloc, mesure sa hauteur, compare-la à la place
restante sur la page, et si ça ne tient pas, change de page avant de le
rejouer. C'est, en huit lignes, tout l'algorithme des blocs insécables.

`-ms` utilise des diversions pour trois choses, et les trois valent d'être
regardées parce qu'elles illustrent trois usages différents du même mécanisme.

*La page de titre.* `.TL` et `.AU` ne composent rien tout de suite : ils
capturent le titre dans `cov*tl-div` et chaque auteur dans `cov*au-div!N`.
Quand le document démarre, le paquet connaît la hauteur totale, peut centrer
verticalement l'ensemble, et rejoue.

*Les notes de bas de page.* `.FS` ouvre `fn@div`, `.FE` la ferme. Le paquet
connaît alors `\n[dn]`, la hauteur de la note. Il déplace la trappe de bas de
page vers le haut, exactement de cette hauteur, et la note se compose dans
l'espace ainsi réservé. C'est le mécanisme qu'on cherchait en ouvrant la
section.

*Les blocs flottants.* `.KF` capture dans `kp@fdiv`, qui est ensuite *renommé*
dans une file d'attente : `kp@div!0`, `kp@div!1`, avec leurs hauteurs dans
`kp*ht!N`, et deux registres `kp@head` et `kp@tail` pour les bornes. À chaque
nouvelle page, le paquet regarde si le premier flottant de la file tient, et
le place le cas échéant. Une diversion renommée devient un élément de
structure de données : il n'y a pas de tableaux en groff, il y a des noms
construits.

Une subtilité utile : `\!` en tête de ligne, dans une diversion, rend la ligne
*transparente*. Elle n'est pas interprétée au moment de la capture, mais
transmise telle quelle pour être interprétée au moment du rejeu. C'est ainsi
qu'on fait survivre une requête à une couche de diversion, et c'est nécessaire
dès qu'une diversion en contient une autre.

### Les trappes : la position déclenche le code

Une *trappe* associe une macro à une position verticale. Quand la composition
atteint cette position, groff appelle la macro.

```
.wh 0 EN_TETE          trappe à 0, c'est-à-dire en haut de page
.wh -2.5c PIED         trappe à 2,5 cm du bas (valeur négative = depuis le bas)
.ch PIED -3c           déplace une trappe déjà posée
.dt 10v MACRO          trappe dans une diversion, à 10 interlignes
.it 3 MACRO            trappe après 3 lignes d'entrée
.em MACRO              macro à appeler à la toute fin de l'entrée
```

C'est le mécanisme de pagination. Rien d'autre ne décide où une page s'arrête.
Et le registre qui gouverne toutes les décisions est :

```
\n[.t]         distance d'ici à la prochaine trappe
```

Dès qu'on écrit une macro qui doit se demander « est-ce que ça tient ? », la
réponse s'obtient par une comparaison avec `\n[.t]`. La forme canonique, déjà
vue :

```
.ie \n[.t]>\n[dn] . rejouer_ici
.el . remettre_a_plus_tard
```

La chorégraphie de `-ms` tient en trois trappes :

```
.wh 0            pg@top        en-tête, numéro de page, initialisation
.wh -\n[FM]u     pg@bottom     fin du corps : notes, pied, saut de page
.wh -\n[FM]u/2u  pg*footer     centre du pied de page
```

Et les trois cas particuliers s'y greffent par déplacement de trappe.

Les notes de bas de page déplacent `pg@bottom` vers le haut après avoir mesuré
leur diversion : `.nr fn*page-bottom-pos -\n[dn]` puis `.ch pg@bottom
\n[fn*page-bottom-pos]u`.

Le débordement d'une note trop longue est attrapé par une trappe temporaire,
qui ouvre `fn@overflow-div` : le reste de la note est capturé et sera rejoué
sur la page suivante.

La page de titre, elle, doit n'avoir ni en-tête ni pied. Et là, une limite du
langage apparaît : il n'existe pas de requête pour *retirer* une trappe de
page sans en poser une autre. La solution de `-ms` est de déplacer les trappes
gênantes hors d'atteinte, à `\n[.p]u*2u`, deux fois la hauteur de page, puis
de les remettre en place ensuite. C'est un contournement, il est dans le code
depuis des décennies, et il fonctionne.

Enfin `.em pg@end-text` installe la macro de fin d'entrée, qui appelle
`pg@super-eject` : une boucle `.bp` tant qu'il reste un flottant dans la file
ou une note en attente. Sans elle, le dernier flottant d'un document serait
perdu.

### Les registres d'état : ce que la machine sait d'elle-même

groff expose son état interne en lecture seule. Ces registres sont ce qui rend
les macros capables de décider, et il y en a six familles.

**Position verticale**

| Registre | Contenu |
|---|---|
| `\n[nl]` | position verticale de la dernière ligne émise |
| `\n[.d]` | position courante dans la diversion ou la page |
| `\n[.h]` | position la plus basse atteinte (*high-water mark*) |
| `\n[.t]` | distance jusqu'à la prochaine trappe |
| `\n[.p]` | hauteur de page |

**Page**

| Registre | Contenu |
|---|---|
| `\n[%]` | numéro de page courant |
| `\n[.pe]` | vrai pendant un saut de page |
| `\n[.ne]` | espace demandé par le dernier `.ne` |
| `\n[.trunc]` | espace tronqué par la dernière trappe |

**Géométrie de ligne**

| Registre | Contenu |
|---|---|
| `\n[.l]` | longueur de ligne |
| `\n[.i]` | retrait courant |
| `\n[.k]` | largeur déjà remplie dans la ligne en cours |
| `\n[.n]` | largeur de la dernière ligne émise |
| `\n[.v]` | interligne |
| `\n[.j]` | mode d'alignement : 0 gauche, 1 justifié, 3 centré, 5 droite |
| `\n[.u]` | 1 si le remplissage est actif |

**Police**

| Registre | Contenu |
|---|---|
| `\n[.f]` | numéro de police courante |
| `\n[.fn]` | nom de la police courante |
| `\n[.fam]` | famille courante |
| `\n[.s]` | corps, en points |
| `\n[.ps]` | corps, en unités du périphérique |
| `\n[.ev]` | nom de l'environnement courant |

**Diversion et mesure**

| Registre | Contenu |
|---|---|
| `\n[.z]` | nom de la diversion en écriture, vide si on est sur la page |
| `\n[dn]` | hauteur de la dernière diversion fermée |
| `\n[dl]` | largeur maximale de la dernière diversion fermée |
| `\n[.w]` | largeur du dernier caractère composé |
| `\n[.cht]` | hauteur au-dessus de la ligne de base |
| `\n[.cdp]` | profondeur sous la ligne de base |

**Source et périphérique**

| Registre | Contenu |
|---|---|
| `\n[.F]` | nom du fichier source courant |
| `\n[.c]` | numéro de ligne dans ce fichier |
| `\n[.H]` | résolution horizontale du périphérique |
| `\n[.V]` | résolution verticale, le quantum vertical |

`\n[.F]` et `\n[.c]` servent aux messages de diagnostic maison :

```
.de VERIFIE_FIGURE
.if !r FIG_LARGEUR \{\
.  tm \\n[.F]:\\n[.c]: ILLUSTRATION sans largeur
.\}
..
```

`.tm` écrit sur la sortie d'erreur, au format `fichier:ligne: message` — donc
exploitable par les mêmes outils que les erreurs de groff lui-même. C'est la
technique de débogage principale quand une macro se comporte mal :
instrumenter avec `.tm`, compiler, lire le journal.

### L'architecture, en une phrase

Les quatre mécanismes s'enchaînent en boucle :

> Les **registres d'état** sont lus par des **macros** et des **requêtes**, qui
> produisent du texte dans des **environnements**, texte qui peut être redirigé
> dans des **diversions**, dont la position de rejeu déclenche des **trappes**,
> qui rappellent des **macros**.

C'est un flux avec rétroaction. La pagination n'est pas un calcul effectué une
fois : c'est une boucle qui mesure sa propre sortie et ajuste. Un formateur
qui irait en ligne droite ne saurait pas placer une note de bas de page.

Cette architecture date de 1973 et n'a pas changé de forme. Elle a une
propriété que la section *Les limites, et le paysage de 2026* oppose à celle
de TeX : elle est entièrement *locale* et *impérative*. Chaque décision se
prend avec l'état du moment, sans vue d'ensemble du document. Cela la rend
prévisible, traçable et déboguable — et typographiquement moins bonne qu'un
algorithme global.

---

## 11.2 Les préprocesseurs, ou l'art des petits langages

On revient à la ligne de commande, et à ce qui relie ce chapitre au reste du
livre. Les préprocesseurs de groff sont la mise en œuvre, en typographie, de
l'idée de la première partie : un programme par tâche, enchaînés par tube.

### La chaîne

```bash
pic figures.ms | tbl | eqn | groff -ms -Tpdf > figures.pdf
```

Chaque programme lit du texte, en traduit une partie, et laisse passer le
reste sans y toucher. `pic` ne traite que ce qui est entre `.PS` et `.PE`.
`tbl` ne traite que ce qui est entre `.TS` et `.TE`. `eqn` ne traite que ce
qui est entre `.EQ` et `.EN`. Chacun ignore les autres, et aucun ne sait
mettre en page.

### Ce qu'ils produisent réellement

Voici la démonstration la plus parlante de tout le chapitre, et elle tient en
une commande. Le fichier `pic1.pic` du répertoire de notes décrit le schéma
d'une chaîne de compilation :

```
.PS
ellipse "document";
arrow;
box "\fIpic\fP(1)"
arrow;
box width 1.2 "\fIgtbl\fP(1) or \fIgeqn\fP(1)" "(optional)" dashed;
arrow;
box "\fIgtroff\fP(1)";
arrow;
ellipse "PostScript"
.PE
```

Neuf lignes, aucune coordonnée. On dit « une ellipse, puis une flèche, puis
une boîte » et `pic` place les objets les uns après les autres, dimensionne
les boîtes selon leur texte, et raccorde les flèches.

Maintenant regardons sa sortie :

```bash
pic pic1.pic | grep -E '\\D|\\h' | head
```

```
\h'6.200i'
\D't -1.000p'\h'1.000p'
\h'0.000i'\v'0.250i'\D'e 0.750i 0.500i'
\h'0.375i-(\w'document'u/2u)'\v'0.250i-(0v/2u)+0v+0.22m'document
\&\D'Fg 0.000'
\h'1.250i'\v'0.250i'\D'P -0.100i 0.025i 0.000i -0.050i'
\D't 0.100p'\h'-0.100p'
\h'1.250i'\v'0.250i'\D'p -0.100i 0.025i 0.000i -0.050i'
\D't -1.000p'\h'1.000p'
\h'0.750i'\v'0.250i'\D'l 0.400i 0.000i'
\h'2.000i'\v'0.500i'\D'p 0.000i -0.500i -0.750i 0.000i 0.000i 0.500i'
```

`pic` a compilé son langage de contraintes en séquences d'échappement groff.
Le mot `ellipse` est devenu `\D'e 0.750i 0.500i'`. La boîte est devenue un
polygone `\D'p`. La pointe de flèche est devenue deux passes — un polygone
rempli `\D'P`, puis le même contour tracé `\D'p` — parce que groff ne sait pas
remplir et border en un seul appel. Et l'étiquette est centrée par un calcul
de largeur fait à la compilation : `\h'0.375i-(\w'document'u/2u)'`.

C'est la relation entre un compilateur et un assembleur. `pic` est le langage
de haut niveau, les escapes `\D` sont le jeu d'instructions, et troff est la
machine. La remarque est dans les notes du projet, et elle est exacte au sens
littéral : certains de ces programmes sont d'ailleurs des scripts qui émettent
du code groff, sans plus de magie que cela.

### `tbl` — les tableaux

Format : une ligne d'options, puis les spécifications de colonnes terminées
par un point, puis les données.

```
.TS
tab(;) allbox;
lb lb
l l.
Outil;Rôle
tbl;tableaux
eqn;formules
pic;schémas
.TE
```

```bash
groff -k -t -Tutf8 table.tr
```

```
┌───────┬──────────┐
│ Outil │ Rôle     │
├───────┼──────────┤
│ tbl   │ tableaux │
├───────┼──────────┤
│ eqn   │ formules │
├───────┼──────────┤
│ pic   │ schémas  │
└───────┴──────────┘
```

Les lettres de spécification : `l` aligné à gauche, `r` à droite, `c` centré,
`n` aligné sur la virgule décimale, `a` alphabétique, `s` fusion avec la
colonne précédente, `^` fusion avec la ligne précédente. Les suffixes
complètent : `b` gras, `i` italique, `W15` largeur imposée, `x` colonne
extensible. Les options globales les plus utiles sont `allbox` (tous les
filets), `box`, `center`, `expand`, `tab(;)` pour choisir le séparateur, et
`nospaces`.

Un bloc de texte long dans une cellule s'encadre par `T{` et `T}`, et il est
alors rempli et justifié normalement. C'est ce qui permet le gabarit de CV du
répertoire de notes, `template.ms`, qui construit une mise en page à deux
colonnes — dates à gauche, descriptions à droite — entièrement avec `tbl` :

```
.TS
tab(;) nospaces;
rW15|lx.
2019 - today;T{
.B "Development Engineer at Creative Pros"
\(en Awesometown, Wonderland
.br
Description sur plusieurs lignes, remplie et justifiée.
T}
.TE
```

`rW15|lx` se lit : première colonne alignée à droite de largeur 15, un filet
vertical, deuxième colonne alignée à gauche et extensible. Détourner un outil
de tableaux pour faire une grille de mise en page est une pratique ancienne,
et parfaitement valable.

### `eqn` — les formules

`eqn` traduit une notation linéaire proche de la lecture à voix haute. C'est,
chronologiquement, le premier des petits langages, et son article de 1975 est
dans le répertoire de références.

```
.EQ
pi = int from -1 to 1 dx over sqrt {1 - x sup 2}
.EN
```

```
.EQ
y = sqrt { {sum from i=1 to N (x sub i - x bar) sup 2} over {x-1} }
.EN
```

Le vocabulaire : `sup` et `sub` pour les exposants et indices, `over` pour les
fractions, `sqrt`, `sum`, `int`, `prod`, `from` et `to` pour les bornes,
`bar`, `hat`, `tilde`, `vec` pour les accents, les accolades pour grouper. Les
lettres grecques s'écrivent par leur nom : `alpha`, `phi`, `Omega`.

Deux facilités indispensables. `define` crée une abréviation :

```
.EQ
define disc 'b sup 2 - 4ac'
x = {-b +- sqrt disc} over 2a
.EN
```

Et `delim` ouvre les formules en ligne :

```
.EQ
delim $$
.EN
.PP
On a donc $3 alpha + 10 beta = 4p$ dans le corps du texte.
```

`eqn` et le formateur doivent viser le même périphérique. Appelé seul, `eqn`
ne dit rien ; l'avertissement vient de troff, par un `.tm` qu'`eqn` glisse
dans son flux, et seulement quand les deux périphériques diffèrent :

```bash
eqn formules.tr | groff -Tutf8
# warning: eqn should have been given a '-Tutf8' option
```

L'option `-e` de groff s'en charge ; en tube explicite, écrire `eqn -Tpdf`.

### `pic` — les schémas

`pic` est un vrai langage, avec variables, expressions, fonctions
trigonométriques, conditionnelles, boucles et macros. On l'a vu produire du
`\D` ; voyons ce qu'on écrit en entrée.

Les primitives et leur placement relatif :

```
.PS
box "box"; move; line "line" ""; move; arrow "arrow" "";
move; circle "circle"; move; ellipse "ellipse";
move; arc; down; move; "arc"
.PE
```

Les attributs, qui se cumulent :

```
.PS
box width 3 "un texte trop long pour une boîte par défaut";
box dashed 0.02 "pointillé long";
box rad 0.25 "coins arrondis";
circle fill 0.4;
line thickness 1.5 <-->;
spline right 1 then down .5 left 1 then right 1;
line ljust "texte à gauche du trait";
.PE
```

Les directions — `right`, `left`, `up`, `down` — orientent la suite du dessin.
`then` chaîne les segments. `at`, `with`, `from`, `to` placent par rapport à
un objet existant, et les objets ont des points nommés : `.n`, `.s`, `.e`,
`.w`, `.nw`, `.center`, plus `last box`, `2nd last []`, ou une étiquette posée
par `Nom:`.

Et la partie qui fait de `pic` un langage, et pas un format : les macros et
les boucles. Le fichier `jumper.pic` du répertoire de notes dessine un bloc de
cavaliers de carte électronique, et vaut d'être lu en entier :

```
.PS
# Un cavalier dans une boîte de $1 par $2, $3 donne l'état
define jumper { [
    shrinkfactor = 0.8;
    Outer: box invis wid 0.5 ht 1;
    boxwid = Outer.wid * shrinkfactor / 2;
    boxht = Outer.ht * shrinkfactor / 2;
    box fill (!$1) with .s at center of Outer;
    box fill ($1) with .n at center of Outer;
] }

define jumperblock {
    jumper($1); jumper($2); jumper($3);
    jumper($4); jumper($5); jumper($6);
    jwidth = last [].Outer.wid;
    jheight = last [].Outer.ht;
    box with .nw at 6th last [].nw wid 6*jwidth ht jheight;
    {"État $1$2$3$4$5$6" at last box .s + (0, -0.2);}
}

jumperblock(1,1,0,0,1,0);
move;
jumperblock(1,0,1,0,1,1);

pi = atan2(0, -1);
for i = 0 to 2 * pi by 0.1 do {
    "-" at (i/2, 0);
    "." at (i/2, sin(i)/2);
    ":" at (i/2, cos(i)/2);
};
.PE
```

Il y a là une macro paramétrée, une macro qui en appelle une autre six fois,
des blocs composites entre crochets avec leur propre espace de noms, un
remplissage calculé depuis un argument — `box fill (!$1)` —, des accolades
pour dessiner sans déplacer le curseur, et une boucle `for` qui trace deux
sinusoïdes avec des caractères. En 1982.

### Les autres, et leur statut

`refer` gère les bibliographies à partir d'une base de données texte. Il est
livré avec groff mais pas toujours installé.

`grap`, de Jon Bentley et Brian Kernighan, décrit des graphes de données et
produit du `pic`. Un préprocesseur dont la sortie est l'entrée d'un autre
préprocesseur : la composition fonctionne à tous les étages. `grap` n'est pas
dans groff, il s'installe à part, et son article est dans le répertoire de
références.

`chem` dessine des formules chimiques et produit également du `pic`. `dformat`
dessine des formats de données binaires. `ideal` décrit des figures par
contraintes résolues numériquement. Ces outils sont d'un autre temps, mais ils
témoignent de la fécondité du principe : dès qu'on a un langage de sortie
commun, ajouter un domaine ne demande pas de toucher au formateur.

### Pourquoi l'ordre importe, une dernière fois

`pic` avant `tbl` parce qu'un schéma peut se trouver dans une cellule de
tableau. Et `soelim` au plus tôt, parce que n'importe lequel de ces blocs peut
arriver par une inclusion.

L'ordre exact n'est pas à deviner, et il n'est écrit nulle part en toutes
lettres : `groff -V` l'imprime, en montrant le tube qu'il aurait exécuté.

```bash
groff -V -s -k -t -e -p -R -mom -Tpdf fichier.mom
# preconv | soelim | refer | pic | tbl | eqn -Tpdf | troff -mom -Tpdf | gropdf
```

Une surprise dans cette ligne : `preconv` passe **avant** `soelim`. C'est ce
que dit groff(1) — « A preprocessor unique to GNU roff is preconv(1) […] When
used, it is run before any other preprocessors. » Conséquence directe, et
coûteuse à découvrir soi-même : les fichiers inclus par `.so` n'atteignent
jamais la conversion d'encodage. C'est exactement pour cela que le Makefile de
ce livre appelle `soelim` lui-même, en premier, et ne passe à `preconv` qu'un
flux déjà aplati.

---

## 11.3 Dessiner : les escapes `\D`

groff dessine. Pas beaucoup, mais nativement, et c'est ce que `pic` utilise.

Onze commandes, toutes de la forme `\D'<lettre> <arguments>'` : neuf tracés et
deux réglages. Le crayon part de la position courante et y reste à la fin du
tracé. Les unités par défaut sont `m` (cadratin) horizontalement et `v`
(interligne) verticalement, ce qui est déroutant tant qu'on n'y pense pas : il
vaut mieux suffixer explicitement.

| Commande | Effet |
|---|---|
| `\D'l DX DY'` | ligne, déplacement relatif |
| `\D'c D'` | cercle vide, `D` est le **diamètre** |
| `\D'C D'` | cercle rempli |
| `\D'e H V'` | ellipse vide, largeur et hauteur totales |
| `\D'E H V'` | ellipse remplie |
| `\D'a HC VC H V'` | arc, par le centre puis le point final |
| `\D'p DX DY …'` | polygone vide, se referme tout seul |
| `\D'P DX DY …'` | polygone rempli |
| `\D'~ DX DY …'` | courbe B-spline |
| `\D't N'` | épaisseur du trait, `-1` = proportionnelle au corps |
| `\D'F…'` | couleur de remplissage |

Pour les cercles et ellipses, le point courant est le point **le plus à
gauche** de la figure, et non son centre. C'est la convention de troff, elle
se retrouve dans la sortie de `pic`, et elle surprend systématiquement.

La couleur se règle de deux façons, qu'il faut distinguer :

```
\M[blue]       couleur de remplissage
\m[red]        couleur de trait et de texte
\D'Fg 0.5'     gris, 0 = noir, 1 = blanc
\D'Fr 1 0 0'   RVB, trois composantes
\D'Fc C M Y'   CMJ
\D'Fk C M Y K' CMJN
\D'Fd'         retour à la couleur de remplissage par défaut
```

Et une séquence précieuse, `\Z'…'`, exécute ce qu'elle contient **sans
déplacer le crayon**. C'est elle qui permet de superposer plusieurs tracés au
même endroit.

L'exemple canonique, tiré du manuel groff, encadre un texte en mesurant sa
largeur :

```
.de TEXTBOX
.nr TB*w \w'\\$1'
\Z'\D't 0.4p'\
\h'-2p'\v'-\\n[rst]u-2p'\
\D'p 0 (\\n[rst]u+\\n[rsb]u-4p) (\\n[TB*w]u+4p) 0 \
   0 -(\\n[rst]u+\\n[rsb]u-4p)''\\$1
..
```

Les ingrédients : `\w'…'` mesure la largeur du texte, `\n[rst]` et `\n[rsb]`
en donnent la hauteur et la profondeur après cette mesure, `\Z` dessine le
cadre sans bouger, et le texte est ensuite émis par-dessus. Cinq lignes qui
expliquent, mieux qu'un paragraphe, pourquoi `pic` existe : personne ne veut
écrire ses figures comme cela.

### Les deux limites réelles

**Pas de Bézier cubique exacte.** `\D'~'` est une B-spline, qui passe près des
points de contrôle et non par eux. C'est un objet différent. `grops` la
traduit en `rcurveto` PostScript, donc en Béziers, mais les points qu'on écrit
ne sont pas ceux de la courbe. Pour une Bézier exacte, il faut injecter du
PostScript :

```
\X'ps: exec 100 200 moveto 150 300 250 300 300 200 curveto stroke'
```

Et cela ne fonctionne qu'avec `-Tps`. La sortie PDF ignore ces injections.

**Pas de dégradés.** Il n'existe aucun mécanisme natif. Deux contournements,
et un seul est recommandable.

Le premier est l'injection PostScript d'un *shading dictionary*, avec les
coordonnées en points PostScript, ce qui oblige à calculer la position absolue
sur la page. C'est fragile, et c'est `-Tps` seulement.

Le second est l'image externe : un script — Cairo, Python, Inkscape, peu
importe — produit un PDF contenant le dégradé, et le document l'inclut :

```
.ILLUSTRATION chapitres/04-groff/assets/degrade.pdf "Dégradé calculé" 120
```

C'est la bonne route, pour trois raisons. Elle fonctionne avec `-Tpdf`. Elle
ne dépend pas de la position de l'image dans la page. Et elle reste dans la
logique du chapitre : quand groff ne sait pas faire, un autre programme le
fait, et le résultat entre dans la chaîne comme un fichier.

Ce qui est une limite technique devient alors un cas particulier du principe
général. Le document n'est pas produit par groff : il est produit par une
chaîne d'outils dont groff est le dernier maillon.

---

## 11.4 Tout piloter depuis la ligne de commande

Cette section est celle qui rattache le chapitre aux trois autres. Elle
n'apporte aucune fonction nouvelle de groff : elle montre que la production
d'un livre est un travail d'ordonnancement de commandes, exactement comme
celui décrit dans la première partie.

La deuxième partie, consacrée aux utilitaires en ligne de commande, développe
cet argument sur tous les domaines. Ici, on le vérifie sur un cas unique et
complet : la fabrication du document que vous lisez.

### L'inventaire de la chaîne

Pour produire le PDF, la chaîne mobilise :

| Outil | Rôle dans la chaîne |
|---|---|
| `git` | versionnement des sources |
| `make` | ordonnancement des dépendances |
| `inotifywait` | déclenchement sur modification de fichier |
| `soelim` | aplatissement des inclusions |
| `preconv` | conversion d'encodage |
| `groff` | composition |
| `gropdf` | pilote de sortie PDF |
| `grep` | lecture du journal d'avertissements |
| `rsvg-convert` | conversion des figures SVG en PDF |
| `magick` | conversion des images bitmap en EPS |
| `install-font.sh` | installation d'une police |
| `m4` | génération de source, si nécessaire |

Aucun de ces programmes ne connaît les autres. Chacun lit des fichiers ou un
flux, écrit des fichiers ou un flux, et rend un code de retour. C'est tout ce
qu'il faut pour les composer.

### Le `Makefile`, en entier

```make
PDF    = document.pdf
SOURCE = main.mom style.mom \
         $(wildcard chapitres/*/index.mom)
ASSETS = $(wildcard chapitres/*/assets/*)

all: $(PDF)

$(PDF): $(SOURCE) $(ASSETS)
	soelim main.mom | preconv -e utf8 | groff -M . -mom -Tpdf > $(PDF) 2>groff.log
	@if [ -s groff.log ]; then \
	  echo "=== Avertissements groff ===" ; cat groff.log ; fi

watch:
	while inotifywait -e modify $(SOURCE); do make; done

clean:
	rm -f $(PDF) groff.log

.PHONY: all watch clean
```

Quatorze lignes, et elles méritent chacune un mot parce qu'elles concentrent
beaucoup de ce que le livre raconte.

La liste des sources est construite par `$(wildcard)` : ajouter un chapitre ne
demande pas de modifier le `Makefile`. Les figures sont une dépendance au même
titre que le texte, via `$(ASSETS)` : remplacer un schéma recompile le
document.

La recette est la ligne de commande vue à la section *Les commandes de base*,
sans modification. Le
`Makefile` n'enveloppe pas la commande, il la *cite*. C'est une propriété qui
compte à l'usage : quand la compilation échoue, on peut copier la ligne et la
relancer à la main, étage par étage, avec `-Z` ou un `head` intercalé.

Le test `[ -s groff.log ]` affiche le journal seulement s'il n'est pas vide.
C'est la convention Unix du silence en cas de succès, appliquée à sa propre
chaîne.

La cible `watch` est une boucle `while` sur `inotifywait`, c'est-à-dire
exactement le motif de la première partie : un programme qui bloque jusqu'à
un
événement, et une boucle shell qui réagit. Pas de démon, pas de configuration,
pas de service. Trois mots de shell.

### Les figures : convertir à l'entrée de la chaîne

groff accepte deux formats d'image pour une sortie PDF : EPS et PDF. Ni SVG,
ni PNG, ni JPEG. Ce n'est pas une lacune mais une conséquence de
l'architecture : `gropdf` incorpore l'image telle quelle, et ne contient pas
de décodeur.

La conséquence pratique est qu'il faut une étape de conversion, et elle se
fait en ligne de commande comme le reste :

```bash
# SVG vers PDF, pour les schémas vectoriels
rsvg-convert -f pdf -o chapitres/03-terminal/assets/pty.pdf \
             chapitres/03-terminal/tty/pty.svg

# Bitmap vers EPS, pour les photographies de terminaux
magick adm3a.png eps3:chapitres/03-terminal/assets/adm3a.eps

# Tout un répertoire, en une boucle
for f in chapitres/*/*.svg; do
    rsvg-convert -f pdf -o "${f%.svg}.pdf" "$f"
done
```

`magick`, et non `convert` : la commande `convert` existe toujours dans
ImageMagick 7, mais elle est dépréciée et affiche un avertissement sur la
sortie d'erreur à chaque appel.

Ces trois lignes ont naturellement leur place comme règle de `make` :

```make
%.pdf: %.svg
	rsvg-convert -f pdf -o $@ $<
```

Et la dépendance des figures dans la cible principale fait le reste.

### Les polices : un script, et c'est réglé

Installer une police TrueType ou OpenType pour groff demande de générer les
tables de largeurs dont le formateur a besoin — c'est ce fichier de
description qui date de 1973 et qui rend la mise en page indépendante du
périphérique. Peter Schaffter, l'auteur de `-mom`, distribue pour cela un
script shell, `install-font.sh`, présent dans le répertoire de notes de ce
chapitre.

```bash
./install-font.sh -F Libertinus LibertinusSerif-Regular.otf
```

Le script appelle `fontforge` pour convertir en Type42 et Type1, génère la
police groff, la range dans `site-font/devps/`, l'inscrit dans le fichier
`download`, et la rend disponible à `gropdf`.

Il y a là un fait qui mérite d'être relevé. L'installation d'une police, dans
un système de composition réputé archaïque, est un script bash de sept cents
lignes qui enchaîne des programmes existants. Pas un format de plugin, pas une
API, pas un service. Le script est lisible, modifiable, et on peut comprendre
ce qu'il fait en le lisant.

### Générer du contenu depuis le shell

Puisqu'un document groff est du texte, n'importe quel programme peut en
produire. C'est l'inverse exact d'un format binaire, et cela ouvre une
catégorie entière d'usages.

Un tableau construit depuis un fichier de données :

```bash
{
  echo '.TS'
  echo 'tab(;) allbox;'
  echo 'lb lb lb'
  echo 'l n n.'
  echo 'Mesure;Avant;Après'
  awk -F, 'NR>1 { printf "%s;%s;%s\n", $1, $2, $3 }' mesures.csv
  echo '.TE'
} > tableau.tr
```

Une liste de fichiers, un index, une table des révisions tirée de `git log` :

```bash
git log --date=short --pretty='.IP \[bu] 2
%ad — %s' > revisions.tr
```

Puis, dans le document :

```
.so revisions.tr
```

La source du livre reste du texte écrit à la main pour ce qui relève de la
rédaction, et devient générée pour ce qui relève des données. La frontière est
celle que l'auteur décide, pas celle que l'outil impose.

### `m4`, le préprocesseur oublié

Il existe un préprocesseur de plus, qui n'est pas spécifique à groff et dont
l'association avec lui est ancienne : `m4`, décrit par Kernighan et Ritchie en
1977. C'est un macro-expanseur généraliste, antérieur au C preprocessor dans
l'esprit et plus puissant.

La chaîne devient :

```
source.ms.m4  →  m4  →  source.ms  →  groff  →  document.pdf
```

`m4` apporte ce que groff fait mal ou pas du tout.

| Besoin | groff seul | avec `m4` |
|---|---|---|
| Constantes textuelles | `.ds` puis `\*[X]` | `define(X, valeur)` |
| Inclusion conditionnelle | `.if` sur un registre | `ifdef` à la compilation |
| Génération répétitive | `.while`, pénible | récursion `ifelse` |
| Inclusion avec expansion | `.so` n'expanse pas | `include()` expanse |
| Variantes de format | registres partout | une option de ligne de commande |

Le point d'attention vient en premier, parce qu'il bloque tout si on l'ignore.
Le caractère de citation fermante par défaut de `m4` est l'apostrophe simple,
qui est aussi le préfixe de requête non interruptive de groff et le caractère
d'élision du français. Il faut le changer dès la première ligne :

```m4
changequote([[, ]])dnl
```

Les citations `m4` sont désormais `[[` et `]]`, et les apostrophes du texte
français passent sans encombre. Doublées, et non simples, parce que groff se
sert du crochet simple dans ses propres séquences d'échappement — `\X[…]`,
`\f[CB]`, `\[oq]`. Avec `changequote([, ])`, `m4` prend ces crochets pour des
citations et les mange : `\X[pdf: …]` ressort en `\Xpdf: …`, qui ne veut plus
rien dire pour groff. Avec des citations de deux caractères, un crochet seul
passe littéralement. `dnl` — *discard to newline* — supprime le reste de la
ligne, y compris le saut de ligne : sans lui, chaque définition laisse une
ligne vide dans la sortie, et groff la traduit en blanc dans la page.

Les constantes :

```m4
changequote([[, ]])dnl
define([[VERSION]], [[2.1]])dnl
define([[DATE_PUB]], [[décembre 2026]])dnl
.PP
Ce document décrit la version VERSION, publiée en DATE_PUB.
```

L'inclusion conditionnelle, qui est l'usage le plus rentable :

```m4
changequote([[, ]])dnl
.PP
Texte présent dans toutes les éditions.
ifdef([[BROUILLON]], [[dnl
.NOTE
Note interne, absente de l'édition finale.
.NOTE END
]])dnl
```

```bash
m4 -DBROUILLON livre.mom.m4 | groff -mom -Tpdf > brouillon.pdf
m4            livre.mom.m4 | groff -mom -Tpdf > final.pdf
```

Deux éditions, une source, un drapeau de ligne de commande. Le même mécanisme
sert aux variantes de sortie :

```m4
define([[LIEN]], [[ifdef([[FORMAT_WEB]],
  [[\X[pdf: pdfhref W -D $1 -A " " $2]]],
  [[$2 (\f[CB]$1\f[])]])]])dnl
```

`LIEN(https://exemple.org, le site)` produit un lien cliquable en PDF, et le
texte suivi de l'URL en chasse fixe partout ailleurs.

Les boucles s'écrivent par récursion, `m4` n'ayant pas d'itération :

```m4
define([[REPETE]], [[ifelse($1, 0, [[]], [[$2
REPETE(decr($1), [[$2]])]])]])dnl
```

La chaîne vide s'y écrit `[[]]`, et non `[]` : avec des citations de deux
caractères, `[]` est une paire de crochets littéraux, que `m4` recopie dans
la sortie.

Trois pièges, qu'il vaut mieux connaître d'avance.

L'ordre d'expansion n'est pas intuitif : `m4` expanse les arguments avant la
macro, sauf s'ils sont cités. Une macro qui en contient une autre doit citer
son corps.

Un `$1` dans un exemple de shell sera pris pour un argument de macro `m4` s'il
apparaît dans un corps de macro. Il faut le citer ou l'échapper.

Et `include()` n'est pas `.so`. `include()` expanse les macros `m4` du fichier
inclus, `.so` se contente de l'insérer pour groff. Les deux coexistent dans
une même chaîne, et il faut choisir lequel on veut à chaque inclusion.

Faut-il utiliser `m4` ? Pour ce livre, non : `.so` et `-mom` suffisent, et une
couche de plus est une couche de plus à déboguer. Mais la question mérite
d'être posée dès qu'un document doit sortir en plusieurs éditions à partir
d'une seule source, ou qu'une partie de son contenu est répétitive et
structurée. `m4` est installé sur toute machine Unix, il n'a pas de
dépendance, et il ne sait rien de groff — ce qui est précisément ce qui le
rend utilisable avec lui.

### Ce que l'inventaire démontre

Reprenons le tableau du début de section. Douze programmes, dont aucun n'a été
écrit pour ce livre, dont aucun ne connaît les onze autres, et dont
l'assemblage produit un ouvrage composé.

Il n'y a aucune application de publication dans cette liste. Il n'y a pas de
projet, pas de base de données de document, pas de format de sauvegarde, pas
de version de fichier à migrer. Il y a des fichiers texte, un `Makefile` de
quatorze lignes, et des programmes qui lisent et écrivent des flux.

C'est la thèse du livre entier, vérifiée sur le cas le plus exigeant qu'on
puisse lui soumettre : non pas administrer une machine ou traiter des
journaux, mais produire un livre.

---

## 11.5 Les limites, et le paysage de 2026

Un chapitre qui ne dirait que du bien serait inutilisable. Voici où groff
cède, et face à quoi.

### groff et TeX : deux réponses, deux problèmes

La comparaison est inévitable, et elle est souvent mal posée. Ce ne sont pas
deux implémentations de la même idée : ce sont deux idées différentes.

**groff remplit ligne par ligne.** Il accumule des mots jusqu'à ce que la
ligne soit pleine, puis il coupe, puis il passe à la suivante. La décision est
locale et définitive. C'est un transducteur : une passe, un état courant, pas
de retour en arrière.

**TeX traite le paragraphe comme une unité.** Donald Knuth, en 1978, pose le
problème autrement : parmi toutes les façons de découper ce paragraphe en
lignes, trouver celle qui minimise une mesure globale de laideur — espaces
trop étirés, césures trop nombreuses, césures sur deux lignes consécutives.
C'est un problème d'optimisation, résolu par programmation dynamique. C'est un
solveur.

La conséquence est visible à l'œil sur un paragraphe difficile : TeX produit
un gris typographique plus régulier, parce qu'il accepte de dégrader une ligne
pour en sauver trois. groff ne peut pas : quand il arrive à la ligne
difficile, les précédentes sont déjà composées.

Les autres différences découlent de contextes, pas de qualité intrinsèque.

| | groff | TeX / LaTeX |
|---|---|---|
| Algorithme de ligne | glouton, local | optimisation globale |
| Modèle de calcul | impératif | déclaratif, programmable en interne |
| Extensibilité | préprocesseurs et shell | macros TeX, paquets |
| Taille installée | quelques mégaoctets | TeX Live complet ≈ 7 Go |
| Présence | tout Unix, par les pages de man | à installer |
| Messages d'erreur | laconiques | cryptiques |
| Débogage | `.tm`, `-Z`, lecture du flux | mode interactif, `\tracingall` |
| Mathématiques | `eqn`, correct | référence mondiale |
| Communauté 2026 | petite, stable | très grande |
| Attente des éditeurs | aucune | LaTeX exigé par les revues |

La formule qui résume le mieux la différence d'esprit : TeX est
Turing-complet *en lui-même*, et absorbe la complexité à l'intérieur du
programme ; groff externalise la programmation vers les préprocesseurs et le
shell, et la *distribue*. L'un est un monde, l'autre est un maillon.

Knuth, du reste, n'a pas écrit qu'un moteur de composition : il a aussi écrit
METAFONT, pour dessiner les caractères. L'ambition n'était pas la même.

Et donc : la supériorité d'un outil est inséparable du problème qu'il a été
conçu pour résoudre. Pour une thèse de mathématiques, LaTeX, sans hésiter.
Pour une page de manuel, groff, puisque c'est son métier. Pour un livre
technique qu'on veut composer avec la chaîne d'outils du système, sans
installer huit gigaoctets, groff tient parfaitement.

### Les successeurs : Typst et Quarkdown

Deux projets récents méritent d'être connus, parce qu'ils disent ce que
l'époque reproche aux outils établis.

**Typst**, publié en logiciel libre en mars 2023 et issu de deux mémoires de
master, est écrit en Rust. Son apport est l'ergonomie. La syntaxe est légère,
à mi-chemin entre Markdown et un langage de script. Le
modèle d'extension repose sur deux notions claires : les *set rules*, qui
fixent des valeurs par défaut, et les *show rules*, qui réécrivent la mise en
forme d'un type d'élément — sur un arbre de document typé, et non sur un flux
de jetons. La compilation est incrémentale, par mémoïsation : une modification
ne recompose que ce qui en dépend, ce qui rend l'aperçu quasi instantané. Et
les messages d'erreur désignent une ligne et une cause, ce qui, après trente
ans de TeX, est en soi un argument.

Ses faiblesses actuelles : les graphiques avancés, où il reste loin de `pic`
et de TikZ ; l'absence d'un algorithme de paragraphe au niveau de celui de
TeX ; et surtout l'écosystème éditorial, les revues et arXiv continuant de
demander du LaTeX.

**Quarkdown**, né d'un mémoire universitaire de 2024 et publié à partir de
2025, part d'un autre constat : le problème n'est plus la typographie, c'est
la fragmentation des formats de sortie. Écrit en
Kotlin, c'est un langage de mise en page de forme markdownienne,
Turing-complet, qui produit depuis une source unique du HTML continu, du HTML
paginé, des diapositives reveal.js et du PDF. On déclare `.doctype {paged}` et
le même document devient un livre.

Sa limite est dans sa chaîne : le PDF est produit par un navigateur sans
interface, Puppeteer. La typographie fine est donc celle de CSS — c'est-à-dire
bien meilleure qu'il y a dix ans, et toujours en dessous d'un moteur dédié.

### Quatre générations, quatre problèmes

Le tableau qui éclaire le mieux ce paysage n'est pas celui des fonctions, mais
celui des problèmes que chaque outil a pris pour cible.

| Génération | Outil | Problème résolu |
|---|---|---|
| 1970 | troff / groff | organiser un flux de texte en pages |
| 1978 / 1984 | TeX / LaTeX | optimiser la qualité typographique |
| 2023 | Typst | rendre l'écriture et le débogage supportables |
| 2025 | Quarkdown | produire tous les formats depuis une source |

Chacun a eu raison sur son problème, et chacun garde les faiblesses de ne pas
avoir traité les autres. Ce n'est pas une ligne de progrès où le dernier
remplacerait les précédents : c'est une suite de réponses à des questions
différentes, posées à cinquante ans d'écart.

### Quand choisir groff

Les critères, sans détour.

**Choisir groff** si le document doit se composer avec les outils déjà
présents sur n'importe quel Unix ; s'il s'agit d'une page de manuel, où il n'y
a pas d'alternative ; si la chaîne doit rester lisible et déboguable de bout
en bout ; si la source doit survivre trente ans ; ou si l'on veut comprendre
comment un formateur fonctionne, parce que celui-ci est petit et que son code
se lit.

**Choisir autre chose** si le document contient beaucoup de mathématiques ;
s'il doit être soumis à une revue ; s'il doit être rédigé par plusieurs
personnes dont certaines n'écriront pas de macros ; si la qualité du
paragraphe est le critère premier ; ou si l'aperçu instantané est
indispensable au confort de rédaction.

Pour ce livre, groff a été choisi pour une raison supplémentaire, qui ne
figure dans aucune grille comparative : le sujet du livre est l'environnement
texte sous Linux, et il serait malvenu de le composer avec autre chose.

---

## 11.6 Ce que groff nous apprend

La première partie montrait bash comme un langage d'ordonnancement de
commandes. La partie *Le terminal* montrait le terminal comme un empilement de
couches dont chacune
ignore les autres. groff referme la série, et ce qu'il ajoute tient en cinq
observations.

**Le texte brut est un format d'archive.** Les sources de ce livre sont des
fichiers que n'importe quel éditeur ouvre, que `diff` compare, que `git`
versionne, que `grep` fouille et qu'un humain lit sans outil. Elles seront
lisibles dans trente ans parce qu'il n'y a rien à décoder. Aucun des formats
de traitement de texte des années quatre-vingt-dix n'a cette propriété, et les
documents écrits avec eux sont, pour une part, déjà perdus.

**Séparer le contenu du rendu est une décision qui paye longtemps.** Elle
coûte un peu au début : il faut nommer ses intentions, écrire un fichier de
style, résister à l'envie de mettre un `\f[B]` dans le texte. Elle rapporte à
chaque changement de maquette, à chaque nouveau format de sortie, et à chaque
fois qu'on reprend le document après six mois.

**Une architecture claire survit à son matériel.** La boucle registres,
environnements, diversions, trappes a été conçue pour une photocomposeuse de
1973 qui n'existe plus. Elle fonctionne encore, et pas par hasard : les quatre
mécanismes sont orthogonaux, et chacun répond à une question précise. Mesurer
avant de décider. Isoler l'état typographique. Déclencher du code sur une
position. Exposer l'état interne en lecture. C'est une bonne conception, et
une bonne conception se transporte.

**Composer de petits outils passe à l'échelle.** On peut ajouter un domaine
entier à groff — des formules, des tableaux, des schémas, des graphes, des
molécules — sans toucher une ligne du formateur. Il suffit d'écrire un
programme qui produit son langage. La chaîne `grap | pic | tbl | eqn | groff`
a quatre étages de traduction, et aucun des quatre ne connaît les trois
autres. C'est la même propriété que les tubes de la première partie, à un
autre niveau d'abstraction.

**Et un outil se juge sur son problème.** groff n'est pas « TeX en moins
bien ». C'est la réponse à une autre question, posée cinq ans plus tôt, et il
y
répond mieux que TeX ne le ferait. La question était : comment organiser un
flux de texte en pages, sur une machine lente, avec une sortie
interchangeable, en restant composable avec le reste du système ? La réponse
tient en quelques mégaoctets, elle est installée partout, et elle vient de
mettre en page ce chapitre.

---

## Pour aller plus loin

### Les pages de manuel

```bash
man groff          # le langage, la référence des requêtes et des escapes
man groff_ms       # le paquet -ms
man groff_mom      # le paquet -mom
man groff_man      # le paquet -man
man groff_char     # tous les caractères nommés
man groff_font     # format des fichiers de description de police
man troff          # le formateur, en détail
man pic            # le langage de schémas
man tbl            # les tableaux
man eqn            # les formules
man grops          # le pilote PostScript
man gropdf         # le pilote PDF
man soelim
man preconv
man m4
```

`man groff` est volumineux, et c'est la référence qu'on consulte le plus. Il
contient la liste complète des requêtes, des escapes et des registres
prédéfinis, avec une ligne par entrée.

### Le manuel `info`

La documentation la plus complète est au format `info`, et elle est structurée
par concept :

```bash
info groff "Environments"
info groff "Diversions"
info groff "Traps"
info groff "Writing Macros"
info groff "Drawing Geometric Objects"
```

Navigation : `n` nœud suivant, `p` précédent, `u` remonter, `l` revenir, `q`
quitter, `s` rechercher.

Pour qui préfère `grep` à la navigation, le manuel entier existe déjà en
texte brut, et il est livré avec le paquet :

```bash
less /usr/share/doc/groff/groff.txt      # déjà là, rien à produire
info groff --subnodes -o groff.txt       # le reconstruire soi-même
```

Les fichiers `/usr/share/info/groff.info-*.gz` se lisent aussi directement,
après `zcat`. Ce sont des fichiers texte, sans attributs de couleur : rien à
filtrer avant de les donner à `less`.

### La documentation de `-mom`

C'est la meilleure documentation de tout l'écosystème, et elle est de l'auteur
du paquet.

- `https://www.schaffter.ca/mom/momdoc/toc.html` — manuel HTML, par thème
- `https://www.schaffter.ca/mom/mom-pdf.pdf` — le même en PDF, plusieurs
  centaines de pages

### Les sources, à lire

```bash
less /usr/share/groff/1.23.0/tmac/s.tmac       # -ms, le meilleur cours
less /usr/share/groff/1.23.0/tmac/om.tmac      # -mom (mom.tmac = talon)
less /usr/share/groff/1.23.0/font/devps/prologue
ls   /usr/share/doc/groff/              # le manuel en texte, les sources -ms et -me
ls   /usr/share/doc/groff/examples/     # chem, hdtbl, et un jeu complet pour -mom
```

### Les documents du répertoire de ce chapitre

Le sous-répertoire `chapitres/04-groff/groff/references/` contient les
articles fondateurs, et ils se lisent encore :

| Fichier | Contenu |
|---|---|
| `trofftut.pdf` | le tutoriel troff de Kernighan |
| `troff user manual.pdf` | le manuel de référence nroff/troff |
| `pic.pdf` | l'article de `pic`, par Kernighan |
| `tbl.pdf` | l'article de `tbl`, par Lesk |
| `eqn.pdf` | l'article de `eqn`, par Kernighan et Cherry |
| `grap.pdf` | l'article de `grap`, par Bentley et Kernighan |
| `utp-1.0.pdf` | *Unix Text Processing*, Dougherty et O'Reilly |

*Unix Text Processing* mérite une mention particulière. C'est un livre entier
consacré à la chaîne `vi`, `nroff`, `troff`, `tbl`, `eqn`, `sed` et `awk`,
c'est-à-dire au sujet du présent ouvrage, écrit en 1987 par les fondateurs de
la maison d'édition dont on suit le style. Sa version 1.0 est librement
distribuable.

Son compagnon pour l'autre moitié du livre est *The Unix Programming
Environment*, de Brian Kernighan et Rob Pike (Prentice Hall, 1984). Son
chapitre 9 compose un document complet avec troff, `tbl` et `eqn`, en partant
du principe qui gouverne toute cette partie : le formateur est un programme de
plus dans un tube, et la mise en page se fait par composition de petits
langages. Les huit chapitres qui le précèdent sont, eux, la référence de la
première partie du présent livre. Il n'est pas dans le répertoire de notes —
il n'est pas librement distribuable — mais il se trouve encore.

Et les échantillons du même répertoire sont faits pour être compilés :
`groffTutorial.ms` est un aide-mémoire `-ms` qui se compile en une commande,
`template.ms` est un gabarit de CV construit sur `tbl`, `pic1.pic` à
`pic5.pic` et `jumper.pic` couvrent les primitives de `pic`, `fonts.tro` et
`page.tro` tiennent en quelques lignes de requêtes pures, et `install-font.sh`
installe une police.

---

## Note de production

Ce chapitre n'a, pour l'instant, aucune illustration. Le répertoire
`chapitres/04-groff/assets/` ne contient que son `.gitkeep`. Quatre figures
sont à produire, et toutes peuvent l'être avec `pic`, ce qui est de
circonstance :

1. **La chaîne de compilation** — `soelim`, `preconv`, `groff`, `gropdf`, avec
   les préprocesseurs en dérivation. Le fichier `pic1.pic` du répertoire de notes
   en est déjà la version anglaise, et peut servir de point de départ.
2. **La généalogie** — RUNOFF 1964, roff, nroff 1971, troff 1973, ditroff 1979,
   groff 1990, groff 1.23 en 2023, avec les préprocesseurs branchés à leurs
   dates.
3. **La boucle de rétroaction** — registres, environnements, diversions,
   trappes, macros, et les flèches qui ferment le cycle. C'est la figure
   centrale de la partie, celle qui porte la section
   *Sous le capot : la machine à mettre en page*.
4. **Le placement d'une note de bas de page** — trois états : la trappe de bas de
   page initiale, la diversion mesurée, la trappe déplacée vers le haut.

Production :

```bash
pic -Tpdf figure.pic | groff -Tpdf > chapitres/04-groff/assets/figure.pdf
```

Le fichier `house.eps` du répertoire de notes pèse 49 Mo et sert d'exemple à
`.PSPIC` dans `groffTutorial.ms`. Il n'a pas sa place dans le livre.

Les outils de la chaîne ont été installés dans le conteneur de rédaction pour
la relecture, et les exemples du chapitre exécutés : groff 1.23.0 avec
`gropdf`, `soelim`, `preconv`, `tbl`, `pic`, `eqn`, `refer` et `chem` ;
`rsvg-convert` 2.62.4, qui convertit en PDF les six SVG du chapitre *Codes de
contrôle et interfaces texte* ; ImageMagick 7.1.2, qui convertit en EPS le
PNG du clavier ADM-3A ; GNU `m4` 1.4.21, sur lequel les cinq exemples de la
section *`m4`, le préprocesseur oublié* ont été vérifiés ; `inotifywait`
4.23.9, `fontforge` 20251009 et `make` 4.4.1. Les deux corrections qui en
sortent sont déjà dans le texte : `magick` au lieu de `convert`, et des
citations `m4` de deux caractères au lieu d'une.

Les deux livres cités dans la section *Pour aller plus loin* sont documentés,
non relus : le contenu annoncé pour *Unix Text Processing* vient du PDF du
répertoire de notes, celui du chapitre 9 de *The Unix Programming Environment*
vient de sa table des matières. Vérifier la pagination et l'éditeur de la
réimpression courante avant publication, et accorder ces deux notices avec
celles de l'avant-propos.
