# Chapitre 10 — Composer avec groff

> Brouillon de rédaction. Ce fichier est la source de travail du chapitre ;
> la conversion vers `index.mom` (groff `-mom`) viendra ensuite.

Ce que groff produit aujourd'hui, d'où il vient, et comment on s'en sert : les
commandes de base, les trois niveaux de syntaxe du langage, les paquets de
macros qui le rendent utilisable, et l'écriture de ses propres macros.

---

## 10.1 Ce que le texte sait faire

Commençons par le résultat, parce que l'argument ne tient que si le résultat
tient.

### Un inventaire de ce qui est possible

Avec groff et les paquets livrés avec lui, en n'écrivant que du texte brut, on
obtient :

- une page de titre, une table des matières générée automatiquement, des
  en-têtes et pieds de page distincts selon la parité de la page ;
- des titres hiérarchiques numérotés, avec report dans la table des matières et
  liens cliquables dans le PDF ;
- la justification avec césure, selon un dictionnaire par langue — y compris le
  français, via `hyphen.fr` ;
- les notes de bas de page, qui se renumérotent et se repaginent toutes seules,
  y compris quand une note déborde sur la page suivante ;
- les notes de fin, l'index, les bibliographies ;
- des tableaux avec filets, cellules fusionnées, alignement sur la virgule
  décimale et débordement sur plusieurs pages ;
- des formules mathématiques en notation linéaire, composées selon les règles
  typographiques des mathématiques ;
- des schémas vectoriels décrits par des contraintes géométriques, pas par des
  coordonnées absolues ;
- des graphes de données, des diagrammes de molécules chimiques ;
- le dessin vectoriel direct : lignes, arcs, ellipses, polygones remplis,
  épaisseur et couleur de trait ;
- les colonnes, les lettrines, les filets, les encadrés, les blocs flottants qui
  se placent là où il reste de la place ;
- des sorties en PDF, PostScript, HTML, et en texte brut pour un terminal — à
  partir de la *même* source.

Cette dernière ligne est la plus importante du chapitre. Une page de manuel et
un livre imprimé sont le même genre d'objet pour groff. C'est la séparation du
contenu et du rendu, poussée jusqu'à son terme : la source ne décrit pas une
apparence, elle décrit une structure, et le périphérique de sortie décide de
l'apparence.

### La mise en abyme

Le livre que vous lisez est composé avec groff, paquet de macros `-mom`,
sortie PDF. Sa source est une arborescence de fichiers texte :

```
main.mom                       ← fichier maître : métadonnées, appels .so
style.mom                      ← mise en page, macros maison
chapitres/00-avant-propos/     ← avant-propos
chapitres/01-bash/             ← ouverture de partie + trois chapitres
chapitres/02-outils/           ← ouverture de partie + quatre chapitres
chapitres/03-terminal/         ← ouverture de partie + deux chapitres
chapitres/04-groff/            ← ouverture de partie + deux chapitres
chapitres/05-epreuve/          ← ouverture de partie + deux chapitres
chapitres/99-conclusion/       ← conclusion, hors partie
```

La commande qui produit le PDF tient sur une ligne :

```bash
soelim main.mom | preconv -e utf8 | groff -M . -mom -Tpdf > document.pdf 2>groff.log
```

Trois programmes en tube, une redirection pour le résultat, une autre pour le
journal. Rien dans cette ligne n'est spécifique à l'édition : c'est la forme
canonique d'un traitement Unix, celle décrite dans la première partie. Le
livre est son propre exemple, et le chapitre que vous lisez décrit l'outil qui
le compose.

Ce retour sur soi n'est pas une coquetterie. Il a une conséquence pratique :
chaque fois que ce chapitre affirme quelque chose sur groff, cette affirmation
est vérifiable en compilant le livre.

### Ce que groff ne fait pas

Il faut dire tout de suite ce qui manque, pour que le reste soit crédible.

groff ne fait pas de dégradés. Il ne fait pas de courbes de Bézier cubiques
exactes. Il n'a pas d'aperçu interactif, pas de « ce que vous voyez est ce que
vous obtenez », pas de réglage à la souris. Son algorithme de justification
est local et non global, ce qui le place typographiquement derrière TeX sur
les paragraphes difficiles. Ses messages d'erreur sont laconiques.
L'installation d'une police demande un script. Et sa documentation, tout en
étant exhaustive, suppose qu'on connaisse déjà le vocabulaire.

On reviendra sur chacun de ces points à la section *Les limites, et le paysage
de 2026*. Les mentionner ici évite le malentendu : la thèse de ce chapitre
n'est pas que groff est le meilleur outil de composition de 2026. Elle est que
le texte brut, plus des programmes qui le transforment, suffit à produire un
livre — et que groff l'a prouvé avant tous les autres.

---

## 10.2 Généalogie : de RUNOFF à groff 1.23

L'histoire de groff explique sa forme, exactement comme l'histoire du télétype
expliquait la forme du terminal dans la partie *Le terminal*. Elle explique
aussi en quoi l'outil était avant-gardiste, ce qui demande de dire précisément
ce qui, à chaque étape, n'existait pas encore ailleurs.

### 1964 — RUNOFF, et l'idée d'une commande dans le texte

Jerome Saltzer écrit `RUNOFF` pour le système CTSS du MIT. L'idée fondatrice
tient en une convention : dans un fichier texte, une ligne qui commence par un
point n'est pas du texte, c'est un ordre donné au formateur.

```
.sp 2
.ce
Titre centré
.sp
Et ici du texte ordinaire, que le programme va remplir et
justifier tout seul.
```

Cette convention est encore celle de groff aujourd'hui, soixante ans plus
tard, sans la moindre modification. Les lignes ci-dessus se compilent telles
quelles.

Deux notions apparaissent avec elle, et il faut les nommer parce qu'elles
servent dans tout le chapitre.

Le *remplissage* (`fill`) : le formateur ignore les fins de ligne de la source
et accumule les mots jusqu'à ce que la ligne de sortie soit pleine. L'auteur
écrit ses lignes comme il veut, le programme décide des coupures.

La *justification* : une fois la ligne pleine, les espaces sont élargis pour
que le bord droit soit aligné.

C'est peu de choses dit comme cela. En 1964, c'est énorme : cela signifie
qu'un auteur peut modifier un paragraphe au milieu sans avoir à récrire la
mise en page de tout ce qui suit. Le document devient un flux, et non une
image.

