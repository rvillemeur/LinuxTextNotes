# Chapitre 4 — Groff, ou la mise en page comme flux de texte

> Brouillon de rédaction. Ce fichier est la source de travail du chapitre ;
> la conversion vers `index.mom` (groff `-mom`) viendra ensuite.

Les trois chapitres précédents décrivaient des outils qui manipulent du texte.
bash ordonnance des commandes qui lisent et écrivent des lignes. Les utilitaires
en ligne de commande découpent, filtrent et recomposent ces lignes. Le terminal
affiche le résultat, caractère par caractère, sur une grille. À chaque étage, la
même matière : des octets, organisés en lignes, lisibles par un humain comme par
un programme.

Ce chapitre pose la question qui conclut naturellement cette progression.
Jusqu'où peut-on aller avec cette matière-là ? Si tout ce dont on dispose est du
texte et des programmes qui le transforment, est-on condamné à produire des
listings et des pages d'aide, ou peut-on produire un livre — avec une table des
matières, des notes de bas de page, des figures numérotées, des formules
mathématiques, une typographie correcte et un PDF qui se laisse imprimer ?

La réponse est oui, et elle a plus de cinquante ans. Elle s'appelle *troff*, elle
est née aux Bell Labs au début des années soixante-dix, sa réimplémentation
libre s'appelle *groff*, et elle est installée sur la machine que vous utilisez
en ce moment : c'est elle qui met en forme les pages de manuel. Le présent livre
est composé avec elle. Ce chapitre est donc à la fois une description d'outil et
une description de sa propre fabrication.

Trois raisons de lui consacrer la dernière partie du livre, et non une annexe.

La première est démonstrative. groff est la preuve, par l'exemple, qu'une chaîne
d'outils en mode texte atteint un niveau de mise en page professionnel. Pas « un
niveau acceptable pour de la documentation technique » : un niveau de livre
imprimé, avec un contrôle du blanc, de la césure, des veuves et orphelines, des
flottants, des colonnes et des polices qu'un traitement de texte graphique
n'offre pas toujours.

La deuxième est historique. Beaucoup de ce qui paraît moderne dans les chaînes
de publication actuelles était déjà là en 1976 : la séparation stricte entre le
contenu et son rendu, l'indépendance vis-à-vis du périphérique de sortie, la
composition par petits langages spécialisés enchaînés en tube, le format source
en texte brut versionnable. Ces idées n'étaient pas évidentes à l'époque. Elles
étaient avant-gardistes, et elles ont été redécouvertes plusieurs fois depuis,
chaque fois sous un nom neuf.

La troisième est architecturale, et c'est celle qui donne son plan au chapitre.
groff n'est pas seulement un formateur : c'est une petite machine, avec des
registres, un flux, des tampons nommés, des interruptions de position et des
procédures. Comprendre comment elle fonctionne, c'est comprendre pourquoi la
mise en page automatique est un problème difficile — et pourquoi la solution
retenue en 1971 tient encore.

Le plan suit ces trois raisons. On commence par ce que groff produit aujourd'hui,
pour établir la thèse. On remonte ensuite la généalogie, de RUNOFF à groff 1.23,
pour montrer où étaient les ruptures. On passe aux commandes de base, c'est-à-dire
au minimum qu'il faut taper pour obtenir un PDF. On décortique alors les trois
niveaux de syntaxe du langage, puis les paquets de macros qui le rendent
utilisable, puis l'écriture de ses propres macros — ce qui est exactement la
« logique de création d'un document personnalisé ». On ouvre ensuite le capot sur
la machinerie interne, parce que c'est là que l'architecture se voit. On enchaîne
sur les préprocesseurs, qui sont la même idée que les tubes du chapitre 1
appliquée à la typographie. Et on termine en remettant groff dans sa chaîne
d'outils réelle — `make`, `m4`, `git`, les convertisseurs d'images — puis dans le
paysage de 2026, face à TeX, Typst et Quarkdown.

---

## 4.1 Ce que le texte sait faire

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

Le livre que vous lisez est composé avec groff, paquet de macros `-mom`, sortie
PDF. Sa source est une arborescence de fichiers texte :

```
main.mom                  ← fichier maître : métadonnées, appels .so
style.mom                 ← mise en page, macros maison
chapitres/01-bash/index.mom
chapitres/02-outils/index.mom
chapitres/03-terminal/index.mom
chapitres/04-groff/index.mom
```

La commande qui produit le PDF tient sur une ligne :

```bash
soelim main.mom | preconv -e utf8 | groff -M . -mom -Tpdf > document.pdf 2>groff.log
```

Trois programmes en tube, une redirection pour le résultat, une autre pour le
journal. Rien dans cette ligne n'est spécifique à l'édition : c'est la forme
canonique d'un traitement Unix, celle décrite au chapitre 1. Le livre est son
propre exemple, et le chapitre que vous lisez décrit l'outil qui le compose.

Ce retour sur soi n'est pas une coquetterie. Il a une conséquence pratique :
chaque fois que ce chapitre affirme quelque chose sur groff, cette affirmation
est vérifiable en compilant le livre.

### Ce que groff ne fait pas

Il faut dire tout de suite ce qui manque, pour que le reste soit crédible.

groff ne fait pas de dégradés. Il ne fait pas de courbes de Bézier cubiques
exactes. Il n'a pas d'aperçu interactif, pas de « ce que vous voyez est ce que
vous obtenez », pas de réglage à la souris. Son algorithme de justification est
local et non global, ce qui le place typographiquement derrière TeX sur les
paragraphes difficiles. Ses messages d'erreur sont laconiques. L'installation
d'une police demande un script. Et sa documentation, tout en étant exhaustive,
suppose qu'on connaisse déjà le vocabulaire.

On reviendra sur chacun de ces points, section 4.11. Les mentionner ici évite
le malentendu : la thèse de ce chapitre n'est pas que groff est le meilleur
outil de composition de 2026. Elle est que le texte brut, plus des programmes
qui le transforment, suffit à produire un livre — et que groff l'a prouvé avant
tous les autres.

---

## 4.2 Généalogie : de RUNOFF à groff 1.23

L'histoire de groff explique sa forme, exactement comme l'histoire du télétype
expliquait la forme du terminal au chapitre 3. Elle explique aussi en quoi
l'outil était avant-gardiste, ce qui demande de dire précisément ce qui, à
chaque étape, n'existait pas encore ailleurs.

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

Cette convention est encore celle de groff aujourd'hui, soixante ans plus tard,
sans la moindre modification. Les lignes ci-dessus se compilent telles quelles.

Deux notions apparaissent avec elle, et il faut les nommer parce qu'elles
servent dans tout le chapitre.

Le *remplissage* (`fill`) : le formateur ignore les fins de ligne de la source
et accumule les mots jusqu'à ce que la ligne de sortie soit pleine. L'auteur
écrit ses lignes comme il veut, le programme décide des coupures.

La *justification* : une fois la ligne pleine, les espaces sont élargis pour que
le bord droit soit aligné.

C'est peu de choses dit comme cela. En 1964, c'est énorme : cela signifie qu'un
auteur peut modifier un paragraphe au milieu sans avoir à récrire la mise en
page de tout ce qui suit. Le document devient un flux, et non une image.

### 1971 — roff, nroff, et la justification économique d'Unix

`roff` est le portage du concept sur le Unix naissant. Puis Joseph Ossanna écrit
`nroff` (*new roff*), qui ajoute le pilotage de l'imprimante et les macros.

Un détail de contexte vaut d'être connu, parce qu'il explique pourquoi la
composition de texte est si profondément inscrite dans Unix. Au début des
années soixante-dix, Unix n'est pas un projet financé : c'est un travail mené
sur le temps disponible, sur une machine récupérée. Ce qui lui donne sa
légitimité institutionnelle aux Bell Labs, c'est que le service des brevets
s'en sert pour produire ses dossiers. Le premier véritable utilisateur d'Unix,
hors de l'équipe, est un service de rédaction. La composition de texte n'est pas
un accessoire d'Unix : c'est l'application qui a justifié son existence.

### 1973 — troff, et la machine qui a laissé ses traces

Ossanna écrit `troff` pour piloter une photocomposeuse Graphic Systems CAT,
achetée par le laboratoire. Cette machine expose du texte sur film à travers un
disque de polices tournant, et ses contraintes matérielles sont entrées dans le
langage pour n'en jamais ressortir.

