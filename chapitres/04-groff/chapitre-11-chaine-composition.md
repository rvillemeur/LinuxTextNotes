# Chapitre 11 — La chaîne de composition autour de groff

> Brouillon de rédaction. Ce fichier est la source de travail du chapitre ;
> la conversion vers `index.mom` (groff `-mom`) viendra ensuite.

Une page de ce livre passe par six programmes avant d'arriver dans le PDF :
`md2mom.pl` traduit le Markdown en macros, `preconv` convertit l'encodage,
`pic` dessine les figures, `tbl` compose les tableaux, `troff` met en page et
`gropdf` écrit le fichier. Aucun ne connaît les autres. Ce chapitre décrit
ces programmes : les préprocesseurs, qui appliquent à la typographie l'idée
des tubes, le dessin, la chaîne d'outils qui produit ce livre, et enfin la
place de groff parmi les outils de composition de 2026.

Le fonctionnement interne du formateur (environnements, diversions, trappes,
registres d'état) n'est utile qu'à qui écrit ses propres macros ou cherche
pourquoi une macro se comporte mal. Il est décrit à part, dans l'annexe
*Les mécanismes internes de groff*.

---

## 11.1 Les préprocesseurs et les petits langages

Les préprocesseurs de groff appliquent à la typographie l'idée vue dans la
première partie : un programme par tâche, reliés par des tubes.

### La chaîne

```bash
pic figures.ms | tbl | eqn | groff -ms -Tpdf > figures.pdf
```

Chaque programme lit du texte, en traduit une partie et laisse passer le reste
sans y toucher. `pic` ne traite que ce qui se trouve entre `.PS` et `.PE`,
`tbl` entre `.TS` et `.TE`, `eqn` entre `.EQ` et `.EN`. Aucun ne connaît les
autres, et aucun ne sait mettre en page.

### Ce que produit un préprocesseur

Une seule commande suffit pour le voir. Le fichier `pic1.pic` décrit le schéma
d'une chaîne de compilation, que voici avec son dessin :

```pic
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

Neuf lignes, sans aucune coordonnée. On écrit « une ellipse, puis une flèche,
puis une boîte », et `pic` place les objets les uns après les autres,
dimensionne les boîtes selon leur texte et raccorde les flèches.

Voici sa sortie :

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

`pic` a traduit son langage en séquences d'échappement groff. Le mot `ellipse`
est devenu `\D'e 0.750i 0.500i'`, la boîte un polygone `\D'p`. La pointe de
flèche est tracée en deux fois, un polygone rempli `\D'P` puis le même contour
`\D'p`, parce que groff ne sait pas remplir et border en un seul appel.
L'étiquette est centrée par un calcul de largeur fait à la compilation :
`\h'0.375i-(\w'document'u/2u)'`.

C'est la relation entre un compilateur et un assembleur : `pic` est le langage
de haut niveau, les séquences `\D` le jeu d'instructions, et troff la machine.
Certains de ces programmes ne sont d'ailleurs que des scripts qui produisent
du code groff.

### Les tableaux : `tbl`

Un tableau `tbl` se compose d'une ligne d'options, puis des spécifications de
colonnes terminées par un point, puis des données.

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
colonne précédente, `^` fusion avec la ligne précédente. Des suffixes les
complètent : `b` gras, `i` italique, `W15` largeur imposée, `x` colonne
extensible. Les options globales les plus utiles sont `allbox` (tous les
filets), `box`, `center`, `expand`, `tab(;)` pour choisir le séparateur, et
`nospaces`.

Un texte long dans une cellule s'encadre par `T{` et `T}` ; il est alors
rempli et justifié normalement. C'est ce qui permet à un gabarit de CV de construire une mise en page sur deux
colonnes, les dates à gauche et les descriptions à droite, uniquement avec
`tbl` :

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

`rW15|lx` se lit : première colonne alignée à droite, de largeur 15, un filet
vertical, puis une deuxième colonne alignée à gauche et extensible. Se servir
d'un outil de tableaux pour construire une grille de mise en page est une
pratique ancienne, et tout à fait valable.

### Les formules : `eqn`

`eqn` traduit une notation linéaire proche de la lecture à voix haute. C'est
le plus ancien des petits langages : son article date de 1975. Chaque exemple
est suivi de sa composition.

```eqn
.EQ
pi = int from -1 to 1 dx over sqrt {1 - x sup 2}
.EN
```

```eqn
.EQ
y = sqrt { {sum from i=1 to N (x sub i - x bar ) sup 2} over {N-1} }
.EN
```

Le vocabulaire : `sup` et `sub` pour les exposants et indices, `over` pour les
fractions, `sqrt`, `sum`, `int`, `prod`, `from` et `to` pour les bornes,
`bar`, `hat`, `tilde`, `vec` pour les accents, les accolades pour grouper. Les
lettres grecques s'écrivent par leur nom : `alpha`, `phi`, `Omega`.

Deux fonctions sont indispensables. `define` crée une abréviation :

```eqn
.EQ
define disc 'b sup 2 - 4ac'
x = {-b +- sqrt disc} over 2a
.EN
```

`delim` permet d'écrire des formules dans le texte :

```eqn
.EQ
delim $$
.EN
.PP
On a donc $3 alpha + 10 beta = 4p$ dans le corps du texte.
```

`eqn` et le formateur doivent viser le même périphérique. Appelé seul, `eqn`
ne dit rien ; l'avertissement vient de troff, par un `.tm` qu'`eqn` insère
dans son flux, et seulement quand les deux périphériques diffèrent :

```bash
eqn formules.tr | groff -Tutf8
# warning: eqn should have been given a '-Tutf8' option
```

L'option `-e` de groff s'en charge ; dans un tube écrit à la main, il faut
écrire `eqn -Tpdf`.

### Les schémas : `pic`

`pic` est un vrai langage, avec variables, expressions, fonctions
trigonométriques, conditions, boucles et macros. Nous l'avons vu produire du
`\D` ; voyons ce qu'on écrit en entrée.

Les primitives et leur placement relatif :

```pic
.PS
box "box"; move; line "line" ""; move; arrow "arrow" "";
move; circle "circle"; move; ellipse "ellipse";
move; arc; down; move; "arc"
.PE
```

Les attributs, qui se cumulent. `move to` ramène le crayon sous la première
boîte pour commencer une nouvelle rangée :

```pic
.PS
box width 3 "un texte trop long pour une boîte par défaut";
move;
circle fill 0.4 rad 0.25;
move to 1st box.sw + (0, -0.4);
box dashed 0.05 width 1.2 "pointillé";
move;
box rad 0.15 width 1.2 "coins arrondis";
move to 1st box.sw + (0, -1.3);
line thickness 1.5 <-> right 1;
move;
spline right 1 then down .5 left 1 then right 1;
move;
line right 1.2 "texte au-dessus du trait" above;
.PE
```

Les directions `right`, `left`, `up` et `down` orientent la suite du dessin.
`then` enchaîne les segments. `at`, `with`, `from` et `to` placent un objet
par rapport à un objet existant, et les objets ont des points nommés : `.n`,
`.s`, `.e`, `.w`, `.nw`, `.center`, ainsi que `last box`, `2nd last []`, ou
une étiquette posée avec `Nom:`.

Ce sont les macros et les boucles qui font de `pic` un langage, et pas
seulement un format. L'exemple suivant dessine un bloc de cavaliers de
carte électronique, et vaut d'être lu en entier :

```pic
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
    "-" at (i/2, -1.6);
    "." at (i/2, -1.6 + sin(i)/2);
    ":" at (i/2, -1.6 + cos(i)/2);
};
.PE
```

On y trouve une macro paramétrée, une macro qui en appelle une autre six fois,
des blocs composites entre crochets avec leur propre espace de noms, un
remplissage calculé à partir d'un argument (`box fill (!$1)`), des accolades
pour dessiner sans déplacer le curseur, et une boucle `for` qui trace deux
sinusoïdes avec des caractères. Le tout en 1982.

### Les autres préprocesseurs

`refer` gère les bibliographies à partir d'une base de données texte. Il est
livré avec groff mais pas toujours installé.

`grap`, de Jon Bentley et Brian Kernighan, décrit des graphes de données et
produit du `pic` : la sortie d'un préprocesseur sert d'entrée à un autre.
`grap` ne fait pas partie de groff et s'installe à part.

`chem` dessine des formules chimiques et produit lui aussi du `pic`. `dformat`
dessine des formats de données binaires, et `ideal` décrit des figures par des
contraintes résolues numériquement. Ces outils sont anciens, mais ils montrent
qu'avec un langage de sortie commun, on peut ajouter un domaine sans toucher
au formateur.

### L'ordre de la chaîne

`pic` passe avant `tbl` parce qu'un schéma peut se trouver dans une cellule de
tableau, et `soelim` le plus tôt possible, parce que n'importe lequel de ces
blocs peut venir d'une inclusion : `soelim` *aplatit* les inclusions, en
remplaçant chaque ligne `.so fichier` par le contenu du fichier, et tous les
étages suivants voient un seul flux.

L'ordre exact n'est écrit nulle part en toutes lettres, mais `groff -V`
l'affiche, en montrant le tube qu'il aurait exécuté.

```bash
groff -V -s -k -t -e -p -R -mom -Tpdf fichier.mom
# preconv | soelim | refer | pic | tbl | eqn -Tpdf | troff -mom -Tpdf | gropdf
```

Cette ligne réserve une surprise : `preconv` passe **avant** `soelim`. C'est
ce qu'indique groff(1) : « A preprocessor unique to GNU roff is preconv(1) […]
When used, it is run before any other preprocessors. » Conséquence directe, et
pénible à découvrir soi-même : les fichiers inclus par `.so` ne passent jamais
par la conversion d'encodage.

Le symptôme est déroutant. Un fichier maître qui ne contient que des `.so`
vers les chapitres est converti, puis groff résout lui-même les inclusions,
*après* la conversion. Les chapitres arrivent donc avec leurs octets UTF-8
bruts, et chaque caractère accentué devient deux caractères : `é`, codé
`0xC3 0xA9`, s'affiche `Ã©`. La solution consiste à aplatir d'abord, puis à
convertir, en appelant soi-même `soelim` en premier :

```bash
soelim main.mom | preconv -e utf8 | groff -M . -mom -Tpdf > document.pdf
```

Chacun des trois programmes a un rôle distinct. `soelim` résout les inclusions
et ignore tout de l'encodage. `preconv` convertit l'encodage et ignore tout de
la mise en page. `groff` reçoit un flux aplati et converti, sans savoir d'où
vient le texte. Comme aucun étage ne dépend des autres, on peut réparer la
chaîne étage par étage.

On peut observer le problème d'encodage sans construire de document complet,
avec un simple tableau contenant un accent :

```bash
cat > t.tr <<'EOF'
.TS
tab(;) allbox;
lb lb
l l.
Outil;Rôle
tbl;tableaux
pic;schémas
.TE
EOF

tbl t.tr | groff -Tutf8            # sans conversion
groff -k -t -Tutf8 t.tr            # avec conversion
```

Le premier appel ne signale rien. Il affiche `RÃ´le` et `schÃ©mas` : chaque
octet de la séquence UTF-8 a été pris pour un caractère, et le périphérique
`utf8` sait les dessiner un par un. Le second appel produit le tableau
correct. Une seule lettre d'option sépare les deux, et seul le résultat permet
de voir la différence.

Le même oubli sur un périphérique sans accents, `-Tascii`, se manifeste
autrement : `troff` affiche `warning: character with input code 195 not
defined`, et le tableau s'affiche avec des trous, `Rle` et `schmas`. Ajouter
`-k` ne change que le message, qui devient `warning: special character '^o'
not defined` : la conversion a bien eu lieu, mais la police du périphérique
n'a pas le caractère. Un avertissement d'encodage pose donc deux questions :
l'entrée a-t-elle été convertie, et la sortie peut-elle représenter le
résultat ?

![La chaîne de compilation du livre : `soelim` d'abord, puis `preconv`, les
préprocesseurs au besoin, troff et un pilote de sortie](assets/chaine-compilation.png)

---

## 11.2 Dessiner : les escapes `\D`

groff sait dessiner, peu, mais directement, et c'est ce que `pic` utilise.

Il y a onze commandes, toutes de la forme `\D'<lettre> <arguments>'` : neuf
tracés et deux réglages. Le crayon part de la position courante et y reste à
la fin du tracé. Les unités par défaut sont `m` (cadratin) à l'horizontale et
`v` (interligne) à la verticale, ce qui surprend tant qu'on n'y pense pas :
mieux vaut indiquer l'unité explicitement.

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

Pour les cercles et les ellipses, le point courant est le point **le plus à
gauche** de la figure, et non son centre. C'est la convention de troff, on la
retrouve dans la sortie de `pic`, et elle surprend à chaque fois.

La couleur se règle de deux façons, à ne pas confondre :

```
\M[blue]       couleur de remplissage
\m[red]        couleur de trait et de texte
\D'Fg 0.5'     gris, 0 = noir, 1 = blanc
\D'Fr 1 0 0'   RVB, trois composantes
\D'Fc C M Y'   CMJ
\D'Fk C M Y K' CMJN
\D'Fd'         retour à la couleur de remplissage par défaut
```

La séquence `\Z'…'` exécute ce qu'elle contient **sans déplacer le crayon**.
C'est elle qui permet de superposer plusieurs tracés au même endroit.

L'exemple classique, tiré du manuel de groff, encadre un texte en mesurant sa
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

`\w'…'` mesure la largeur du texte, `\n[rst]` et `\n[rsb]` donnent sa hauteur
et sa profondeur après cette mesure, `\Z` dessine le cadre sans bouger, puis
le texte est écrit par-dessus. Ces cinq lignes montrent pourquoi `pic`
existe : personne ne veut dessiner ses figures de cette façon.

### Deux limites

**Pas de courbe de Bézier cubique exacte.** `\D'~'` trace une B-spline, qui
passe près des points de contrôle et non par eux : c'est un autre objet.
`grops` la traduit en `rcurveto` PostScript, donc en courbes de Bézier, mais
les points qu'on écrit ne sont pas ceux de la courbe. Pour une Bézier exacte,
il faut injecter du PostScript :

```
\X'ps: exec 100 200 moveto 150 300 250 300 300 200 curveto stroke'
```

Cela ne fonctionne qu'avec `-Tps` : la sortie PDF ignore ces injections.

**Pas de dégradés.** Il n'existe aucun mécanisme natif. On peut contourner le
problème de deux façons, dont une seule est recommandable.

La première consiste à injecter un *shading dictionary* PostScript, avec des
coordonnées en points PostScript, ce qui oblige à calculer la position absolue
sur la page. C'est fragile, et limité à `-Tps`.

La seconde passe par une image externe : un script, avec Cairo, Python ou
Inkscape, produit un PDF contenant le dégradé, que le document inclut :

```
.PDF_IMAGE -C degrade.pdf 340p 120p
```

C'est la meilleure solution, pour trois raisons : elle fonctionne avec
`-Tpdf`, elle ne dépend pas de la position de l'image dans la page, et elle
reste dans la logique du chapitre. Quand groff ne sait pas faire quelque
chose, un autre programme s'en charge, et le résultat entre dans la chaîne
sous forme de fichier.

Le document n'est donc pas produit par groff seul, mais par une chaîne
d'outils dont groff est le dernier maillon.

---

## 11.3 Tout piloter depuis la ligne de commande

Cette section n'apporte aucune nouvelle fonction de groff. Elle montre que
produire un livre revient à enchaîner des commandes, comme dans la première
partie, en prenant pour exemple la fabrication de ce livre.

### Les outils de la chaîne

Pour produire le PDF, la chaîne utilise :

| Outil | Rôle dans la chaîne |
|---|---|
| `vi` | rédaction des chapitres, en Markdown |
| `git` | versionnement des sources |
| `make` | ordonnancement des dépendances |
| `md2mom.pl` | traduction du Markdown en macros `-mom` |
| `preconv` | conversion d'encodage |
| `pic`, `tbl` | figures et tableaux |
| `groff`, `pdfmom` | composition, en deux passes pour la table des matières |
| `gropdf` | pilote de sortie PDF |
| `bibliographie.pl` | bibliographie, lue dans une base au format de `refer` |
| `index.pl` | index, à partir des pages que groff écrit dans son journal |
| `veuves.pl`, `pdftotext` | repérage des lignes restées seules en haut de page |
| `signets.pl` | retouche des signets du PDF |
| `fontforge`, `afmtodit` | préparation des polices du code |
| `source-highlight` | coloration du code, pour l'édition en couleur |

Aucun de ces programmes ne connaît les autres. Chacun lit des fichiers ou un
flux, écrit des fichiers ou un flux, et renvoie un code de retour : il n'en
faut pas plus pour les combiner.

Cinq d'entre eux, les scripts Perl en `.pl`, ont été écrits pour ce livre.
Chacun fait une seule chose, et ils tiennent ensemble en moins de mille cinq
cents lignes. Ils ont été écrits avec l'aide d'un modèle de langage, comme le
raconte la section *Des outils anciens redevenus abordables*.

### Du Markdown aux macros : `md2mom.pl`

groff ne lit pas le Markdown. Le Markdown a pourtant un avantage pour écrire :
il se lit tel quel, sans un point en début de ligne tous les trois mots. Le
livre est donc rédigé en Markdown, et un script le traduit en `-mom` au moment
de la composition. Un fichier comme celui-ci :

```
## 1.1 Un exemple

Le shell lit une **ligne**, puis lance `grep`.
```

devient, pour l'essentiel :

```
.HEADING 2 "1.1 Un exemple"
.PP
Le shell lit une \f[B]ligne\f[R], puis lance \f[CR]grep\f[R].
```

Un titre devient `.HEADING`, un paragraphe `.PP`, le gras et le code des
changements de police. Un tableau devient un bloc `.TS`/`.TE` pour `tbl`, et
une image renvoie à sa source `pic`, que le script insère entre `.PS` et
`.PE`. Les notes de travail qui accompagnent chaque chapitre dans les sources
sont écartées.

Le script est aussi l'endroit où vivent les décisions de mise en page :
paragraphes sans retrait séparés d'une demi-ligne, titres de chapitre
soulignés, code en DejaVu Sans Mono de 8 points, blocs de code courts qui ne
se coupent pas d'une page à l'autre. Il les écrit en tête du fichier `-mom`
qu'il produit, sous forme de réglages et de quelques macros. Les chapitres,
eux, ne contiennent aucune instruction de mise en page.

### Le `Makefile` et `compose.sh`

La cible principale du `Makefile` tient en deux lignes :

```make
livre.pdf: $(LIVRE_DEPS)
	outils/compose.sh $@ $(LIVRE_MD)
```

`LIVRE_MD` est la liste des fichiers Markdown dans l'ordre de lecture,
construite par `$(wildcard)` : ajouter un chapitre ne demande pas de modifier
le `Makefile`. `LIVRE_DEPS` ajoute les scripts, la bibliographie et les
polices : modifier `md2mom.pl` recompose le livre.

`compose.sh` est un script shell d'une centaine de lignes, qui enchaîne les
étapes dans l'ordre :

1. traduire chaque chapitre avec `md2mom.pl`, et mettre les résultats bout à
   bout ;
2. composer une première fois sans rien produire (`groff -z`), pour relever
   dans le journal les pages où tombent les entrées d'index ;
3. écrire l'index avec `index.pl` et la bibliographie avec `bibliographie.pl` ;
4. composer le livre avec `pdfmom`, qui fait deux passes pour placer la table
   des matières ;
5. lire le PDF avec `pdftotext` et demander à `veuves.pl` si une dernière
   ligne de paragraphe se retrouve seule en haut d'une page ; si oui, forcer
   le saut une ligne plus tôt et recommencer à l'étape 2.

L'étape 5 tourne en général deux ou trois fois. Elle remplace ce que groff ne
sait pas faire seul, comme on le verra plus loin avec TeX : revenir sur une
page déjà composée.

Chaque étape lit des fichiers et en écrit, dans le répertoire `.livre/`.
Quand la composition échoue, on peut donc reprendre une étape à la main, sur
les fichiers qu'a laissés la précédente, avec `-Z` ou un `head` intercalé.
Les avertissements de groff vont dans `livre.log`, qui reste vide quand tout
va bien : c'est la convention Unix du silence en cas de succès.

### Convertir les figures

Les figures de ce livre sont toutes décrites en `pic`, et n'ont pas besoin de
conversion. Une photographie ou un schéma venu d'ailleurs en a besoin : pour
une sortie PDF, groff accepte deux formats d'image : EPS et PDF. Ni SVG,
ni PNG, ni JPEG. Ce n'est pas un oubli, mais une conséquence de
l'architecture : `gropdf` incorpore l'image telle quelle, et ne contient aucun
décodeur.

Il faut donc une étape de conversion, qui se fait en ligne de commande comme
le reste :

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

On utilise `magick` et non `convert` : la commande `convert` existe toujours
dans ImageMagick 7, mais elle est obsolète et affiche un avertissement sur la
sortie d'erreur à chaque appel.

Ces conversions trouvent naturellement leur place dans une règle de `make` :

```make
%.pdf: %.svg
	rsvg-convert -f pdf -o $@ $<
```

La dépendance des figures dans la cible principale fait le reste.

### Installer une police

Pour utiliser une police TrueType ou OpenType, il faut générer les tables de
largeurs dont le formateur a besoin : c'est le fichier de description, hérité
de 1973, qui rend la mise en page indépendante du périphérique.

Ce livre en a eu besoin pour le code. Les polices de base du PDF n'ont pas les
traits de boîte (`├─┐`) des arborescences et des tableaux dessinés, et le code
est donc composé en DejaVu Sans Mono. Le script `polices.sh` du livre prépare
cette police en trois commandes : `fc-match` trouve le fichier TrueType
installé sur le système, `fontforge` le convertit en Type 1, et `afmtodit`,
livré avec groff, écrit la description de la police. Le résultat va dans un
répertoire `polices/` que l'option `-F` désigne à groff. Peter Schaffter,
l'auteur de `-mom`, distribue un script plus complet, `install-font.sh`, qui
fait le même travail pour une famille entière.

Dans ce système de composition qu'on dit archaïque, l'installation d'une
police est donc un script shell qui enchaîne des programmes existants, sans
format d'extension, sans API, sans service. On peut le lire, le modifier, et
comprendre ce qu'il fait.

### Générer du contenu depuis le shell

Comme un document groff est du texte, n'importe quel programme peut en
produire, ce qui ouvre beaucoup de possibilités.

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

La source du livre reste écrite à la main pour la rédaction, et devient
générée pour les données. C'est l'auteur qui choisit où passe la limite, pas
l'outil.

### Le préprocesseur `m4`

Il existe un autre préprocesseur, qui n'est pas propre à groff mais qu'on lui
associe depuis longtemps : `m4`, décrit par Kernighan et Ritchie en 1977.
C'est un processeur de macros généraliste, plus puissant que le préprocesseur
du C.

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

Il faut d'abord régler un point qui bloque tout si on l'ignore. Le caractère
de citation fermante par défaut de `m4` est l'apostrophe, qui sert aussi de
préfixe aux requêtes sans rupture de groff, et d'élision en français. Il faut
le changer dès la première ligne :

```m4
changequote([[, ]])dnl
```

Les citations `m4` s'écrivent désormais `[[` et `]]`, et les apostrophes du
texte français passent sans problème. Les crochets sont doublés parce que
groff utilise le crochet simple dans ses propres séquences d'échappement
(`\X[…]`, `\f[CB]`, `\[oq]`). Avec `changequote([, ])`, `m4` prendrait ces
crochets pour des citations et les supprimerait : `\X[pdf: …]` deviendrait
`\Xpdf: …`, que groff ne comprend plus. Avec des citations de deux caractères,
un crochet seul passe tel quel. `dnl` (*discard to newline*) supprime le reste
de la ligne, saut de ligne compris : sans lui, chaque définition laisserait
une ligne vide dans la sortie, que groff traduirait par un blanc dans la page.

Les constantes :

```m4
changequote([[, ]])dnl
define([[VERSION]], [[2.1]])dnl
define([[DATE_PUB]], [[décembre 2026]])dnl
.PP
Ce document décrit la version VERSION, publiée en DATE_PUB.
```

L'inclusion conditionnelle est l'usage le plus utile :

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

On obtient deux éditions à partir d'une seule source, avec une option sur la
ligne de commande. Le même mécanisme sert aux variantes de sortie :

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

Trois pièges sont à connaître :

1. L'ordre d'expansion n'est pas intuitif : `m4` développe les arguments
   avant la macro, sauf s'ils sont cités. Une macro qui en contient une autre
   doit donc citer son corps.
2. Un `$1` dans un exemple de shell sera pris pour un argument de macro `m4`
   s'il apparaît dans le corps d'une macro. Il faut le citer ou l'échapper.
3. `include()` n'est pas `.so` : `include()` développe les macros `m4` du
   fichier inclus, alors que `.so` se contente de l'insérer pour groff. Les
   deux peuvent coexister dans une même chaîne, et il faut choisir à chaque
   inclusion.

Ce livre n'utilise pas `m4`. Ses éditions en noir et blanc et en couleur
viennent pourtant d'une seule source : `md2mom.pl` lit une variable
d'environnement et choisit les figures et la police du code en conséquence.
Chaque couche supplémentaire est une couche de plus à déboguer, et `m4`
n'aurait rien ajouté ici. La question se pose pourtant dès
qu'un document doit exister en plusieurs éditions à partir d'une seule source,
ou qu'une partie de son contenu est répétitive et structurée. `m4` est
installé sur toutes les machines Unix, n'a aucune dépendance, et ne sait rien
de groff, ce qui permet justement de l'utiliser avec lui.

### Pas d'application de publication

Reprenons le tableau du début de la section : une quinzaine de programmes,
dont aucun ne connaît les autres, produisent ensemble un ouvrage composé.
Ceux qui manquaient ont été écrits pour l'occasion, chacun pour une seule
tâche.

Aucune application de publication ne figure dans cette liste. Il n'y a pas de
projet, pas de base de données de document, pas de format de sauvegarde, pas
de version de fichier à migrer : seulement des fichiers texte, un `Makefile`,
un script shell, et des programmes qui lisent et écrivent des flux.

---

## 11.4 Les limites de groff et les autres outils

groff a des limites, et d'autres outils les traitent mieux.

### groff et TeX

On compare souvent les deux, mais la comparaison est souvent mal posée : il ne
s'agit pas de deux mises en œuvre d'une même idée, mais de deux idées
différentes.

**groff remplit ligne par ligne.** Il accumule des mots jusqu'à ce que la
ligne soit pleine, la coupe, puis passe à la suivante. La décision est locale
et définitive : une seule passe, un état courant, pas de retour en arrière.

**TeX traite le paragraphe comme un tout.** Donald Knuth, en 1978, pose le
problème autrement : parmi toutes les façons de découper un paragraphe en
lignes, trouver celle qui minimise une mesure globale de laideur (espaces trop
étirés, césures trop nombreuses, césures sur deux lignes consécutives). C'est
un problème d'optimisation, résolu par programmation dynamique.

La différence se voit sur un paragraphe difficile : TeX produit un gris
typographique plus régulier, parce qu'il accepte de dégrader une ligne pour en
améliorer trois. groff ne le peut pas : quand il arrive à la ligne difficile,
les précédentes sont déjà composées.

Les autres différences tiennent au contexte plus qu'à la qualité.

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

TeX est un langage complet *en lui-même*, qui garde la complexité à
l'intérieur du programme ; groff confie la programmation aux préprocesseurs et
au shell. TeX forme un environnement à lui seul, groff est un maillon d'une
chaîne.

Knuth a d'ailleurs aussi écrit METAFONT, pour dessiner les caractères : son
ambition était plus large.

Chaque outil répond mieux au problème pour lequel il a été conçu. Pour une
thèse de mathématiques, LaTeX s'impose. Pour une page de manuel, c'est groff,
puisque c'est devenu sa fonction première. Pour un livre technique qu'on veut
composer avec les outils du système, sans installer sept gigaoctets, groff
convient très bien.

### Typst et Quarkdown

Deux projets récents sont intéressants, parce qu'ils montrent ce qu'on
reproche aujourd'hui aux outils établis.

**Typst**, publié en logiciel libre en mars 2023 et issu de deux mémoires de
master, est écrit en Rust. Il mise sur la facilité d'usage. Sa syntaxe est
légère, entre Markdown et un langage de script. On l'étend avec deux notions
simples : les *set rules*, qui fixent des valeurs par défaut, et les *show
rules*, qui redéfinissent la mise en forme d'un type d'élément, sur un arbre
de document typé et non sur un flux de jetons. La compilation est
incrémentale, par mémoïsation : une modification ne recompose que ce qui en
dépend, si bien que l'aperçu est presque instantané. Et ses messages d'erreur
indiquent une ligne et une cause, ce qui, après trente ans de TeX, compte
beaucoup.

Ses points faibles actuels : les graphiques avancés, où il reste loin de `pic`
et de TikZ ; l'absence d'un algorithme de paragraphe du niveau de celui de
TeX ; et surtout le monde de l'édition, puisque les revues et arXiv demandent
toujours du LaTeX.

**Quarkdown**, né d'un mémoire universitaire en 2024 et publié à partir de
2025, part d'un autre constat : le problème n'est plus la typographie, mais la
multiplication des formats de sortie. Écrit en Kotlin, c'est un langage de
mise en page proche de Markdown, Turing-complet, qui produit à partir d'une
seule source du HTML continu, du HTML paginé, des diapositives reveal.js et du
PDF. Il suffit de déclarer `.doctype {paged}` pour que le même document
devienne un livre.

Sa limite tient à sa chaîne : le PDF est produit par un navigateur sans
interface, Puppeteer. La typographie fine est donc celle de CSS, bien
meilleure qu'il y a dix ans, mais toujours en dessous d'un moteur dédié.

### Quatre générations d'outils

Le plus éclairant n'est pas de comparer les fonctions, mais les problèmes que
chaque outil a voulu résoudre.

| Génération | Outil | Problème résolu |
|---|---|---|
| 1973 | troff / groff | organiser un flux de texte en pages |
| 1978 / 1984 | TeX / LaTeX | optimiser la qualité typographique |
| 2023 | Typst | rendre l'écriture et le débogage supportables |
| 2025 | Quarkdown | produire tous les formats depuis une source |

Chacun a résolu son problème, et garde les faiblesses de ne pas avoir traité
les autres. Le plus récent ne remplace pas les précédents : ce sont des
réponses à des questions différentes, posées à cinquante ans d'écart.

### Dans quels cas utiliser groff

groff convient si le document doit se composer avec les outils déjà présents
sur n'importe quel Unix ; s'il s'agit d'une page de manuel, où il n'a pas
d'équivalent ; si la chaîne doit rester lisible et déboguable de bout en
bout ; si la source doit rester exploitable dans trente ans ; ou si l'on veut
comprendre comment fonctionne un formateur, car celui-ci est petit et son code
se lit.

Un autre outil conviendra mieux si le document contient beaucoup de
mathématiques, s'il doit être soumis à une revue, s'il est rédigé à plusieurs
par des personnes qui n'écriront pas de macros, si la qualité du paragraphe
passe avant tout, ou si l'aperçu instantané est indispensable.

Pour ce livre, une raison de plus a compté : il parle de l'environnement texte
sous Linux, et il aurait été étrange de le composer avec autre chose.

---

## 11.5 Ce que groff nous apprend

La première partie présentait bash comme un langage pour enchaîner des
commandes, et la partie *Le terminal* le terminal comme un empilement de
couches qui s'ignorent. groff complète cette série, et il en ressort cinq
observations.

**Le texte brut se conserve.** Les sources de ce livre sont des fichiers que
n'importe quel éditeur ouvre, que `diff` compare, que `git` versionne, que
`grep` fouille et qu'on lit sans outil. Elles seront encore lisibles dans
trente ans, puisqu'il n'y a rien à décoder. Ce n'est pas le cas des formats de
traitement de texte des années quatre-vingt-dix, et une partie des documents
écrits avec eux est déjà perdue.

**Séparer le contenu du rendu demande un effort au départ** : nommer ses
intentions, écrire un fichier de style, s'abstenir de mettre un `\f[B]` dans
le texte. Cet effort est récompensé à chaque changement de maquette, à chaque
nouveau format de sortie, et chaque fois qu'on reprend le document après six
mois.

**Une architecture claire survit à son matériel.** La boucle registres,
environnements, diversions, trappes, décrite dans l'annexe *Les mécanismes
internes de groff*, a été conçue pour une photocomposeuse de 1973 qui
n'existe plus, et elle fonctionne toujours. Chacun des quatre
mécanismes répond à une question précise et indépendante des autres : mesurer
avant de décider, isoler l'état typographique, déclencher du code à une
position donnée, exposer l'état interne en lecture.

**L'assemblage de petits outils s'étend facilement.** On peut ajouter à groff
un domaine entier, formules, tableaux, schémas, graphes ou molécules, sans
toucher une ligne du formateur : il suffit d'écrire un programme qui produit
son langage. La chaîne `grap | pic | tbl | eqn | groff` compte quatre étages
de traduction, dont aucun ne connaît les autres, exactement comme les tubes de
la première partie.

**groff répond à sa propre question.** Ce n'est pas un TeX de moindre qualité,
mais la réponse à une autre question, posée cinq ans plus tôt : comment
organiser un flux de texte en pages, sur une machine lente, avec une sortie
interchangeable, tout en restant combinable avec le reste du système ? Pour
cette question, il reste la meilleure réponse, et elle tient en quelques
mégaoctets, installés partout.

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

C'est la documentation la plus complète de l'écosystème groff, rédigée par
l'auteur du paquet lui-même.

- `https://www.schaffter.ca/mom/momdoc/toc.html` : le manuel HTML, par thème ;
- `https://www.schaffter.ca/mom/mom-pdf.pdf` : le même en PDF, plusieurs
  centaines de pages.

### Les sources, à lire

```bash
less /usr/share/groff/1.23.0/tmac/s.tmac       # -ms, le meilleur cours
less /usr/share/groff/1.23.0/tmac/om.tmac      # -mom (mom.tmac = talon)
less /usr/share/groff/1.23.0/font/devps/prologue
ls   /usr/share/doc/groff/              # le manuel en texte, les sources -ms et -me
ls   /usr/share/doc/groff/examples/     # chem, hdtbl, et un jeu complet pour -mom
```

### Deux livres

*Unix Text Processing*, écrit en 1987 par Dale Dougherty et Tim O'Reilly, est
entièrement consacré à la chaîne `vi`, `nroff`, `troff`, `tbl`, `eqn`, `sed`
et `awk`, c'est-à-dire au sujet du présent ouvrage. Sa version 1.0 est
librement distribuable et se trouve en ligne.

*The Unix Programming Environment*, de Brian Kernighan et Rob Pike (Prentice
Hall, 1984), le complète. Son chapitre 9 compose un document complet avec
troff, `tbl` et `eqn`, en partant du principe qui guide toute cette partie :
le formateur est un programme de plus dans un tube, et la mise en page se fait
en combinant de petits langages. Ses huit premiers chapitres sont la référence
de la première partie de ce livre. On le trouve encore.

---

## Note de production

Les deux figures de la partie sont dessinées en `pic` dans
`chapitres/04-groff/assets/`, avec un aperçu `.png` pour le brouillon
Markdown (les deux figures des mécanismes internes, `boucle-machine.pic` et
`note-bas-de-page.pic`, ont suivi le texte dans `chapitres/annexes/assets/`) :

1. `chaine-compilation.pic` : la chaîne de compilation, dans la section
   *L'ordre de la chaîne* ;
2. `genealogie-groff.pic` : la généalogie, au début de la section
   *Généalogie : de RUNOFF à groff 1.23* du chapitre précédent.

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
section *Le préprocesseur `m4`* ont été vérifiés ; `inotifywait`
4.23.9, `fontforge` 20251009 et `make` 4.4.1. Les deux corrections qui en
sortent sont déjà dans le texte : `magick` au lieu de `convert`, et des
citations `m4` de deux caractères au lieu d'une.

Les deux livres cités dans la section *Pour aller plus loin* sont documentés,
non relus : le contenu annoncé pour *Unix Text Processing* vient du PDF du
répertoire de notes, celui du chapitre 9 de *The Unix Programming Environment*
vient de sa table des matières. Vérifier la pagination et l'éditeur de la
réimpression courante avant publication, et accorder ces deux notices avec
celles de l'avant-propos.