### 1971 — roff, nroff, et la justification économique d'Unix

`roff` est le portage du concept sur le Unix naissant. Puis Joseph Ossanna
écrit `nroff` (*new roff*), qui ajoute le pilotage de l'imprimante et les
macros.

Un détail de contexte vaut d'être connu, parce qu'il explique pourquoi la
composition de texte est si profondément inscrite dans Unix. Au début des
années soixante-dix, Unix n'est pas un projet financé : c'est un travail mené
sur le temps disponible, sur une machine récupérée. Ce qui lui donne sa
légitimité institutionnelle aux Bell Labs, c'est que le service des brevets
s'en sert pour produire ses dossiers. Le premier véritable utilisateur d'Unix,
hors de l'équipe, est un service de rédaction. La composition de texte n'est
pas un accessoire d'Unix : c'est l'application qui a justifié son existence.

### 1973 — troff, et la machine qui a laissé ses traces

Ossanna écrit `troff` pour piloter une photocomposeuse Graphic Systems CAT,
achetée par le laboratoire. Cette machine expose du texte sur film à travers
un disque de polices tournant, et ses contraintes matérielles sont entrées
dans le langage pour n'en jamais ressortir.

Le CAT porte quatre polices simultanément. D'où les quatre positions de
montage que groff conserve par défaut. On peut le vérifier aujourd'hui même :

```bash
cat > fontes.tr <<'EOF'
.nf
.ft 1
position 1 : \n[.fn]
.ft 2
position 2 : \n[.fn]
.ft 3
position 3 : \n[.fn]
.ft 4
position 4 : \n[.fn]
EOF
groff -Tascii fontes.tr
```

```
position 1 : R
position 2 : I
position 3 : B
position 4 : BI
```

Romain, italique, gras, gras italique : les quatre polices du disque de 1973,
aux mêmes places. À l'écran, les trois dernières lignes sortent réellement
dans leur police, car `grotty` traduit les changements de police en attributs
de terminal.

> **Note.** Toutes les sorties terminal de ce chapitre sont données ici
> débarrassées de ces attributs. Pour obtenir le même texte nu, il y a deux
> voies : `GROFF_NO_SGR=1 groff -Tascii fichier | col -b`, qui demande le
> vieux surlignage par retour arrière puis le supprime, ou un filtre sur les
> séquences, `groff -Tutf8 fichier | sed 's/\x1b\[[0-9;]*m//g'`.

Demander la position 5 donne encore, en 2026, `warning: no font mounted at
position 5`.

Le CAT impose aussi des tailles de corps discrètes, prises dans une liste, et
un jeu de caractères limité. Et les noms de requêtes de `troff` font deux
caractères, parce que l'analyseur de l'époque ne lisait pas plus loin. Cette
limite de deux caractères survit dans tous les noms historiques : `.sp`,
`.br`, `.ll`, `.in`, `.ad`, et dans les macros des anciens paquets — `.SH`,
`.PP`, `.TH`, `.NH`. GNU troff l'a levée, ce qui est précisément ce qui permet
au paquet `-mom` d'offrir `.HEADING`, `.FOOTNOTE` et `.PT_SIZE`.

C'est aussi en 1973 qu'apparaît le point le plus avant-gardiste de tout
l'édifice, et il est caché dans un endroit qu'on ne regarde pas : un fichier
de description de périphérique. troff ne connaît pas le CAT en dur. Il lit, au
démarrage, un fichier qui décrit la résolution de la machine, ses polices
disponibles et la largeur de chaque caractère. Toute la mise en page est
calculée à partir de ces chiffres.

### 1979-1982 — ditroff, l'indépendance du périphérique

Ossanna meurt en 1977. Brian Kernighan reprend troff, le récrit en C, et en
fait `ditroff` — *device independent troff*.

Le principe est celui qu'on appellerait aujourd'hui une représentation
intermédiaire. troff ne produit plus les octets de commande d'une
photocomposeuse particulière : il produit un flux de commandes abstraites, en
texte, du genre « déplace-toi à telle position », « écris ce caractère », «
trace une ligne jusqu'à là ». Un deuxième programme, le *pilote de sortie*,
traduit ce flux pour une machine donnée.

On peut regarder ce flux directement :

```bash
printf 'Bonjour\n' | groff -Z -Tps | head -12
```

L'option `-Z` arrête la chaîne avant le pilote. Ce qui sort est la sortie de
troff elle-même, lisible.

Cette séparation est la raison pour laquelle le même fichier source produit
aujourd'hui un PDF, une page HTML ou un affichage de terminal : il a suffi
d'écrire un pilote de plus. `grops` pour PostScript, `gropdf` pour PDF,
`grotty` pour le terminal, `grohtml` pour HTML. La source, elle, n'a pas
bougé. Les pilotes des années 2020 consomment la sortie d'un formateur conçu
pour une machine de 1973.

### 1974-1984 — les préprocesseurs, ou l'invention des petits langages

Dans la même décennie, l'équipe des Bell Labs produit une série de programmes
qui ne mettent rien en page du tout. Ils traduisent une notation spécialisée
en code troff, et se branchent en amont dans un tube.

| Année | Programme | Auteurs | Domaine |
|---|---|---|---|
| 1974 | `eqn` | Kernighan, Cherry | formules mathématiques |
| 1976 | `tbl` | Lesk | tableaux |
| 1978 | `refer` | Lesk | références bibliographiques |
| 1982 | `pic` | Kernighan | schémas vectoriels |
| 1984 | `grap` | Bentley, Kernighan | graphes de données |

Les deux documents fondateurs sont dans le répertoire de références de ce
chapitre : `eqn.pdf` et `pic.pdf`. Ils méritent d'être lus pour eux-mêmes, et
pas seulement pour leur contenu technique : ce sont les premiers textes qui
formulent explicitement la méthode des *petits langages*. Plutôt qu'ajouter
des fonctions à un gros programme, on écrit un langage minuscule, dédié à un
seul domaine, dont le compilateur produit l'entrée du gros programme.

La section *Les préprocesseurs, ou l'art des petits langages* détaille ces
outils. Ce qu'il faut retenir ici, c'est la date :
`eqn` est de 1974, un an après les tubes, et la méthode est donc exactement
contemporaine du mécanisme qui la rend possible. Il faudra en revanche douze
ans pour que les « petits langages » deviennent un sujet d'article : Jon
Bentley leur consacre sa chronique *Programming Pearls* d'août 1986 dans les
*Communications of the ACM*, et c'est `pic` qu'il prend pour exemple.