Le CAT porte quatre polices simultanément. D'où les quatre positions de montage
que groff conserve par défaut. On peut le vérifier aujourd'hui même :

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
aux mêmes places. Demander la position 5 donne encore, en 2026,
`warning: no font mounted at position 5`.

Le CAT impose aussi des tailles de corps discrètes, prises dans une liste, et un
jeu de caractères limité. Et les noms de requêtes de `troff` font deux
caractères, parce que l'analyseur de l'époque ne lisait pas plus loin. Cette
limite de deux caractères survit dans tous les noms historiques : `.sp`, `.br`,
`.ll`, `.in`, `.ad`, et dans les macros des anciens paquets — `.SH`, `.PP`,
`.TH`, `.NH`. GNU troff l'a levée, ce qui est précisément ce qui permet au
paquet `-mom` d'offrir `.HEADING`, `.FOOTNOTE` et `.PT_SIZE`.

C'est aussi en 1973 qu'apparaît le point le plus avant-gardiste de tout
l'édifice, et il est caché dans un endroit qu'on ne regarde pas : un fichier de
description de périphérique. troff ne connaît pas le CAT en dur. Il lit, au
démarrage, un fichier qui décrit la résolution de la machine, ses polices
disponibles et la largeur de chaque caractère. Toute la mise en page est
calculée à partir de ces chiffres.

### 1979-1982 — ditroff, l'indépendance du périphérique

Ossanna meurt en 1977. Brian Kernighan reprend troff, le récrit en C, et en fait
`ditroff` — *device independent troff*.

Le principe est celui qu'on appellerait aujourd'hui une représentation
intermédiaire. troff ne produit plus les octets de commande d'une
photocomposeuse particulière : il produit un flux de commandes abstraites, en
texte, du genre « déplace-toi à telle position », « écris ce caractère », « trace
une ligne jusqu'à là ». Un deuxième programme, le *pilote de sortie*, traduit ce
flux pour une machine donnée.

On peut regarder ce flux directement :

```bash
printf 'Bonjour\n' | groff -Z -Tps | head -12
```

L'option `-Z` arrête la chaîne avant le pilote. Ce qui sort est la sortie de
troff elle-même, lisible.

Cette séparation est la raison pour laquelle le même fichier source produit
aujourd'hui un PDF, une page HTML ou un affichage de terminal : il a suffi
d'écrire un pilote de plus. `grops` pour PostScript, `gropdf` pour PDF, `grotty`
pour le terminal, `grohtml` pour HTML. La source, elle, n'a pas bougé. Les
pilotes des années 2020 consomment la sortie d'un formateur conçu pour une
machine de 1973.

### 1974-1984 — les préprocesseurs, ou l'invention des petits langages

Dans la même décennie, l'équipe des Bell Labs produit une série de programmes
qui ne mettent rien en page du tout. Ils traduisent une notation spécialisée en
code troff, et se branchent en amont dans un tube.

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
formulent explicitement la méthode des *petits langages*. Plutôt qu'ajouter des
fonctions à un gros programme, on écrit un langage minuscule, dédié à un seul
domaine, dont le compilateur produit l'entrée du gros programme.

La section 4.8 détaille ces outils. Ce qu'il faut retenir ici, c'est la date :
cette méthode est formulée et appliquée dix ans avant que le mot *pipeline*
devienne courant en informatique, et trente ans avant que les « langages
dédiés » deviennent un sujet d'articles.

### 1990 — groff, la réimplémentation libre

James Clark écrit GNU troff à partir de zéro, en C++, sans regarder le code
d'AT&T. `groff` est compatible avec ditroff, ajoute énormément, et est libre.
Clark est aussi l'auteur de `expat` et d'une grande partie de l'outillage SGML
et XML des années quatre-vingt-dix — même profil de problème : un format texte
structuré, un analyseur, une transformation.

Les ajouts de groff sont ceux qui rendent l'outil utilisable aujourd'hui : noms
de requêtes, de registres et de macros de longueur libre ; registres d'état
lisibles depuis le document ; couleurs ; dessin vectoriel étendu ; `.while` et
les expressions conditionnelles complètes ; les environnements multiples ; et
une documentation gigantesque.

La version courante est **groff 1.23.0**, sortie en 2023. C'est elle qui est
utilisée pour ce livre, et c'est elle que le chapitre décrit.

### Pourquoi « avant-gardiste » n'est pas un compliment de politesse

Récapitulons la liste, parce que c'est l'objectif annoncé du chapitre. Entre
1964 et 1984, cette lignée d'outils a établi :

**Le texte brut comme format source.** Lisible, modifiable par n'importe quel
éditeur, diffable, versionnable. Les traitements de texte des années quatre-vingt
ont pris le chemin inverse — format binaire propriétaire — et l'industrie a mis
trente ans à revenir.

**La séparation du contenu et du rendu.** L'auteur écrit « ceci est un titre de
niveau deux », pas « ceci est en Helvetica quatorze gras ». L'apparence est
décidée ailleurs, dans un fichier de style qu'on change sans toucher au texte.
C'est, exactement, l'argument qui a fait adopter CSS en 1996.

**L'indépendance du périphérique.** Une représentation intermédiaire, et des
pilotes interchangeables en bout de chaîne.

**La composition par petits langages.** Un langage par domaine, enchaînés par
tube, chacun ne sachant rien des autres.

**Un langage de macros programmable.** Variables, conditionnelles, boucles,
procédures à arguments. L'auteur peut construire ses propres abstractions.

**La description par contraintes.** Avec `pic`, on écrit « une flèche depuis la
droite de cette boîte vers le haut de ce cercle », et non deux paires de
coordonnées. Le programme résout la géométrie.

Aucun de ces six points n'était acquis à l'époque. Les six sont aujourd'hui des
évidences, et chacun a été réinventé au moins une fois sous un autre nom. C'est
le sens précis du mot avant-gardiste : non pas « ancien et honorable », mais
« a eu raison avant tout le monde, et pour les bonnes raisons ».

---

## 4.3 Les commandes de base

Assez d'histoire. Voici le minimum opérationnel.

### Vérifier l'installation

La plupart des distributions installent un groff minimal, parce que les pages de
manuel en dépendent. Ce minimum ne suffit pas pour produire des PDF. Sur une
famille Red Hat ou Fedora :

```bash
dnf install groff          # paquet complet, au-delà du socle man
dnf install groff-doc      # toute la documentation sur le système
dnf install groff-perl     # dont gropdf, le pilote de sortie PDF
dnf install perl-IO-Zlib   # compression utilisée par gropdf
```

Sur Debian et dérivées, `groff` et `groff-base` jouent les mêmes rôles : `apt
install groff` apporte les pilotes et les paquets de macros que `groff-base`
n'a pas.

La vérification utile n'est pas `groff --version`, qui réussit presque toujours,
mais la disponibilité du périphérique de sortie et du paquet de macros voulus :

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

Les options `-t -e -p -R -k -s` ne font rien d'autre que monter le tube à votre
place. `groff -t -e -ms f.ms` et `tbl f.ms | eqn | groff -ms` produisent le même
résultat. La forme explicite en tube reste utile quand on veut inspecter un
étage, ou intercaler un programme que groff ne connaît pas.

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
conversion. Les chapitres arrivent donc avec leurs octets UTF-8 bruts, et chaque
caractère accentué devient deux caractères : `é`, codé `0xC3 0xA9`, s'affiche
`Ã©`.

Le remède est d'aplatir d'abord, de convertir ensuite :

```bash
soelim main.mom | preconv -e utf8 | groff -M . -mom -Tpdf > document.pdf
```

Trois programmes, trois responsabilités disjointes. `soelim` résout les
inclusions et ne sait rien de l'encodage. `preconv` convertit l'encodage et ne
sait rien de la mise en page. `groff` reçoit un flux plat et converti, et ne sait
pas d'où vient le texte. Chaque étage ignore les deux autres, et c'est pour cela
que la chaîne est réparable.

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

Le premier appel produit `warning: character with input code 195 not defined`,
et le tableau s'affiche avec des trous : `Rle`, `schmas`. Le second produit le
tableau correct. Un seul caractère d'option sépare les deux.

### Lire le journal

La sortie d'erreur de groff est le seul endroit où le programme vous parle.
Elle doit aller dans un fichier, et ce fichier doit être lu :

```bash
groff -ww -mom livre.mom -Tpdf > livre.pdf 2>groff.log
grep -vE '^$' groff.log | head -40
```

Les messages prennent la forme `troff:fichier:ligne: warning: …`, ce qui les
rend exploitables par n'importe quel outil habitué aux erreurs de compilation —
y compris la liste de corrections d'un éditeur. Les plus fréquents, et leur
sens :

| Message | Cause habituelle |
|---|---|
| `cannot break line` | mot ou bloc plus large que la longueur de ligne |
| `can't find special character` | caractère absent de la police du périphérique |
| `no font mounted at position N` | `.ft N` au-delà des quatre positions par défaut |
| `macro 'X' not defined` | paquet de macros oublié, ou faute de frappe |
| `cannot select font 'X'` | nom de police inconnu du périphérique |
| `warning: table wider than line width` | tableau à réduire, ou `.ll` à élargir |

Un avertissement non traité se paye plus tard, et toujours au plus mauvais
moment : une figure décalée de trois pages, une note de bas de page disparue.
La règle de travail est de compiler après chaque section écrite et de ramener le
journal à zéro ligne.

### Une boucle de travail

groff compile un livre entier en une fraction de seconde, ce qui autorise une
boucle beaucoup plus serrée que les chaînes d'édition modernes. Les trois formes
utiles :

```bash
# Recompilation à chaque sauvegarde, avec entr
ls *.mom chapitres/*/*.mom | entr -c make

# Même chose avec make, cible watch du projet
make watch

# Depuis vim, à l'enregistrement
au BufWritePost *.mom !make
```

Associées à un lecteur de PDF qui recharge le fichier quand il change — `zathura`
le fait, `evince` aussi — ces trois lignes donnent un aperçu qui se met à jour
pendant qu'on écrit, sans aucun composant graphique dans la chaîne.

---

## 4.4 Trois niveaux de syntaxe

Le plus gros obstacle à la lecture d'une source groff n'est pas la quantité de
commandes : c'est qu'il y en a de trois sortes, qui se ressemblent et qui ne
sont pas du même niveau d'abstraction. Les distinguer est ce qui fait passer de
« je recopie des exemples » à « je lis une source ».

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

Les unités sont explicites et nombreuses : `i` pouce, `c` centimètre, `p` point,
`m` cadratin, `n` demi-cadratin, `v` interligne courant, `u` unité de base du
périphérique. Les valeurs relatives — `+4n`, `-2v` — s'appliquent à l'état
courant. C'est un assembleur de mise en page, et c'est très exactement ainsi
qu'il faut le voir.

Variante utile : un apostrophe à la place du point, `'br`, donne une requête
*non interruptive*. La différence porte sur le tampon de ligne en cours, et sert
dans l'écriture des macros.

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
nom, des arguments. La différence n'est pas syntaxique, elle est d'origine : la
macro est définie quelque part en groff, par un paquet ou par vous, alors que la
requête est câblée dans le programme.

```
.SH "Introduction"          titre de section, paquet -man
.PP                         nouveau paragraphe, -ms et -man
.B "mot"                    gras, -man
.IP \[bu] 2                 élément de liste à puce, -man
.HEADING 1 "Chapitre"       titre de niveau 1, -mom
.FOOTNOTE                   ouverture d'une note de bas de page, -mom
```

La convention veut les macros en majuscules et les primitives en minuscules.
C'est une convention, pas une règle : groff distingue la casse, et `.PP`, `.pp`
et `.Pp` sont trois macros différentes, qui peuvent coexister. Rien n'empêche
de définir `.sp` et de masquer la requête — c'est d'ailleurs un piège réel, et
la section 4.6 y revient.

Appeler une macro de paquet sans charger le paquet produit `macro 'PP' not
defined`, et le texte continue comme si rien n'était demandé. C'est l'erreur de
débutant la plus fréquente, et elle ne casse rien : elle produit silencieusement
un document sans structure.

### Niveau 3 — les séquences d'échappement, flux inline

Une *séquence d'échappement* commence par `\` et se place *dans* le texte, à
n'importe quel endroit d'une ligne. Elle agit sans rompre le flux.