### 1990 — groff, la réimplémentation libre

James Clark écrit GNU troff à partir de zéro, en C++, sans regarder le code
d'AT&T. `groff` est compatible avec ditroff, ajoute énormément, et est libre.
Clark est aussi l'auteur de `expat` et d'une grande partie de l'outillage SGML
et XML des années quatre-vingt-dix — même profil de problème : un format texte
structuré, un analyseur, une transformation.

Les ajouts de groff sont ceux qui rendent l'outil utilisable aujourd'hui :
noms de requêtes, de registres et de macros de longueur libre ; registres
d'état lisibles depuis le document ; couleurs ; dessin vectoriel étendu ;
`.while` et les expressions conditionnelles complètes ; les environnements
multiples ; et une documentation gigantesque.

La version courante est **groff 1.23.0**, sortie en 2023. C'est elle qui est
utilisée pour ce livre, et c'est elle que le chapitre décrit.

### Pourquoi « avant-gardiste » n'est pas un compliment de politesse

Récapitulons la liste, parce que c'est l'objectif annoncé du chapitre. Entre
1964 et 1984, cette lignée d'outils a établi :

**Le texte brut comme format source.** Lisible, modifiable par n'importe quel
éditeur, diffable, versionnable. Les traitements de texte des années
quatre-vingt ont pris le chemin inverse — format binaire propriétaire — et
l'industrie a mis trente ans à revenir.

**La séparation du contenu et du rendu.** L'auteur écrit « ceci est un titre
de niveau deux », pas « ceci est en Helvetica quatorze gras ». L'apparence est
décidée ailleurs, dans un fichier de style qu'on change sans toucher au texte.
C'est, exactement, l'argument qui a fait adopter CSS en 1996.

**L'indépendance du périphérique.** Une représentation intermédiaire, et des
pilotes interchangeables en bout de chaîne.

**La composition par petits langages.** Un langage par domaine, enchaînés par
tube, chacun ne sachant rien des autres.

**Un langage de macros programmable.** Variables, conditionnelles, boucles,
procédures à arguments. L'auteur peut construire ses propres abstractions.

**La description par contraintes.** Avec `pic`, on écrit « une flèche depuis
la droite de cette boîte vers le haut de ce cercle », et non deux paires de
coordonnées. Le programme résout la géométrie.

Aucun de ces six points n'était acquis à l'époque. Les six sont aujourd'hui
des évidences, et chacun a été réinventé au moins une fois sous un autre nom.
C'est le sens précis du mot avant-gardiste : non pas « ancien et honorable »,
mais « a eu raison avant tout le monde, et pour les bonnes raisons ».

---

## 10.3 Les commandes de base

Assez d'histoire. Voici le minimum opérationnel.

### Vérifier l'installation

La plupart des distributions installent un groff minimal, parce que les pages
de manuel en dépendent. Ce minimum ne suffit pas pour produire des PDF. Sur
une famille Red Hat ou Fedora :

```bash
dnf install groff          # paquet complet, au-delà du socle man
dnf install groff-doc      # toute la documentation sur le système
dnf install groff-perl     # dont gropdf, le pilote de sortie PDF
dnf install perl-IO-Zlib   # compression utilisée par gropdf
```

Sur Debian et dérivées, `groff` et `groff-base` jouent les mêmes rôles : `apt
install groff` apporte les pilotes et les paquets de macros que `groff-base`
n'a pas.

La vérification utile n'est pas `groff --version`, qui réussit presque
toujours, mais la disponibilité du périphérique de sortie et du paquet de
macros voulus :

```bash
ls /usr/share/groff/*/font/            # devps, devpdf, devutf8…
ls /usr/share/groff/*/tmac/ | grep -E 'mom|^s\.tmac'
```

Si `devpdf` manque, `groff -Tpdf` échoue avec `cannot load 'DESC' description
file for device 'pdf'`. Si `mom.tmac` manque, `-mom` échoue. Ces deux fichiers
arrivent avec le paquet complet, pas avec le socle.

### La forme canonique de l'appel

```bash
groff [préprocesseurs] -m<paquet> -T<périphérique> source > sortie
```

Trois décisions, et c'est tout : quels préprocesseurs, quel paquet de macros,
quel périphérique de sortie.

Les cas les plus courants :

```bash
# Un document -ms vers PDF
groff -ms rapport.ms -Tpdf > rapport.pdf

# Le même, avec tableaux et formules
groff -t -e -ms rapport.ms -Tpdf > rapport.pdf

# Un document -mom vers PDF
groff -mom livre.mom -Tpdf > livre.pdf

# Prévisualisation dans le terminal, sans quitter le clavier
groff -ms -Tutf8 rapport.ms | less

# Une page de manuel vers le terminal
groff -man -Tutf8 ma-commande.1 | less
```

groff écrit sur la sortie standard. Sans redirection, il déverse du PostScript
ou du PDF binaire dans votre terminal, ce qui n'est jamais ce qu'on voulait.

### Les options qu'on utilise vraiment

| Option | Rôle |
|---|---|
| `-T<dev>` | périphérique : `pdf`, `ps`, `utf8`, `ascii`, `html`, `latin1` |
| `-m<nom>` | charge le paquet de macros `nom.tmac` |
| `-M <rép>` | ajoute un répertoire à la recherche des macros |
| `-t` | passe la source par `tbl` |
| `-e` | passe la source par `eqn` |
| `-p` | passe la source par `pic` |
| `-R` | passe la source par `refer` |
| `-k` | passe la source par `preconv` (UTF-8) |
| `-K<enc>` | idem, en imposant l'encodage d'entrée |
| `-s` | passe la source par `soelim` |
| `-Z` | arrête avant le pilote de sortie, montre le flux intermédiaire |
| `-ww` | active tous les avertissements |
| `-b` | affiche une trace à la première erreur |

Les options `-t -e -p -R -k -s` ne font rien d'autre que monter le tube à
votre place. `groff -t -e -ms f.ms` et `tbl f.ms | eqn | groff -ms` produisent
le même résultat. La forme explicite en tube reste utile quand on veut
inspecter un étage, ou intercaler un programme que groff ne connaît pas.

### L'ordre des préprocesseurs, et pourquoi il compte

Les préprocesseurs ne commutent pas. L'ordre correct est :

```
soelim → preconv → refer → pic → tbl → eqn → groff
```