```
\fBgras\fR                  changement de police, forme courte
\f[BI]gras italique\f[]     forme longue, retour à la police précédente
\[mu]                       caractère nommé : ×
\[bu]                       puce
\(em                        tiret cadratin
\~                          espace insécable
\ (antislash espace)        espace fine insécable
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

Les requêtes et les macros agissent entre les lignes : elles décident des blocs,
des blancs, des ruptures, des pages. Les échappements agissent à l'intérieur
d'une ligne : ils décident des caractères, des polices locales, des largeurs,
des déplacements.

Corollaire pratique, qui épargne beaucoup de temps : si vous voulez changer
quelque chose *au milieu d'une phrase*, cherchez un échappement. Si vous voulez
changer quelque chose *entre deux paragraphes*, cherchez une requête ou une
macro. Se tromper de niveau donne des résultats incompréhensibles — un `.ft B`
au milieu d'une phrase rompt la ligne et casse le paragraphe en deux.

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
prendre des décisions, et la section 4.7 leur est consacrée.

---

## 4.5 Les paquets de macros

Personne n'écrit un livre en requêtes. Le niveau 1 est un assembleur, et on
travaille au niveau 2 : un *paquet de macros* fournit le vocabulaire du
document — titre, paragraphe, liste, note, figure — et se charge de la mise en
page.

Un paquet de macros est un simple fichier de code groff, nommé `nom.tmac`, rangé
dans `/usr/share/groff/<version>/tmac/`. L'option `-mnom` le charge. Rien de
plus : il n'y a aucune différence de nature entre un paquet livré avec groff et
celui que vous écrirez section 4.6.

### Les cinq paquets qu'on rencontre

**`-man`** et **`-mdoc`** servent aux pages de manuel, et à rien d'autre. `-man`
est l'ancien, orienté présentation : `.TH`, `.SH`, `.B`, `.IP`. `-mdoc` vient de
BSD et est sémantique : on y déclare `.Fl` pour une option, `.Ar` pour un
argument, `.Fn` pour une fonction. `-mdoc` est meilleur, mais `-man` est partout.
Ni l'un ni l'autre n'a de notion de chapitre, de table des matières ou de note
de bas de page : ce ne sont pas des paquets de livre.

**`-ms`** est le paquet classique de document long. Il date des Bell Labs, il est
documenté par `man groff_ms`, il est solide, il est stable depuis cinquante ans.
Son vocabulaire est court et mnémotechnique :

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
son interface a cinquante ans. Les noms font deux lettres, les réglages passent
par des registres aux noms cryptiques — `PS` pour le corps, `VS` pour
l'interligne, `LL` pour la longueur de ligne, `FM` pour la marge basse — et il
faut les poser *avant* le premier appel de macro, sans quoi ils sont ignorés.

**`-mm`** est l'autre paquet AT&T, orienté mémorandum d'entreprise. Il est plus
riche que `-ms` sur les listes et la numérotation. Sa documentation GNU est
lacunaire, sa communauté est inexistante, et ses exemples en circulation sont
rares. Il n'y a pas de raison de le choisir aujourd'hui pour un nouveau projet.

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
centré, `.)c` le ferme —, ce qui est élégant et illisible. Même verdict que pour
`-mm` : intéressant historiquement, pas un choix de projet.

**`-mom`** est le paquet moderne, écrit par Peter Schaffter à partir de 1999 et
livré avec groff depuis. C'est celui retenu pour ce livre, et la recommandation
par défaut pour tout nouveau document long.

### Pourquoi `-mom`

Le premier argument est le vocabulaire. Les macros portent leur sens en langue
naturelle, et les réglages sont des macros et non des registres à initialiser au
bon moment :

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

Le deuxième argument est la couverture fonctionnelle. `-mom` fournit en standard
ce qu'il faut construire à la main avec `-ms` : table des matières avec liens
PDF cliquables, notes de fin, index, colonnes, lettrines, encadrés, numérotation
des lignes, listes imbriquées, en-têtes et pieds de page paramétrables, césure
par langue.

Le troisième argument, qui en pratique décide, est la documentation. `-mom` est
accompagné d'un manuel HTML complet et d'un PDF de plusieurs centaines de pages,
tous deux rédigés par son auteur, avec des exemples qui compilent. Pour un
paquet de macros groff, c'est une singularité.

Une distinction de `-mom` mérite d'être connue dès le début, parce qu'elle
gouverne tout le reste : `.PRINTSTYLE`. En `TYPESET`, `-mom` compose pour
l'impression — polices proportionnelles, justification, corps variables. En
`TYPEWRITE`, il compose en chasse fixe, à double interligne, comme un manuscrit
dactylographié. La même source produit les deux. C'est la séparation du contenu
et du rendu, visible en une macro.

### La réalité : `-mom` a aussi ses angles

Honnêteté oblige, et le fichier `main.mom` de ce livre en porte la trace sous
forme de commentaires. Deux exemples réels.

La macro `.DATE` n'est pas utilisable avec `DOCTYPE DEFAULT` dans `-mom` 1.23.0 :
elle est conçue pour `DOCTYPE LETTER`, et son appel ouvre la diversion
`LETTERHEAD1` sans la refermer — ce qui avale tout le document. Le symptôme est
un PDF vide, sans message d'erreur. Le contournement retenu dans le projet est
d'omettre la date de l'en-tête et de l'écrire à la main dans l'avant-propos.

Une page de titre séparée demande `DOCTYPE CHAPTER` ou `NAMED`, ce qui impose de
restructurer chaque fichier de chapitre. Le compromis retenu est l'en-tête
automatique en haut de la première page.

Ces deux décisions sont documentées en commentaire dans la source, à l'endroit
exact où elles s'appliquent. C'est une méthode, et elle vaut au-delà de groff :
quand un outil impose un compromis, le commentaire va là où quelqu'un se posera
la question, pas dans un fichier de notes séparé.

### Dessous : `-ms` est du groff ordinaire

Le meilleur moyen de comprendre un paquet est de le lire. Les sources sont là :

```bash
ls /usr/share/groff/1.23.0/tmac/
less /usr/share/groff/1.23.0/tmac/s.tmac       # -ms
less /usr/share/groff/1.23.0/tmac/mom.tmac     # -mom
```

`s.tmac` fait quelques milliers de lignes de groff lisible, abondamment
commenté, et c'est le meilleur cours de programmation groff disponible. On y
découvre les conventions de nommage internes du paquet : le préfixe `@` pour les
macros privées — `@NH`, `@AU`, `@error` — et des espaces de noms en suffixe pour
les registres, `nh*hl` pour le niveau de titre courant, `pg@bottom` pour la
trappe de bas de page, `fn@div` pour la diversion des notes, `kp@div!0` pour la
file des flottants.

Ces conventions ne sont pas décoratives. Elles compensent une propriété du
langage qu'il faut maintenant aborder de front : en groff, il n'y a pas de
portée locale.

---

## 4.6 Écrire ses propres macros

C'est ici que se joue la « logique de création d'un document personnalisé ».
L'idée directrice est simple à énoncer et exigeante à tenir : **on n'écrit pas
de mise en page dans le texte**. On écrit des macros qui nomment des intentions,
on les rassemble dans un fichier de style, et le texte n'appelle plus que ces
noms.

### Définir une macro

```
.de NOM
.   requêtes et texte
.   autant de lignes qu'on veut
..
```

`.de` ouvre la définition, `..` seul sur sa ligne la ferme. Une variante, `.de1`,
définit la macro en mode « compatibilité désactivée », ce qui est préférable pour
du code neuf.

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
**doublé** — `\\$1` et non `\$1`. La raison fait l'objet du paragraphe suivant,
et elle n'est pas facultative.

Un argument contenant des espaces doit être passé entre guillemets à l'appel :
`.TITRE "Un titre long"`. Sans guillemets, `Un`, `titre` et `long` sont trois
arguments.

### Le piège du doublement de l'antislash

Dans un corps de macro, il faut écrire `\\$1` et non `\$1`, `\\n[reg]` et non
`\n[reg]`. La raison est que le corps est lu une première fois à la définition
et une seconde à l'appel. Un `\` simple est consommé au moment de la définition ;
le doubler le fait survivre jusqu'à l'appel.

Ce n'est pas une subtilité théorique. Voici l'erreur, et son effet mesuré. Une
macro d'encadré qui sauvegarde la géométrie avant de la modifier, écrite avec un
seul antislash :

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

À la compilation, le texte qui suit `.ENCADRE_FIN` sort en colonne d'un mot par
ligne, précédé d'une avalanche de `warning: cannot break line`. L'explication
est mécanique : `\n[.l]` a été évalué au moment de la *définition* de la macro,
pas à son appel. Le registre `enc*ll` contient donc une valeur sans rapport, et
la restauration ramène la longueur de ligne à presque zéro.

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

Règle de travail : dans un corps de macro, tout `\` qui doit agir *à l'appel* se
double. La seule exception courante est le commentaire `\"`, qu'on veut voir
disparaître dès la définition.

### Il n'y a pas de portée locale

Registres, chaînes et macros sont **globaux**. Une macro qui modifie `\n[.in]`
sans le restaurer casse la mise en page de tout ce qui suit. Une macro qui pose
un registre nommé `i` écrase celui du voisin.

Deux idiomes compensent cette absence, et il faut les appliquer
systématiquement.

**Sauvegarde et restauration explicites**, comme dans `ENCADRE` ci-dessus : on
lit l'état dans un registre à soi, on modifie, et la macro de fermeture
restaure.

**Préfixage des noms**. Tout registre interne porte un préfixe qui identifie son
propriétaire, avec un séparateur que personne n'utilise dans un nom public :
`enc*in`, `nh*hl`, `pg@bottom`. Les caractères `*`, `@` et `:` sont les
séparateurs traditionnels, parce qu'ils ne gênent pas l'analyseur et qu'ils
signalent au lecteur « ceci est privé ».

Corollaire à ne pas oublier : ne définissez jamais une macro portant le nom
d'une requête que les outils eux-mêmes envoient. Définir `.sp`, `.ft` ou `.ll`
masque la primitive. Le document continue de compiler, et la mise en page devient
inexplicable.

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

Le couple `n` / `t` est la forme la plus ancienne de rendu conditionnel : la même
source peut choisir un soulignement pour le terminal et un italique pour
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

Même macro, deux comportements, choisis sur la valeur d'un argument. La version
ouvrante pose la chasse fixe, le corps 9 points, l'interligne 11 points, le
retrait de 8 millimètres et coupe le remplissage. La version fermante remet les
valeurs du corps de texte. Elle les remet *en dur*, et non par sauvegarde, parce
qu'un bloc de code ne s'imbrique jamais dans ce livre : c'est un choix, et il
est consigné.

### Le fichier de style du livre, en entier

Le projet définit six macros. Les voici, telles qu'elles sont dans `style.mom`,
parce qu'elles forment un exemple complet et petit de ce que « personnaliser un
document » veut dire.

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
gras italique, pour sa première apparition. L'astuce de rendu « inline » est que
ces macros ne contiennent aucune rupture : en mode remplissage, les sauts de
ligne autour de l'appel deviennent des espaces, et le résultat se coule dans la
phrase.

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

`.TOUCHE Ctrl-C` donne `[Ctrl-C]`. Les crochets sont dans la macro, pas dans le
texte : si on décide plus tard de dessiner une vraie touche de clavier, un seul
endroit change.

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

Ici les modifications sont *relatives* — `.in +1.2c` puis `.in -1.2c` —, ce qui
est la manière la plus sûre de revenir à l'état initial sans registre de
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

D'abord la conversion d'unité. L'auteur veut écrire une largeur en millimètres,
parce que c'est ce qu'on a en tête quand on place une figure dans une page A4.
`.PDFPIC` veut des points. Le facteur est 2,835 point par millimètre, et comme
l'arithmétique de groff est entière, on écrit `(\\$3*2835/1000)` — multiplication
d'abord, division ensuite, pour ne pas perdre les décimales en route. L'ordre
des opérations est ici une décision technique, pas un détail de style.