`soelim` en premier parce qu'il *aplatit* les inclusions : il remplace chaque
ligne `.so fichier` par le contenu du fichier, récursivement. Tout ce qui suit
voit donc un flux unique.

C'est exactement la raison de l'ordre retenu pour ce livre, et elle mérite une
explication détaillée parce que le symptôme est déroutant. Le fichier maître
`main.mom` ne contient presque pas de texte : il contient des `.so` vers les
chapitres. Si on appelle `groff -Kutf8 main.mom`, la conversion d'encodage
s'applique à `main.mom`, puis groff résout les `.so` lui-même, *après* la
conversion. Les chapitres arrivent donc avec leurs octets UTF-8 bruts, et
chaque caractère accentué devient deux caractères : `é`, codé `0xC3 0xA9`,
s'affiche `Ã©`.

Le remède est d'aplatir d'abord, de convertir ensuite :

```bash
soelim main.mom | preconv -e utf8 | groff -M . -mom -Tpdf > document.pdf
```

Trois programmes, trois responsabilités disjointes. `soelim` résout les
inclusions et ne sait rien de l'encodage. `preconv` convertit l'encodage et ne
sait rien de la mise en page. `groff` reçoit un flux plat et converti, et ne
sait pas d'où vient le texte. Chaque étage ignore les deux autres, et c'est
pour cela que la chaîne est réparable.

On peut observer l'effet d'encodage de ses propres yeux, sans construire de
document complet. Voici un tableau avec un accent :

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

Le premier appel ne proteste pas. Il affiche `RÃ´le` et `schÃ©mas` : chaque
octet du couple UTF-8 a été pris pour un caractère, et le périphérique `utf8`
sait les redessiner un par un. Le second produit le tableau correct. Un seul
caractère d'option sépare les deux, et seul le résultat le dit.

Le même oubli sur un périphérique sans accents, `-Tascii`, se présente
autrement : `troff` avertit, `warning: character with input code 195 not
defined`, et le tableau s'affiche avec des trous, `Rle` et `schmas`. Ajouter
`-k` n'y change rien d'autre que le message, qui devient `warning: special
character '^o' not defined` — la conversion a bien eu lieu, c'est la police
du périphérique qui n'a pas le caractère. Un avertissement d'encodage se lit
donc à deux niveaux : l'entrée a-t-elle été convertie, et la sortie
sait-elle représenter le résultat.

### Lire le journal

La sortie d'erreur de groff est le seul endroit où le programme vous parle.
Elle doit aller dans un fichier, et ce fichier doit être lu :

```bash
groff -ww -mom livre.mom -Tpdf > livre.pdf 2>groff.log
grep -vE '^$' groff.log | head -40
```

Les messages prennent la forme `troff:fichier:ligne: warning: …`, ce qui les
rend exploitables par n'importe quel outil habitué aux erreurs de compilation
— y compris la liste de corrections d'un éditeur. Les plus fréquents, et leur
sens :

| Message | Cause habituelle |
|---|---|
| `cannot break line` | mot ou bloc plus large que la longueur de ligne |
| `can't find special character` | caractère absent de la police du périphérique |
| `no font mounted at position N` | `.ft N` au-delà des quatre positions par défaut |
| `macro 'X' not defined` | paquet de macros oublié, ou faute de frappe ; n'apparaît qu'avec `-ww` |
| `cannot select font 'X'` | nom de police inconnu du périphérique |
| `warning: table wider than line width` | tableau à réduire, ou `.ll` à élargir |

Un avertissement non traité se paye plus tard, et toujours au plus mauvais
moment : une figure décalée de trois pages, une note de bas de page disparue.
La règle de travail est de compiler après chaque section écrite et de ramener
le journal à zéro ligne.

### Une boucle de travail

groff compile un livre entier en une fraction de seconde, ce qui autorise une
boucle beaucoup plus serrée que les chaînes d'édition modernes. Les trois
formes utiles :

```bash
# Recompilation à chaque sauvegarde, avec entr
ls *.mom chapitres/*/*.mom | entr -c make

# Même chose avec make, cible watch du projet
make watch

# Depuis vim, à l'enregistrement
au BufWritePost *.mom !make
```

Associées à un lecteur de PDF qui recharge le fichier quand il change —
`zathura` le fait, `evince` aussi — ces trois lignes donnent un aperçu qui se
met à jour pendant qu'on écrit, sans aucun composant graphique dans la chaîne.

---

## 10.4 Trois niveaux de syntaxe

Le plus gros obstacle à la lecture d'une source groff n'est pas la quantité de
commandes : c'est qu'il y en a de trois sortes, qui se ressemblent et qui ne
sont pas du même niveau d'abstraction. Les distinguer est ce qui fait passer
de « je recopie des exemples » à « je lis une source ».

### Niveau 1 — les requêtes, primitives du formateur

Une *requête* est une instruction native de troff. Elle est en minuscules,
historiquement sur deux caractères, et elle doit se trouver en colonne 1,
introduite par un point.

```
.br             rupture de ligne : vide le tampon courant
.sp 2v          deux interlignes de blanc vertical
.in +4n         retrait gauche, relatif à la valeur courante
.ll 65n         longueur de ligne
.ad l           alignement à gauche
.ad b           justification des deux côtés
.na             pas de justification
.nf             arrêt du remplissage : les lignes sortent telles quelles
.fi             reprise du remplissage
.ft B           police
.ps 11          corps en points
.vs 15p         interligne
.bp             nouvelle page
```

Les unités sont explicites et nombreuses : `i` pouce, `c` centimètre, `p`
point, `m` cadratin, `n` demi-cadratin, `v` interligne courant, `u` unité de
base du périphérique. Les valeurs relatives — `+4n`, `-2v` — s'appliquent à
l'état courant. C'est un assembleur de mise en page, et c'est très exactement
ainsi qu'il faut le voir.

Variante utile : un apostrophe à la place du point, `'br`, donne une requête
*non interruptive*. La différence porte sur le tampon de ligne en cours, et
sert dans l'écriture des macros.

Un document complet n'utilisant que des requêtes, pour fixer les idées :

```
.ll 6i
.ad b
.ps 11
.vs 15p
.sp 1i
.ce
.ft B
Un titre centré
.ft R
.sp
Et un paragraphe que groff remplit et justifie tout seul, parce
qu'on est en mode remplissage et qu'on lui a donné une longueur
de ligne.
```

Ce fichier se compile sans paquet de macros :