Ensuite l'argument optionnel. `.if !'\\$2''` se lit « si l'argument 2 n'est pas
la chaîne vide ». La légende est donc facultative : `.ILLUSTRATION fig.pdf ""
120` place l'image sans texte dessous.

Enfin l'interface. L'appel ressemble à ceci :

```
.ILLUSTRATION chapitres/04-groff/assets/pipeline.pdf "Pipeline de compilation" 150
```

Un chemin, une légende, une largeur. Aucune mention de police, de centrage,
d'espacement ou de taille de légende. Si la maquette change — légende en 8 points
au lieu de 9, image alignée à gauche au lieu d'être centrée —, on modifie une
macro et les cent illustrations du livre suivent.

### Ce que cela donne comme méthode

La démarche se résume en quatre points, et elle n'est pas propre à groff.

**Un, nommer les intentions, pas les apparences.** La macro s'appelle `TERM`
parce que le texte veut dire « ceci est un terme technique introduit », et pas
`GRAS_ITALIQUE`. Si le rendu change, le nom reste juste.

**Deux, un seul endroit par décision.** Le corps du texte ne contient aucun
`\f[CB]`, aucun `.ps 9`, aucun `.in 0.8c`. Ces valeurs sont dans `style.mom`, et
nulle part ailleurs.

**Trois, consigner les compromis à l'endroit où ils s'appliquent.** Le fichier de
style du livre documente en commentaire que le filet vertical à gauche des blocs
de code n'est pas implémenté, parce qu'il demanderait des primitives PostScript
embarquées ou une compilation en deux passes pour connaître la hauteur du bloc à
l'avance — et que l'alternative retenue est le retrait plus la chasse fixe. La
question se reposera, et la réponse est déjà là.

**Quatre, préfixer tout ce qui est privé.** `mom*illus*w` ne risque pas d'entrer
en collision avec un registre de `-mom` ni avec un autre des nôtres.

Les paquets livrés avec groff appliquent exactement ces quatre règles, à une
autre échelle. `s.tmac` est le même code que `style.mom`, en plus long.

---

## 4.7 Sous le capot : la machine à mettre en page

Les sections précédentes suffisent à écrire un livre. Celle-ci explique pourquoi
ça marche, et c'est le cœur architectural du chapitre.

Le problème à résoudre est le suivant. Une note de bas de page doit se placer en
bas de la page où se trouve son appel. Mais au moment où l'auteur écrit l'appel,
on ne sait pas encore sur quelle page il tombera, ni combien de place la note
occupera, ni si une autre note la précède, ni si elle va déborder. La mise en
page n'est donc pas une traduction ligne par ligne : c'est un processus qui doit
mesurer, décider, et parfois revenir en arrière.

groff résout ce problème avec quatre mécanismes, et quatre seulement.

### Les environnements : des piles d'état typographique

Un *environnement* est un jeu complet d'état typographique : police, corps,
interligne, longueur de ligne, retrait, alignement, centrage, mode remplissage,
tabulations — **et le tampon de ligne partiellement rempli**.

```
.ev notes          bascule dans l'environnement « notes »
.ev                revient au précédent
.evc source        copie l'état de « source » dans l'environnement courant
```

Les environnements forment une pile. `.ev nom` empile, `.ev` sans argument
dépile. On peut en créer autant qu'on veut, par simple mention d'un nom neuf.

Ce qui est *dans* l'environnement : tout ce qui concerne la fabrication des
lignes. Ce qui n'y est **pas** : les registres, les chaînes, les macros, le
numéro de page et la position verticale. Ceux-là restent globaux. La distinction
est exactement celle qu'il faut pour le travail à faire : on veut composer une
note de bas de page en corps 9 sur une longueur réduite sans perturber le
paragraphe en cours, et on veut que le compteur de notes, lui, soit partagé.

`-ms` déclare six environnements, dont les noms disent l'usage : `0` pour le
corps du texte, `h` pour les titres, `fn` pour les notes, `k` pour les blocs
insécables, `nf` pour le texte non rempli.

Le piège classique mérite d'être isolé, parce qu'il produit un symptôme
incompréhensible. Le tampon de ligne en cours appartient à l'environnement. Si
on bascule au milieu d'une ligne, ce tampon n'est pas vidé : il est *suspendu*.
Au retour dans l'environnement, les mots laissés en suspens reprennent leur
place et se mélangent avec ce qui a été écrit entre-temps. D'où le `.br` qui
précède presque chaque `.ev` dans `s.tmac`. Règle : rompre avant de basculer.

L'idiome avancé, qu'on trouve dans `s.tmac` et qui surprend la première fois,
utilise le nom de l'environnement courant comme clé d'espace de noms. Le
registre `\n[.ev]` contient ce nom, et on peut construire un nom de registre
avec :

```
.nr \n[.ev]:il 0
```

Dans l'environnement `fn`, cela pose le registre `fn:il` ; dans `h`, `h:il`. Un
seul code source gère un registre distinct par environnement. La requête `.aln`,
qui crée un alias de registre, complète le dispositif : `.aln \n[.ev]:PS PS`
fait que le nom public `PS` résout vers le registre privé de l'environnement
courant. C'est, à la main, l'équivalent d'une variable à portée locale — et cela
dit assez clairement ce que le langage n'a pas.

### Les diversions : capturer pour mesurer

Une *diversion* est un tampon nommé qui reçoit du texte **déjà formaté** au lieu
de la page.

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

Et `\n[.z]` donne le nom de la diversion en cours d'écriture, ou la chaîne vide
si on écrit sur la page.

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

Traduction : capture le bloc, mesure sa hauteur, compare-la à la place restante
sur la page, et si ça ne tient pas, change de page avant de le rejouer. C'est,
en huit lignes, tout l'algorithme des blocs insécables.

`-ms` utilise des diversions pour trois choses, et les trois valent d'être
regardées parce qu'elles illustrent trois usages différents du même mécanisme.

*La page de titre.* `.TL` et `.AU` ne composent rien tout de suite : ils
capturent le titre dans `cov*tl-div` et chaque auteur dans `cov*au-div!N`. Quand
le document démarre, le paquet connaît la hauteur totale, peut centrer
verticalement l'ensemble, et rejoue.

*Les notes de bas de page.* `.FS` ouvre `fn@div`, `.FE` la ferme. Le paquet
connaît alors `\n[dn]`, la hauteur de la note. Il déplace la trappe de bas de
page vers le haut, exactement de cette hauteur, et la note se compose dans
l'espace ainsi réservé. C'est le mécanisme qu'on cherchait en ouvrant la
section.

*Les blocs flottants.* `.KF` capture dans `kp@fdiv`, qui est ensuite *renommé*
dans une file d'attente : `kp@div!0`, `kp@div!1`, avec leurs hauteurs dans
`kp*ht!N`, et deux registres `kp@head` et `kp@tail` pour les bornes. À chaque
nouvelle page, le paquet regarde si le premier flottant de la file tient, et le
place le cas échéant. Une diversion renommée devient un élément de structure de
données : il n'y a pas de tableaux en groff, il y a des noms construits.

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

Le débordement d'une note trop longue est attrapé par une trappe temporaire, qui
ouvre `fn@overflow-div` : le reste de la note est capturé et sera rejoué sur la
page suivante.

La page de titre, elle, doit n'avoir ni en-tête ni pied. Et là, une limite du
langage apparaît : il n'existe pas de requête pour *retirer* une trappe de page
sans en poser une autre. La solution de `-ms` est de déplacer les trappes
gênantes hors d'atteinte, à `\n[.p]u*2u`, deux fois la hauteur de page, puis de
les remettre en place ensuite. C'est un contournement, il est dans le code
depuis des décennies, et il fonctionne.

Enfin `.em pg@end-text` installe la macro de fin d'entrée, qui appelle
`pg@super-eject` : une boucle `.bp` tant qu'il reste un flottant dans la file ou
une note en attente. Sans elle, le dernier flottant d'un document serait perdu.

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
technique de débogage principale quand une macro se comporte mal : instrumenter
avec `.tm`, compiler, lire le journal.

### L'architecture, en une phrase

Les quatre mécanismes s'enchaînent en boucle :

> Les **registres d'état** sont lus par des **macros** et des **requêtes**, qui
> produisent du texte dans des **environnements**, texte qui peut être redirigé
> dans des **diversions**, dont la position de rejeu déclenche des **trappes**,
> qui rappellent des **macros**.

C'est un flux avec rétroaction. La pagination n'est pas un calcul effectué une
fois : c'est une boucle qui mesure sa propre sortie et ajuste. Un formateur qui
irait en ligne droite ne saurait pas placer une note de bas de page.

Cette architecture date de 1971 et n'a pas changé de forme. Elle a une propriété
que la section 4.11 opposera à celle de TeX : elle est entièrement *locale* et
*impérative*. Chaque décision se prend avec l'état du moment, sans vue
d'ensemble du document. Cela la rend prévisible, traçable et déboguable — et
typographiquement moins bonne qu'un algorithme global.

---

## 4.8 Les préprocesseurs, ou l'art des petits langages

On revient à la ligne de commande, et à ce qui relie ce chapitre au reste du
livre. Les préprocesseurs de groff sont la mise en œuvre, en typographie, de
l'idée du chapitre 1 : un programme par tâche, enchaînés par tube.

### La chaîne

```bash
pic figures.ms | tbl | eqn | groff -ms -Tpdf > figures.pdf
```

Chaque programme lit du texte, en traduit une partie, et laisse passer le reste
sans y toucher. `pic` ne traite que ce qui est entre `.PS` et `.PE`. `tbl` ne
traite que ce qui est entre `.TS` et `.TE`. `eqn` ne traite que ce qui est entre
`.EQ` et `.EN`. Chacun ignore les autres, et aucun ne sait mettre en page.

### Ce qu'ils produisent réellement

Voici la démonstration la plus parlante de tout le chapitre, et elle tient en
une commande. Le fichier `pic1.pic` du répertoire de notes décrit le schéma d'une
chaîne de compilation :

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

Neuf lignes, aucune coordonnée. On dit « une ellipse, puis une flèche, puis une
boîte » et `pic` place les objets les uns après les autres, dimensionne les
boîtes selon leur texte, et raccorde les flèches.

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

`pic` a compilé son langage de contraintes en séquences d'échappement groff. Le
mot `ellipse` est devenu `\D'e 0.750i 0.500i'`. La boîte est devenue un polygone
`\D'p`. La pointe de flèche est devenue deux passes — un polygone rempli
`\D'P`, puis le même contour tracé `\D'p` — parce que groff ne sait pas remplir
et border en un seul appel. Et l'étiquette est centrée par un calcul de largeur
fait à la compilation : `\h'0.375i-(\w'document'u/2u)'`.

C'est la relation entre un compilateur et un assembleur. `pic` est le langage de
haut niveau, les escapes `\D` sont le jeu d'instructions, et troff est la
machine. La remarque est dans les notes du projet, et elle est exacte au sens
littéral : certains de ces programmes sont d'ailleurs des scripts qui émettent
du code groff, sans plus de magie que cela.

### `tbl` — les tableaux

Format : une ligne d'options, puis les spécifications de colonnes terminées par
un point, puis les données.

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
`n` aligné sur la virgule décimale, `a` alphabétique, `s` fusion avec la colonne
précédente, `^` fusion avec la ligne précédente. Les suffixes complètent : `b`
gras, `i` italique, `W15` largeur imposée, `x` colonne extensible. Les options
globales les plus utiles sont `allbox` (tous les filets), `box`, `center`,
`expand`, `tab(;)` pour choisir le séparateur, et `nospaces`.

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
vertical, deuxième colonne alignée à gauche et extensible. Détourner un outil de
tableaux pour faire une grille de mise en page est une pratique ancienne, et
parfaitement valable.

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
fractions, `sqrt`, `sum`, `int`, `prod`, `from` et `to` pour les bornes, `bar`,
`hat`, `tilde`, `vec` pour les accents, les accolades pour grouper. Les lettres
grecques s'écrivent par leur nom : `alpha`, `phi`, `Omega`.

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

`eqn` doit connaître le périphérique visé, sans quoi il se plaint :
`warning: eqn should have been given a '-T' option`. L'option `-e` de groff
s'en charge ; en tube explicite, écrire `eqn -Tpdf`.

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
`then` chaîne les segments. `at`, `with`, `from`, `to` placent par rapport à un
objet existant, et les objets ont des points nommés : `.n`, `.s`, `.e`, `.w`,
`.nw`, `.center`, plus `last box`, `2nd last []`, ou une étiquette posée par
`Nom:`.

Et la partie qui fait de `pic` un langage, et pas un format : les macros et les
boucles. Le fichier `jumper.pic` du répertoire de notes dessine un bloc de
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

Il y a là une macro paramétrée, une macro qui en appelle une autre six fois, des
blocs composites entre crochets avec leur propre espace de noms, un remplissage
calculé depuis un argument — `box fill (!$1)` —, des accolades pour dessiner sans
déplacer le curseur, et une boucle `for` qui trace deux sinusoïdes avec des
caractères. En 1982.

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
tableau. `tbl` avant `eqn` parce qu'une formule peut se trouver dans une cellule
de tableau. Et `soelim` avant tout le monde parce que n'importe lequel de ces
blocs peut arriver par une inclusion.

L'ordre canonique est donc :

```
soelim → preconv → refer → pic → tbl → eqn → groff
```

C'est l'ordre que les options `-s -k -R -p -t -e` de groff appliquent, et c'est
une information qu'on retrouve dans `man groff` sous la forme d'une seule
phrase. Elle mérite d'être sue par cœur, parce que l'inverser produit des
erreurs qui ne pointent pas vers la cause.

---

## 4.9 Dessiner : les escapes `\D`

groff dessine. Pas beaucoup, mais nativement, et c'est ce que `pic` utilise.

Neuf commandes, toutes de la forme `\D'<lettre> <arguments>'`. Le crayon part de
la position courante et y reste à la fin du tracé. Les unités par défaut sont
`m` (cadratin) horizontalement et `v` (interligne) verticalement, ce qui est
déroutant tant qu'on n'y pense pas : il vaut mieux suffixer explicitement.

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

Pour les cercles et ellipses, le point courant est le point **le plus à gauche**
de la figure, et non son centre. C'est la convention de troff, elle se retrouve
dans la sortie de `pic`, et elle surprend systématiquement.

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

Et une séquence précieuse, `\Z'…'`, exécute ce qu'elle contient **sans déplacer
le crayon**. C'est elle qui permet de superposer plusieurs tracés au même
endroit.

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

Les ingrédients : `\w'…'` mesure la largeur du texte, `\n[rst]` et `\n[rsb]` en
donnent la hauteur et la profondeur après cette mesure, `\Z` dessine le cadre
sans bouger, et le texte est ensuite émis par-dessus. Cinq lignes qui expliquent,
mieux qu'un paragraphe, pourquoi `pic` existe : personne ne veut écrire ses
figures comme cela.

### Les deux limites réelles

**Pas de Bézier cubique exacte.** `\D'~'` est une B-spline, qui passe près des
points de contrôle et non par eux. C'est un objet différent. `grops` la traduit
en `rcurveto` PostScript, donc en Béziers, mais les points qu'on écrit ne sont
pas ceux de la courbe. Pour une Bézier exacte, il faut injecter du PostScript :

```
\X'ps: exec 100 200 moveto 150 300 250 300 300 200 curveto stroke'
```

Et cela ne fonctionne qu'avec `-Tps`. La sortie PDF ignore ces injections.

**Pas de dégradés.** Il n'existe aucun mécanisme natif. Deux contournements, et
un seul est recommandable.

Le premier est l'injection PostScript d'un *shading dictionary*, avec les
coordonnées en points PostScript, ce qui oblige à calculer la position absolue
sur la page. C'est fragile, et c'est `-Tps` seulement.

Le second est l'image externe : un script — Cairo, Python, Inkscape, peu importe
— produit un PDF contenant le dégradé, et le document l'inclut :

```
.ILLUSTRATION chapitres/04-groff/assets/degrade.pdf "Dégradé calculé" 120
```

C'est la bonne route, pour trois raisons. Elle fonctionne avec `-Tpdf`. Elle ne
dépend pas de la position de l'image dans la page. Et elle reste dans la logique
du chapitre : quand groff ne sait pas faire, un autre programme le fait, et le
résultat entre dans la chaîne comme un fichier.

Ce qui est une limite technique devient alors un cas particulier du principe
général. Le document n'est pas produit par groff : il est produit par une chaîne
d'outils dont groff est le dernier maillon.

---

## 4.10 Tout piloter depuis la ligne de commande

Cette section est celle qui rattache le chapitre aux trois autres. Elle n'apporte
aucune fonction nouvelle de groff : elle montre que la production d'un livre est
un travail d'ordonnancement de commandes, exactement comme celui décrit au
chapitre 1.

Le chapitre 2, consacré aux utilitaires en ligne de commande, développera cet
argument sur tous les domaines. Ici, on le vérifie sur un cas unique et complet :
la fabrication du document que vous lisez.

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
| `convert` | conversion des images bitmap en EPS |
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
titre que le texte, via `$(ASSETS)` : remplacer un schéma recompile le document.

La recette est la ligne de commande vue section 4.3, sans modification. Le
`Makefile` n'enveloppe pas la commande, il la *cite*. C'est une propriété qui
compte à l'usage : quand la compilation échoue, on peut copier la ligne et la
relancer à la main, étage par étage, avec `-Z` ou un `head` intercalé.