```bash
groff -Tutf8 minimal.tr | less
```

Tout le reste de groff est construit là-dessus.

### Niveau 2 — les macros, vocabulaire du document

Une *macro* s'appelle exactement comme une requête : un point en colonne 1, un
nom, des arguments. La différence n'est pas syntaxique, elle est d'origine :
la macro est définie quelque part en groff, par un paquet ou par vous, alors
que la requête est câblée dans le programme.

```
.SH "Introduction"          titre de section, paquet -man
.PP                         nouveau paragraphe, -ms et -man
.B "mot"                    gras, -man
.IP \[bu] 2                 élément de liste à puce, -man
.HEADING 1 "Chapitre"       titre de niveau 1, -mom
.FOOTNOTE                   ouverture d'une note de bas de page, -mom
```

La convention veut les macros en majuscules et les primitives en minuscules.
C'est une convention, pas une règle : groff distingue la casse, et `.PP`,
`.pp` et `.Pp` sont trois macros différentes, qui peuvent coexister. Rien
n'empêche de définir `.sp` et de masquer la requête — c'est d'ailleurs un
piège réel, et la section *Écrire ses propres macros* y revient.

Appeler une macro de paquet sans charger le paquet produit `macro 'PP' not
defined`, et le texte continue comme si rien n'était demandé. C'est l'erreur
de débutant la plus fréquente, et elle ne casse rien : elle produit
silencieusement un document sans structure.

### Niveau 3 — les séquences d'échappement, flux inline

Une *séquence d'échappement* commence par `\` et se place *dans* le texte, à
n'importe quel endroit d'une ligne. Elle agit sans rompre le flux.

```
\fBgras\fR                  changement de police, forme courte
\f[BI]gras italique\f[]     forme longue, retour à la police précédente
\[mu]                       caractère nommé : ×
\[bu]                       puce
\(em                        tiret cadratin
\~                          espace insécable, ajustable à la justification
\ (antislash espace)        espace insécable, non ajustable
\^                          espace fine insécable (1/12 de cadratin)
\|                          espace insécable (1/6 de cadratin)
\n[.ll]                     valeur d'un registre numérique
\*[VERSION]                 valeur d'une chaîne
\w'texte'                   largeur du texte, en unités
\h'2n'  \v'-1v'             déplacement horizontal, vertical
\D'l 2i 0'                  dessin
\"                          commentaire jusqu'à la fin de la ligne
\%                          point de césure autorisé
\&                          caractère nul : empêche l'interprétation
```

Le `\&` mérite une mention à part, parce qu'il résout un problème qu'on
rencontre tôt. Une ligne de texte qui commence par un point est interprétée
comme une requête. Pour écrire un texte débutant réellement par un point, on
le préfixe par le caractère nul :

```
\&... et la suite de la phrase.
```

### La règle qui organise tout

Une seule phrase à retenir :

> Un point en colonne 1 commande la *structure* ; un antislash dans le texte
> commande le *flux*.

Les requêtes et les macros agissent entre les lignes : elles décident des
blocs, des blancs, des ruptures, des pages. Les échappements agissent à
l'intérieur d'une ligne : ils décident des caractères, des polices locales,
des largeurs, des déplacements.

Corollaire pratique, qui épargne beaucoup de temps : si vous voulez changer
quelque chose *au milieu d'une phrase*, cherchez un échappement. Si vous
voulez changer quelque chose *entre deux paragraphes*, cherchez une requête ou
une macro. Se tromper de niveau donne des résultats incompréhensibles — un
`.sp` au milieu d'une phrase rompt la ligne et ouvre un blanc au beau milieu
du paragraphe.

### Les registres, mémoire de la machine

Deux sortes de variables, deux syntaxes.

Les *registres numériques* se posent avec `.nr` et se lisent avec `\n[nom]` :

```
.nr CHAPITRE 4
.nr CHAPITRE +1              incrémentation relative
Chapitre \n[CHAPITRE].
```

Les *chaînes* se posent avec `.ds`, s'allongent avec `.as`, et se lisent avec
`\*[nom]` :

```
.ds TITRE La ligne de commande
.as TITRE " et le terminal sous Linux
\*[TITRE]
```

Une requête, `.af`, change le format d'affichage d'un registre : `.af CHAPITRE
i` l'affiche en chiffres romains minuscules, `A` en lettres majuscules. C'est
ainsi que les paquets numérotent les pages liminaires en romain.

groff expose aussi, en lecture seule, des dizaines de registres décrivant son
propre état : `\n[.ll]` la longueur de ligne, `\n[nl]` la position verticale
courante, `\n[%]` le numéro de page. Ce sont eux qui permettent à une macro de
prendre des décisions, et la section
*Sous le capot : la machine à mettre en page* leur est consacrée.

---

## 10.5 Les paquets de macros

Personne n'écrit un livre en requêtes. Le niveau 1 est un assembleur, et on
travaille au niveau 2 : un *paquet de macros* fournit le vocabulaire du
document — titre, paragraphe, liste, note, figure — et se charge de la mise en
page.

Un paquet de macros est un simple fichier de code groff, nommé `nom.tmac`,
rangé dans `/usr/share/groff/<version>/tmac/`. L'option `-mnom` le charge.
Rien de plus : il n'y a aucune différence de nature entre un paquet livré avec
groff et celui que vous écrirez à la section *Écrire ses propres macros*.

### Les cinq paquets qu'on rencontre

**`-man`** et **`-mdoc`** servent aux pages de manuel, et à rien d'autre.
`-man` est l'ancien, orienté présentation : `.TH`, `.SH`, `.B`, `.IP`. `-mdoc`
vient de BSD et est sémantique : on y déclare `.Fl` pour une option, `.Ar`
pour un argument, `.Fn` pour une fonction. `-mdoc` est meilleur, mais `-man`
est partout. Ni l'un ni l'autre n'a de notion de chapitre, de table des
matières ou de note de bas de page : ce ne sont pas des paquets de livre.

**`-ms`** est le paquet classique de document long. Il date des Bell Labs, il
est documenté par `man groff_ms`, il est solide, il est stable depuis
cinquante ans. Son vocabulaire est court et mnémotechnique :