Le test `[ -s groff.log ]` affiche le journal seulement s'il n'est pas vide.
C'est la convention Unix du silence en cas de succès, appliquée à sa propre
chaîne.

La cible `watch` est une boucle `while` sur `inotifywait`, c'est-à-dire
exactement le motif du chapitre 1 : un programme qui bloque jusqu'à un
événement, et une boucle shell qui réagit. Pas de démon, pas de configuration,
pas de service. Trois mots de shell.

### Les figures : convertir à l'entrée de la chaîne

groff accepte deux formats d'image pour une sortie PDF : EPS et PDF. Ni SVG, ni
PNG, ni JPEG. Ce n'est pas une lacune mais une conséquence de l'architecture :
`gropdf` incorpore l'image telle quelle, et ne contient pas de décodeur.

La conséquence pratique est qu'il faut une étape de conversion, et elle se fait
en ligne de commande comme le reste :

```bash
# SVG vers PDF, pour les schémas vectoriels
rsvg-convert -f pdf -o chapitres/03-terminal/assets/pty.pdf \
             chapitres/03-terminal/tty/pty.svg

# Bitmap vers EPS, pour les photographies de terminaux
convert adm3a.png eps3:chapitres/03-terminal/assets/adm3a.eps

# Tout un répertoire, en une boucle
for f in chapitres/*/*.svg; do
    rsvg-convert -f pdf -o "${f%.svg}.pdf" "$f"
done
```

Ces trois lignes ont naturellement leur place comme règle de `make` :

```make
%.pdf: %.svg
	rsvg-convert -f pdf -o $@ $<
```

Et la dépendance des figures dans la cible principale fait le reste.

### Les polices : un script, et c'est réglé

Installer une police TrueType ou OpenType pour groff demande de générer les
tables de largeurs dont le formateur a besoin — c'est ce fichier de description
qui date de 1973 et qui rend la mise en page indépendante du périphérique. Peter
Schaffter, l'auteur de `-mom`, distribue pour cela un script shell,
`install-font.sh`, présent dans le répertoire de notes de ce chapitre.

```bash
./install-font.sh -F Libertinus LibertinusSerif-Regular.otf
```

Le script appelle `fontforge` pour convertir en Type42 et Type1, génère la police
groff, la range dans `site-font/devps/`, l'inscrit dans le fichier `download`, et
la rend disponible à `gropdf`.

Il y a là un fait qui mérite d'être relevé. L'installation d'une police, dans un
système de composition réputé archaïque, est un script bash de huit cents lignes
qui enchaîne des programmes existants. Pas un format de plugin, pas une API, pas
un service. Le script est lisible, modifiable, et on peut comprendre ce qu'il
fait en le lisant.

### Générer du contenu depuis le shell

Puisqu'un document groff est du texte, n'importe quel programme peut en produire.
C'est l'inverse exact d'un format binaire, et cela ouvre une catégorie entière
d'usages.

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
changequote([, ])dnl
```

Désormais les citations `m4` sont des crochets, et les apostrophes du texte
français passent sans encombre. `dnl` — *discard to newline* — supprime le reste
de la ligne, y compris le saut de ligne : sans lui, chaque définition laisse une
ligne vide dans la sortie, et groff la traduit en blanc dans la page.

Les constantes :

```m4
changequote([, ])dnl
define([VERSION], [2.1])dnl
define([DATE_PUB], [décembre 2026])dnl
.PP
Ce document décrit la version VERSION, publiée en DATE_PUB.
```

L'inclusion conditionnelle, qui est l'usage le plus rentable :

```m4
changequote([, ])dnl
.PP
Texte présent dans toutes les éditions.
ifdef([BROUILLON], [dnl
.NOTE
Note interne, absente de l'édition finale.
.NOTE END
])dnl
```

```bash
m4 -DBROUILLON livre.mom.m4 | groff -mom -Tpdf > brouillon.pdf
m4            livre.mom.m4 | groff -mom -Tpdf > final.pdf
```

Deux éditions, une source, un drapeau de ligne de commande. Le même mécanisme
sert aux variantes de sortie :

```m4
define([LIEN], [ifdef([FORMAT_WEB],
  [\X[pdf: pdfhref W -D $1 -A " " $2]],
  [$2 (\f[CB]$1\f[])])])dnl