```
.TL             titre du document
.AU             auteur
.AI             affiliation
.AB / .AE       résumé, début et fin
.NH 1           titre numéroté, niveau 1
.SH             titre non numéroté
.PP             paragraphe avec alinéa
.LP             paragraphe sans alinéa
.IP "1." 4      paragraphe en retrait, avec étiquette
.QP             citation
.B / .I / .R    gras, italique, romain
.FS / .FE       note de bas de page, début et fin
.KS / .KE       bloc insécable
.KF / .KE       bloc flottant
.B1 / .B2       encadré
.XS / .XA / .XE entrées de table des matières
.TC             impression de la table des matières
.PSPIC          inclusion d'une image EPS
.1C / .2C       une colonne, deux colonnes
```

Un document `-ms` complet et crédible tient en quinze lignes :

```
.TL
Rapport d'avancement
.AU
Renaud de Villemeur
.AB
Résumé en deux phrases, composé en bloc étroit sous le titre.
.AE
.NH 1
Contexte
.PP
Premier paragraphe, avec alinéa automatique. La césure et la
justification sont assurées par le paquet.
.NH 2
Détail
.PP
Un deuxième paragraphe, dans une sous-section numérotée 1.1.
```

```bash
groff -ms rapport.ms -Tpdf > rapport.pdf
```

Le reproche qu'on peut faire à `-ms` n'est pas technique, il est ergonomique :
son interface a cinquante ans. Les noms font deux lettres, les réglages
passent par des registres aux noms cryptiques — `PS` pour le corps, `VS` pour
l'interligne, `LL` pour la longueur de ligne, `FM` pour la marge basse — et il
faut les poser *avant* le premier appel de macro, sans quoi ils sont ignorés.

**`-mm`** est l'autre paquet AT&T, orienté mémorandum d'entreprise. Il est
plus riche que `-ms` sur les listes et la numérotation. Sa documentation GNU
est lacunaire, sa communauté est inexistante, et ses exemples en circulation
sont rares. Il n'y a pas de raison de le choisir aujourd'hui pour un nouveau
projet.

**`-me`** est le paquet de Berkeley, contemporain de `-ms`. Le fichier
`centered.me` du répertoire de notes en donne un échantillon minuscule et
parlant :

```
.(c
.b hello
.i world!
.)c
```

Les noms de macros `-me` empruntent à la ponctuation — `.(c` ouvre un bloc
centré, `.)c` le ferme —, ce qui est élégant et illisible. Même verdict que
pour `-mm` : intéressant historiquement, pas un choix de projet.

**`-mom`** est le paquet moderne, écrit par Peter Schaffter à partir de 1999
et livré avec groff depuis. C'est celui retenu pour ce livre, et la
recommandation par défaut pour tout nouveau document long.

### Pourquoi `-mom`

Le premier argument est le vocabulaire. Les macros portent leur sens en langue
naturelle, et les réglages sont des macros et non des registres à initialiser
au bon moment :

```
.PRINTSTYLE TYPESET
.PAPER A4
.FAMILY   T
.PT_SIZE  11
.LS       15
.L_MARGIN 2.5c
.JUSTIFY

.TITLE    "La ligne de commande et le terminal sous Linux"
.AUTHOR   "Renaud de Villemeur"
.START

.HEADING 1 "Groff"
.PP
Du texte.
.FOOTNOTE
Une note de bas de page, qui se place et se numérote seule.
.FOOTNOTE OFF
```

Le deuxième argument est la couverture fonctionnelle. `-mom` fournit en
standard ce qu'il faut construire à la main avec `-ms` : table des matières
avec liens PDF cliquables, notes de fin, index, colonnes, lettrines, encadrés,
numérotation des lignes, listes imbriquées, en-têtes et pieds de page
paramétrables, césure par langue.

Le troisième argument, qui en pratique décide, est la documentation. `-mom`
est accompagné d'un manuel HTML complet et d'un PDF de plusieurs centaines de
pages, tous deux rédigés par son auteur, avec des exemples qui compilent. Pour
un paquet de macros groff, c'est une singularité.

Une distinction de `-mom` mérite d'être connue dès le début, parce qu'elle
gouverne tout le reste : `.PRINTSTYLE`. En `TYPESET`, `-mom` compose pour
l'impression — polices proportionnelles, justification, corps variables. En
`TYPEWRITE`, il compose en chasse fixe, à double interligne, comme un
manuscrit dactylographié. La même source produit les deux. C'est la séparation
du contenu et du rendu, visible en une macro.

### La réalité : `-mom` a aussi ses angles

Honnêteté oblige, et le fichier `main.mom` de ce livre en porte la trace sous
forme de commentaires. Deux exemples réels.

La macro `.DATE` n'est pas utilisable avec `DOCTYPE DEFAULT` dans `-mom`
1.23.0 : elle est conçue pour `DOCTYPE LETTER`, et son appel ouvre la
diversion `LETTERHEAD1` sans la refermer — ce qui avale tout le document. Le
symptôme est un PDF vide, sans message d'erreur. Le contournement retenu dans
le projet est d'omettre la date de l'en-tête et de l'écrire à la main dans
l'avant-propos.

Une page de titre séparée demande `DOCTYPE CHAPTER` ou `NAMED`, ce qui impose
de restructurer chaque fichier de chapitre. Le compromis retenu est l'en-tête
automatique en haut de la première page.

Ces deux décisions sont documentées en commentaire dans la source, à l'endroit
exact où elles s'appliquent. C'est une méthode, et elle vaut au-delà de
groff : quand un outil impose un compromis, le commentaire va là où quelqu'un
se posera la question, pas dans un fichier de notes séparé.

### Dessous : `-ms` est du groff ordinaire

Le meilleur moyen de comprendre un paquet est de le lire. Les sources sont
là :

```bash
ls /usr/share/groff/1.23.0/tmac/
less /usr/share/groff/1.23.0/tmac/s.tmac       # -ms,  2 177 lignes
less /usr/share/groff/1.23.0/tmac/om.tmac      # -mom, 24 571 lignes
```

Attention au nom : `mom.tmac` n'est qu'un talon de trois lignes, qui charge
`om.tmac` d'un `.do mso`. C'est ce dernier, 24 571 lignes, qui contient le
paquet. `s.tmac` fait 2 177 lignes de groff lisible, abondamment commenté, et
c'est le meilleur cours de programmation groff disponible. On y
découvre les conventions de nommage internes du paquet : le préfixe `@` pour
les macros privées — `@NH`, `@AU`, `@error` — et des espaces de noms en
suffixe pour les registres, `nh*hl` pour le niveau de titre courant,
`pg@bottom` pour la trappe de bas de page, `fn@div` pour la diversion des
notes, `kp@div!0` pour la file des flottants.

Ces conventions ne sont pas décoratives. Elles compensent une propriété du
langage qu'il faut maintenant aborder de front : en groff, il n'y a pas de
portée locale.

---

## 10.6 Écrire ses propres macros

C'est ici que se joue la « logique de création d'un document personnalisé ».
L'idée directrice est simple à énoncer et exigeante à tenir : **on n'écrit pas
de mise en page dans le texte**. On écrit des macros qui nomment des
intentions, on les rassemble dans un fichier de style, et le texte n'appelle
plus que ces noms.

### Définir une macro

```
.de NOM
.   requêtes et texte
.   autant de lignes qu'on veut
..
```

`.de` ouvre la définition, `..` seul sur sa ligne la ferme. Une variante,
`.de1`, définit la macro en mode « compatibilité désactivée », ce qui est
préférable pour du code neuf.

Les arguments sont positionnels, et c'est le premier point de vigilance :

```
\$1 … \$9       arguments 1 à 9
\$[10]          argument 10 et au-delà
\$*             tous les arguments, séparés par des espaces
\$@             tous les arguments, chacun entre guillemets
\$#             nombre d'arguments reçus
\$0             nom sous lequel la macro a été appelée
```

Attention : dans un corps de macro, ces séquences s'écrivent avec un antislash
**doublé** — `\\$1` et non `\$1`. La raison fait l'objet du paragraphe
suivant, et elle n'est pas facultative.

Un argument contenant des espaces doit être passé entre guillemets à l'appel :
`.TITRE "Un titre long"`. Sans guillemets, `Un`, `titre` et `long` sont trois
arguments.

### Le piège du doublement de l'antislash

Dans un corps de macro, il faut écrire `\\$1` et non `\$1`, `\\n[reg]` et non
`\n[reg]`. La raison est que le corps est lu une première fois à la définition
et une seconde à l'appel. Un `\` simple est consommé au moment de la
définition ; le doubler le fait survivre jusqu'à l'appel.

Ce n'est pas une subtilité théorique. Voici l'erreur, et son effet mesuré. Une
macro d'encadré qui sauvegarde la géométrie avant de la modifier, écrite avec
un seul antislash :

```
.ll 60n
.de ENCADRE
.br
.nr enc*in \n[.i]
.nr enc*ll \n[.l]
.in +4n
.ll -4n
..
.de ENCADRE_FIN
.br
.in \n[enc*in]u
.ll \n[enc*ll]u
..
```

À la compilation, le texte qui suit `.ENCADRE_FIN` sort en colonne d'un mot
par ligne, précédé d'une avalanche de `warning: cannot break line`.
L'explication est mécanique : `\n[.l]` a été évalué au moment de la
*définition* de la macro, pas à son appel. Le registre `enc*ll` contient donc
une valeur sans rapport, et la restauration ramène la longueur de ligne à
presque zéro.

La correction est de doubler les antislashs, et rien d'autre :

```
.de ENCADRE
.br
.nr enc*in \\n[.i]
.nr enc*ll \\n[.l]
.in +4n
.ll -4n
.sp 0.5v
..
.de ENCADRE_FIN
.br
.sp 0.5v
.in \\n[enc*in]u
.ll \\n[enc*ll]u
..
```

Le rendu redevient celui attendu : un bloc en retrait des deux côtés, puis un
retour à la pleine largeur.

Règle de travail : dans un corps de macro, tout `\` qui doit agir *à l'appel*
se double. La seule exception courante est le commentaire `\"`, qu'on veut
voir disparaître dès la définition.

### Il n'y a pas de portée locale

Registres, chaînes et macros sont **globaux**. Une macro qui modifie `\n[.in]`
sans le restaurer casse la mise en page de tout ce qui suit. Une macro qui
pose un registre nommé `i` écrase celui du voisin.

Deux idiomes compensent cette absence, et il faut les appliquer
systématiquement.

**Sauvegarde et restauration explicites**, comme dans `ENCADRE` ci-dessus : on
lit l'état dans un registre à soi, on modifie, et la macro de fermeture
restaure.

**Préfixage des noms**. Tout registre interne porte un préfixe qui identifie
son propriétaire, avec un séparateur que personne n'utilise dans un nom
public : `enc*in`, `nh*hl`, `pg@bottom`. Les caractères `*`, `@` et `:` sont
les séparateurs traditionnels, parce qu'ils ne gênent pas l'analyseur et
qu'ils signalent au lecteur « ceci est privé ».

Corollaire à ne pas oublier : ne définissez jamais une macro portant le nom
d'une requête que les outils eux-mêmes envoient. Définir `.sp`, `.ft` ou `.ll`
masque la primitive. Le document continue de compiler, et la mise en page
devient inexplicable.

### Contrôle de flux

```
.if condition action                     exécution conditionnelle
.ie condition action                     si-alors…
.el action                               …sinon
.if cond \{\                             bloc multi-lignes
.   plusieurs lignes
.\}
.while condition \{\                     boucle
.   corps
.\}
```

Les conditions prennent plusieurs formes, et les plus utiles sont :

| Forme | Vrai si |
|---|---|
| `\\n[X]>10` | comparaison numérique |
| `'\\$1'FIN'` | l'argument 1 vaut exactement `FIN` |
| `n` | sortie en mode terminal (nroff) |
| `t` | sortie en mode composition (troff) |
| `d MACRO` | la macro est définie |
| `r REG` | le registre existe |
| `!cond` | négation |

Le couple `n` / `t` est la forme la plus ancienne de rendu conditionnel : la
même source peut choisir un soulignement pour le terminal et un italique pour
l'impression.

### Le patron en deux temps : ouverture et fermeture

Un bloc qui a un début et une fin se fait avec deux macros, ou avec une seule
qui regarde son premier argument. La seconde solution est celle du fichier de
style de ce livre :

```
.de BLOC_CODE
.if '\\$1'END' \{\
.  fi
.  in 0
.  fam T
.  ps 11
.  vs 15p
.  sp 6p
.\}
.if !'\\$1'END' \{\
.  sp 6p
.  in 0.8c
.  fam C
.  ps 9
.  vs 11p
.  nf
.\}
..
```

Ce qui donne, à l'usage :

```
.BLOC_CODE
for f in *.mom; do
    soelim "$f" | preconv -e utf8
done
.BLOC_CODE END
```