```

`LIEN(https://exemple.org, le site)` produit un lien cliquable en PDF, et le
texte suivi de l'URL en chasse fixe partout ailleurs.

Les boucles s'écrivent par récursion, `m4` n'ayant pas d'itération :

```m4
define([REPETE], [ifelse($1, 0, [], [$2
REPETE(decr($1), [$2])])])dnl
```

Trois pièges, qu'il vaut mieux connaître d'avance.

L'ordre d'expansion n'est pas intuitif : `m4` expanse les arguments avant la
macro, sauf s'ils sont cités. Une macro qui en contient une autre doit citer son
corps.

Un `$1` dans un exemple de shell sera pris pour un argument de macro `m4` s'il
apparaît dans un corps de macro. Il faut le citer ou l'échapper.

Et `include()` n'est pas `.so`. `include()` expanse les macros `m4` du fichier
inclus, `.so` se contente de l'insérer pour groff. Les deux coexistent dans une
même chaîne, et il faut choisir lequel on veut à chaque inclusion.

Faut-il utiliser `m4` ? Pour ce livre, non : `.so` et `-mom` suffisent, et une
couche de plus est une couche de plus à déboguer. Mais la question mérite d'être
posée dès qu'un document doit sortir en plusieurs éditions à partir d'une seule
source, ou qu'une partie de son contenu est répétitive et structurée. `m4` est
installé sur toute machine Unix, il n'a pas de dépendance, et il ne sait rien de
groff — ce qui est précisément ce qui le rend utilisable avec lui.

### Ce que l'inventaire démontre

Reprenons le tableau du début de section. Douze programmes, dont aucun n'a été
écrit pour ce livre, dont aucun ne connaît les onze autres, et dont l'assemblage
produit un ouvrage composé.

Il n'y a aucune application de publication dans cette liste. Il n'y a pas de
projet, pas de base de données de document, pas de format de sauvegarde, pas de
version de fichier à migrer. Il y a des fichiers texte, un `Makefile` de quatorze
lignes, et des programmes qui lisent et écrivent des flux.

C'est la thèse du livre entier, vérifiée sur le cas le plus exigeant qu'on
puisse lui soumettre : non pas administrer une machine ou traiter des journaux,
mais produire un livre.

---

## 4.11 Les limites, et le paysage de 2026

Un chapitre qui ne dirait que du bien serait inutilisable. Voici où groff cède,
et face à quoi.

### groff et TeX : deux réponses, deux problèmes

La comparaison est inévitable, et elle est souvent mal posée. Ce ne sont pas deux
implémentations de la même idée : ce sont deux idées différentes.

**groff remplit ligne par ligne.** Il accumule des mots jusqu'à ce que la ligne
soit pleine, puis il coupe, puis il passe à la suivante. La décision est locale
et définitive. C'est un transducteur : une passe, un état courant, pas de retour
en arrière.

**TeX traite le paragraphe comme une unité.** Donald Knuth, en 1978, pose le
problème autrement : parmi toutes les façons de découper ce paragraphe en lignes,
trouver celle qui minimise une mesure globale de laideur — espaces trop étirés,
césures trop nombreuses, césures sur deux lignes consécutives. C'est un problème
d'optimisation, résolu par programmation dynamique. C'est un solveur.

La conséquence est visible à l'œil sur un paragraphe difficile : TeX produit un
gris typographique plus régulier, parce qu'il accepte de dégrader une ligne pour
en sauver trois. groff ne peut pas : quand il arrive à la ligne difficile, les
précédentes sont déjà composées.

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
conçu pour résoudre. Pour une thèse de mathématiques, LaTeX, sans hésiter. Pour
une page de manuel, groff, puisque c'est son métier. Pour un livre technique
qu'on veut composer avec la chaîne d'outils du système, sans installer sept
gigaoctets, groff tient parfaitement.

### Les successeurs : Typst et Quarkdown

Deux projets récents méritent d'être connus, parce qu'ils disent ce que l'époque
reproche aux outils établis.

**Typst**, apparu en 2019, est écrit en Rust. Son apport est l'ergonomie. La
syntaxe est légère, à mi-chemin entre Markdown et un langage de script. Le modèle
d'extension repose sur deux notions claires : les *set rules*, qui fixent des
valeurs par défaut, et les *show rules*, qui réécrivent la mise en forme d'un
type d'élément — sur un arbre de document typé, et non sur un flux de jetons. La
compilation est incrémentale, par mémoïsation : une modification ne recompose que
ce qui en dépend, ce qui rend l'aperçu quasi instantané. Et les messages d'erreur
désignent une ligne et une cause, ce qui, après trente ans de TeX, est en
soi un argument.

Ses faiblesses actuelles : les graphiques avancés, où il reste loin de `pic` et
de TikZ ; l'absence d'un algorithme de paragraphe au niveau de celui de TeX ; et
surtout l'écosystème éditorial, les revues et arXiv continuant de demander du
LaTeX.

**Quarkdown**, apparu en 2024, part d'un autre constat : le problème n'est plus
la typographie, c'est la fragmentation des formats de sortie. Écrit en Kotlin,
c'est un langage de mise en page de forme markdownienne, Turing-complet, qui
produit depuis une source unique du HTML continu, du HTML paginé, des diapositives
reveal.js et du PDF. On déclare `.doctype {paged}` et le même document devient un
livre.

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
| 2019 | Typst | rendre l'écriture et le débogage supportables |
| 2024 | Quarkdown | produire tous les formats depuis une source |

Chacun a eu raison sur son problème, et chacun garde les faiblesses de ne pas
avoir traité les autres. Ce n'est pas une ligne de progrès où le dernier
remplacerait les précédents : c'est une suite de réponses à des questions
différentes, posées à cinquante ans d'écart.

### Quand choisir groff

Les critères, sans détour.

**Choisir groff** si le document doit se composer avec les outils déjà présents
sur n'importe quel Unix ; s'il s'agit d'une page de manuel, où il n'y a pas
d'alternative ; si la chaîne doit rester lisible et déboguable de bout en bout ;
si la source doit survivre trente ans ; ou si l'on veut comprendre comment un
formateur fonctionne, parce que celui-ci est petit et que son code se lit.

**Choisir autre chose** si le document contient beaucoup de mathématiques ; s'il
doit être soumis à une revue ; s'il doit être rédigé par plusieurs personnes dont
certaines n'écriront pas de macros ; si la qualité du paragraphe est le critère
premier ; ou si l'aperçu instantané est indispensable au confort de rédaction.

Pour ce livre, groff a été choisi pour une raison supplémentaire, qui ne figure
dans aucune grille comparative : le sujet du livre est l'environnement texte sous
Linux, et il serait malvenu de le composer avec autre chose.

---

## 4.12 Ce que groff nous apprend

Le chapitre 1 montrait bash comme un langage d'ordonnancement de commandes. Le
chapitre 3 montrait le terminal comme un empilement de couches dont chacune
ignore les autres. groff referme la série, et ce qu'il ajoute tient en cinq
observations.

**Le texte brut est un format d'archive.** Les sources de ce livre sont des
fichiers que n'importe quel éditeur ouvre, que `diff` compare, que `git`
versionne, que `grep` fouille et qu'un humain lit sans outil. Elles seront
lisibles dans trente ans parce qu'il n'y a rien à décoder. Aucun des formats de
traitement de texte des années quatre-vingt-dix n'a cette propriété, et les
documents écrits avec eux sont, pour une part, déjà perdus.

**Séparer le contenu du rendu est une décision qui paye longtemps.** Elle coûte
un peu au début : il faut nommer ses intentions, écrire un fichier de style,
résister à l'envie de mettre un `\f[B]` dans le texte. Elle rapporte à chaque
changement de maquette, à chaque nouveau format de sortie, et à chaque fois qu'on
reprend le document après six mois.

**Une architecture claire survit à son matériel.** La boucle registres,
environnements, diversions, trappes a été conçue pour une photocomposeuse de
1973 qui n'existe plus. Elle fonctionne encore, et pas par hasard : les quatre
mécanismes sont orthogonaux, et chacun répond à une question précise. Mesurer
avant de décider. Isoler l'état typographique. Déclencher du code sur une
position. Exposer l'état interne en lecture. C'est une bonne conception, et une
bonne conception se transporte.

**Composer de petits outils passe à l'échelle.** On peut ajouter un domaine
entier à groff — des formules, des tableaux, des schémas, des graphes, des
molécules — sans toucher une ligne du formateur. Il suffit d'écrire un programme
qui produit son langage. La chaîne `grap | pic | tbl | eqn | groff` a quatre
étages de traduction, et aucun des quatre ne connaît les trois autres. C'est la
même propriété que les tubes du chapitre 1, à un autre niveau d'abstraction.

**Et un outil se juge sur son problème.** groff n'est pas « TeX en moins bien ».
C'est la réponse à une autre question, posée dix ans plus tôt, et il y répond
mieux que TeX ne le ferait. La question était : comment organiser un flux de
texte en pages, sur une machine lente, avec une sortie interchangeable, en
restant composable avec le reste du système ? La réponse tient en quelques
mégaoctets, elle est installée partout, et elle vient de mettre en page ce
chapitre.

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
info groff "Drawing Requests"
```

Navigation : `n` nœud suivant, `p` précédent, `u` remonter, `l` revenir, `q`
quitter, `s` rechercher.

Pour qui préfère `grep` à la navigation, les deux formes suivantes donnent le
manuel entier en texte brut :

```bash
info groff --subnodes -o groff.txt
zcat /usr/share/info/groff.info-2.gz | sed 's/\x1b\[[0-9;]*m//g' | less
```

### La documentation de `-mom`

C'est la meilleure documentation de tout l'écosystème, et elle est de l'auteur
du paquet.

- `https://www.schaffter.ca/mom/momdoc/toc.html` — manuel HTML, par thème
- `https://www.schaffter.ca/mom/mom-pdf.pdf` — le même en PDF, plusieurs
  centaines de pages

### Les sources, à lire

```bash
less /usr/share/groff/1.23.0/tmac/s.tmac       # -ms, le meilleur cours
less /usr/share/groff/1.23.0/tmac/mom.tmac     # -mom
less /usr/share/groff/1.23.0/font/devps/prologue
ls   /usr/share/groff/1.23.0/examples/
```

### Les documents du répertoire de ce chapitre

Le sous-répertoire `chapitres/04-groff/groff/references/` contient les articles
fondateurs, et ils se lisent encore :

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
c'est-à-dire au sujet du présent ouvrage, écrit en 1987 par les fondateurs de la
maison d'édition dont on suit le style. Sa version 1.0 est librement
distribuable.

Et les échantillons du même répertoire sont faits pour être compilés :
`groffTutorial.ms` est un aide-mémoire `-ms` qui se compile en une commande,
`template.ms` est un gabarit de CV construit sur `tbl`, `pic1.pic` à `pic5.pic`
et `jumper.pic` couvrent les primitives de `pic`, `fonts.tro` et `page.tro`
tiennent en quelques lignes de requêtes pures, et `install-font.sh` installe une
police.

---

## Note de production

Ce chapitre n'a, pour l'instant, aucune illustration. Le répertoire
`chapitres/04-groff/assets/` ne contient que son `.gitkeep`. Quatre figures sont
à produire, et toutes peuvent l'être avec `pic`, ce qui est de circonstance :

1. **La chaîne de compilation** — `soelim`, `preconv`, `groff`, `gropdf`, avec
   les préprocesseurs en dérivation. Le fichier `pic1.pic` du répertoire de notes
   en est déjà la version anglaise, et peut servir de point de départ.
2. **La généalogie** — RUNOFF 1964, roff, nroff 1971, troff 1973, ditroff 1979,
   groff 1990, groff 1.23 en 2023, avec les préprocesseurs branchés à leurs
   dates.
3. **La boucle de rétroaction** — registres, environnements, diversions,
   trappes, macros, et les flèches qui ferment le cycle. C'est la figure
   centrale du chapitre, celle qui porte la section 4.7.
4. **Le placement d'une note de bas de page** — trois états : la trappe de bas de
   page initiale, la diversion mesurée, la trappe déplacée vers le haut.

Production :

```bash
pic -Tpdf figure.pic | groff -Tpdf > chapitres/04-groff/assets/figure.pdf
```

Le fichier `house.eps` du répertoire de notes pèse 49 Mo et sert d'exemple à
`.PSPIC` dans `groffTutorial.ms`. Il n'a pas sa place dans le livre.