Même macro, deux comportements, choisis sur la valeur d'un argument. La
version ouvrante pose la chasse fixe, le corps 9 points, l'interligne 11
points, le retrait de 8 millimètres et coupe le remplissage. La version
fermante remet les valeurs du corps de texte. Elle les remet *en dur*, et non
par sauvegarde, parce qu'un bloc de code ne s'imbrique jamais dans ce livre :
c'est un choix, et il est consigné.

### Le fichier de style du livre, en entier

Le projet définit six macros. Les voici, telles qu'elles sont dans
`style.mom`, parce qu'elles forment un exemple complet et petit de ce que «
personnaliser un document » veut dire.

Deux macros inline, qui ne font qu'envelopper du texte dans une police :

```
.de CMD
\f[CB]\\$1\f[]
..
.de TERM
\f[BI]\\$1\f[]
..
```

`.CMD ls` compose `ls` en chasse fixe gras. `.TERM groff` compose le terme en
gras italique, pour sa première apparition. L'astuce de rendu « inline » est
que ces macros ne contiennent aucune rupture : en mode remplissage, les sauts
de ligne autour de l'appel deviennent des espaces, et le résultat se coule
dans la phrase.

```
La commande
.CMD soelim
aplatit les inclusions.
```

Une troisième dans le même esprit, avec de la décoration :

```
.de TOUCHE
[\f[CB]\\$1\f[]]
..
```

`.TOUCHE Ctrl-C` donne `[Ctrl-C]`. Les crochets sont dans la macro, pas dans
le texte : si on décide plus tard de dessiner une vraie touche de clavier, un
seul endroit change.

Deux macros de bloc, `BLOC_CODE` vue plus haut et `NOTE`, sur le même patron
mais en jouant sur la longueur de ligne et le retrait des deux côtés :

```
.de NOTE
.if '\\$1'END' \{\
.  br
.  ll +1.2c
.  in -1.2c
.  ft R
.  sp 8p
.\}
.if !'\\$1'END' \{\
.  br
.  sp 8p
.  in +1.2c
.  ll -1.2c
.  ft I
.\}
..
```

Ici les modifications sont *relatives* — `.in +1.2c` puis `.in -1.2c` —, ce
qui est la manière la plus sûre de revenir à l'état initial sans registre de
sauvegarde, à condition que les deux appels soient toujours appariés.

Et la sixième, la plus instructive, parce qu'elle fait un vrai calcul :

```
.de ILLUSTRATION
.\" $1=chemin  $2=légende  $3=largeur_mm
.nr mom*illus*w (\\$3*2835/1000)
.sp 8p
.PDFPIC -C -W \\n[mom*illus*w]p \\$1
.if !'\\$2'' \{\
.  br
.  sp 4p
.  ce 1
.  ft I
.  ps 9
\\$2
.  ps 11
.  ft R
.\}
.sp 8p
..
```

Trois choses à y voir.

D'abord la conversion d'unité. L'auteur veut écrire une largeur en
millimètres, parce que c'est ce qu'on a en tête quand on place une figure dans
une page A4. `.PDFPIC` veut des points. Le facteur est 2,835 point par
millimètre, et comme l'arithmétique de groff est entière, on écrit
`(\\$3*2835/1000)` — multiplication d'abord, division ensuite, pour ne pas
perdre les décimales en route. L'ordre des opérations est ici une décision
technique, pas un détail de style.

Ensuite l'argument optionnel. `.if !'\\$2''` se lit « si l'argument 2 n'est
pas la chaîne vide ». La légende est donc facultative : `.ILLUSTRATION fig.pdf
"" 120` place l'image sans texte dessous.

Enfin l'interface. L'appel ressemble à ceci :

```
.ILLUSTRATION chapitres/04-groff/assets/pipeline.pdf "Pipeline de compilation" 150
```

Un chemin, une légende, une largeur. Aucune mention de police, de centrage,
d'espacement ou de taille de légende. Si la maquette change — légende en 8
points au lieu de 9, image alignée à gauche au lieu d'être centrée —, on
modifie une macro et les cent illustrations du livre suivent.

### Ce que cela donne comme méthode

La démarche se résume en quatre points, et elle n'est pas propre à groff.

**Un, nommer les intentions, pas les apparences.** La macro s'appelle `TERM`
parce que le texte veut dire « ceci est un terme technique introduit », et pas
`GRAS_ITALIQUE`. Si le rendu change, le nom reste juste.

**Deux, un seul endroit par décision.** Le corps du texte ne contient aucun
`\f[CB]`, aucun `.ps 9`, aucun `.in 0.8c`. Ces valeurs sont dans `style.mom`,
et nulle part ailleurs.

**Trois, consigner les compromis à l'endroit où ils s'appliquent.** Le fichier
de style du livre documente en commentaire que le filet vertical à gauche des
blocs de code n'est pas implémenté, parce qu'il demanderait des primitives
PostScript embarquées ou une compilation en deux passes pour connaître la
hauteur du bloc à l'avance — et que l'alternative retenue est le retrait plus
la chasse fixe. La question se reposera, et la réponse est déjà là.

**Quatre, préfixer tout ce qui est privé.** `mom*illus*w` ne risque pas
d'entrer en collision avec un registre de `-mom` ni avec un autre des nôtres.

Les paquets livrés avec groff appliquent exactement ces quatre règles, à une
autre échelle. `s.tmac` est le même code que `style.mom`, en plus long.

---

## Note de production

Tous les exemples de ce chapitre ont été exécutés avec groff 1.23.0 installé
dans le conteneur de rédaction, pilote `gropdf` compris, ainsi que `soelim`,
`preconv`, `tbl`, `pic`, `eqn`, `refer` et `chem`. Les numéros de version et
les sorties citées sont donc ceux de cette installation.

Le chapitre n'a aucune illustration et n'en demande pas : ses figures sont
les blocs de code eux-mêmes. Les quatre figures de la partie sont listées
dans la note de production du chapitre *La machine à mettre en page*.

L'arbre de la section *La mise en abyme* décrit l'état réel du dépôt, où les
chapitres sont des brouillons Markdown sous `chapitres/`. La conversion en
`.mom` — un `index.mom` par répertoire, appelé par `.so` depuis `main.mom` —
est une étape de production à venir, décidée après la relecture du texte. La
macro `.PARTIE` de `style.mom` et les lignes `.so` de `main.mom` restent donc
à écrire, et l'arbre est à revérifier à ce moment-là.
