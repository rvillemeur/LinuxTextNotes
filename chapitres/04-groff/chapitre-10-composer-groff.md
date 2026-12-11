# Chapitre 10 — Composer avec groff

> Brouillon de rédaction. Ce fichier est la source de travail du chapitre ;
> la conversion vers `index.mom` (groff `-mom`) viendra ensuite.

Quand on tape `man ls`, un programme met la page en forme avant de
l'afficher : c'est groff, la version GNU de troff, le formateur de texte écrit
aux Bell Labs dans les premières années d'Unix. On le connaît peu en dehors de
ce rôle, et pourtant il sait faire bien plus que des pages de manuel. À partir
de simples fichiers texte, il compose des rapports, des articles et des
livres, pour l'impression comme pour le terminal. C'est avec lui qu'est
composé ce livre.

Ce chapitre montre ce que groff sait produire et d'où il vient, puis comment
s'en servir : les commandes de base, les trois niveaux de syntaxe de son
langage et les paquets de macros, avec un premier document complet.

---

## 10.1 Ce que groff sait produire

### Les fonctions disponibles

Avec groff et les paquets livrés avec lui, en n'écrivant que du texte brut, on
obtient :

- une page de titre, une table des matières générée automatiquement, des
  en-têtes et pieds de page distincts selon la parité de la page ;
- des titres hiérarchiques numérotés, avec report dans la table des matières
  et liens cliquables dans le PDF ;
- la justification avec césure, selon un dictionnaire par langue, y compris
  pour le français grâce à `hyphen.fr` ;
- les notes de bas de page, qui se renumérotent et se repaginent toutes
  seules, y compris quand une note déborde sur la page suivante ;
- les notes de fin, l'index, les bibliographies ;
- des tableaux avec filets, cellules fusionnées, alignement sur la virgule
  décimale et débordement sur plusieurs pages ;
- des formules mathématiques en notation linéaire, composées selon les règles
  typographiques des mathématiques ;
- des schémas vectoriels décrits par des contraintes géométriques plutôt que
  par des coordonnées absolues ;
- des graphes de données, des diagrammes de molécules chimiques ;
- le dessin vectoriel direct : lignes, arcs, ellipses, polygones remplis,
  épaisseur et couleur de trait ;
- les colonnes, les lettrines, les filets, les encadrés, les blocs flottants
  qui se placent là où il reste de la place ;
- des sorties en PDF, PostScript, HTML, et en texte brut pour un terminal, à
  partir de la *même* source.

Ce dernier point est le plus important. Pour groff, une page de manuel et un
livre imprimé sont le même genre d'objet. La source ne décrit pas une
apparence mais une structure, et c'est le périphérique de sortie qui décide de
l'apparence : c'est la séparation du contenu et du rendu, menée jusqu'au bout.

### Un livre composé avec groff

Ce livre est composé avec groff, avec le paquet de macros `-mom` et une sortie
PDF. Il n'est pourtant pas écrit en langage groff : chaque chapitre est un
fichier Markdown, rédigé avec vi dans un terminal, et un script Perl,
`md2mom.pl`, le traduit en macros `-mom`. La source est une arborescence de
fichiers texte :

```
chapitres/00-avant-propos/avant-propos.md   ← un fichier Markdown par chapitre
chapitres/01-bash/partie-1.md               ← la page d'ouverture d'une partie
chapitres/01-bash/assets/*.pic              ← les figures, décrites en pic
bibliographie.ref                           ← la bibliographie, au format de refer
outils/md2mom.pl                            ← Markdown vers macros -mom
outils/compose.sh                           ← assemble et compose le livre entier
Makefile                                    ← make livre
```

Pour un seul chapitre, une commande suffit :

```bash
outils/md2mom.pl chapitres/99-conclusion/conclusion.md \
    | preconv -e utf8 | groff -mom -p -t -Tpdf > conclusion.pdf
```

Trois programmes reliés par des tubes et une redirection pour le résultat.
Rien dans cette ligne n'est propre à l'édition : c'est la forme habituelle
d'un traitement Unix, décrite dans la première partie. Le livre entier
s'obtient par `make livre`, qui ajoute à cette ligne la table des matières,
l'index et la bibliographie. La section *Tout piloter depuis la ligne de
commande*, au chapitre suivant, décrit cette chaîne.

Tout ce que ce chapitre dit de groff peut donc se vérifier en compilant le
livre.

### Ce que groff ne fait pas

groff a aussi des manques, qu'il vaut mieux connaître dès le départ.

Ses capacités de dessin sont limitées : pas de dégradés, par exemple. Il n'a
pas d'aperçu interactif ni de réglage à la souris. Son algorithme de
justification travaille ligne par ligne et non sur le paragraphe entier, ce
qui le place derrière TeX sur les paragraphes difficiles. Ses messages
d'erreur sont laconiques, l'installation d'une police demande un script, et sa
documentation, très complète, suppose qu'on connaisse déjà le vocabulaire.

La section *Les limites de groff et les autres outils* revient sur chacun de
ces points. groff n'est pas le meilleur outil de composition de 2026. Mais il
montre que du texte brut, transformé par quelques programmes, suffit pour
produire un livre, et il le fait depuis cinquante ans.

---

## 10.2 Généalogie : de RUNOFF à groff 1.23

Comme le télétype pour le terminal dans la partie *Le terminal*, l'histoire de
groff explique sa forme. Elle montre aussi ce que ces outils ont fait avant
les autres, à condition de préciser, à chaque étape, ce qui n'existait pas
encore ailleurs.

![La généalogie de groff : les formateurs au-dessus de l'axe, les
préprocesseurs en dessous](assets/genealogie-groff.png)

### 1964 : RUNOFF et les commandes dans le texte

Jerome Saltzer écrit `RUNOFF` pour le système CTSS du MIT. Tout repose sur une
convention : dans un fichier texte, une ligne qui commence par un point n'est
pas du texte, mais un ordre donné au formateur.

```
.sp 2
.ce
Titre centré
.sp
Et ici du texte ordinaire, que le programme va remplir et
justifier tout seul.
```

Soixante ans plus tard, groff suit toujours cette convention, sans aucune
modification : les lignes ci-dessus se compilent telles quelles.

Deux notions apparaissent avec elle, et nous les utiliserons dans tout le
chapitre.

Le *remplissage* (`fill`) : le formateur ignore les fins de ligne de la source
et accumule les mots jusqu'à ce que la ligne de sortie soit pleine. L'auteur
écrit ses lignes comme il veut, le programme décide des coupures.

La *justification* : une fois la ligne pleine, les espaces sont élargis pour
que le bord droit soit aligné.

Cela semble peu de chose, mais en 1964 c'est considérable : un auteur peut
modifier un paragraphe au milieu du texte sans refaire la mise en page de tout
ce qui suit. Le document devient un flux, et non plus une image.

### 1971 : roff, nroff et le service des brevets

`roff` est le portage du concept sur le Unix naissant. Puis Joseph Ossanna
écrit `nroff` (*new roff*), qui ajoute le pilotage de l'imprimante et les
macros.

Un détail de contexte explique pourquoi la composition de texte tient une
telle place dans Unix. Ken Thompson a commencé le système en 1969 sur un PDP-7
peu utilisé, sans projet officiel. Au début de 1970, pour obtenir une machine
plus puissante, l'équipe propose aux Bell Labs non pas un système
d'exploitation, mais un système d'édition et de mise en forme de texte, et
obtient ainsi un PDP-11. `roff` y est récrit en assembleur et, pendant la
seconde moitié de 1971, trois dactylographes du service des brevets s'en
servent pour préparer les demandes de brevet. Ce service est le premier
utilisateur d'Unix en dehors de l'équipe : la composition de texte a payé la
machine sur laquelle le système a grandi. Dennis Ritchie raconte ces débuts
dans « The Evolution of the Unix Time-sharing System », et Brian Kernighan
dans *UNIX: A History and a Memoir*.

### 1973 : troff et la photocomposeuse CAT

Ossanna écrit `troff` pour piloter une photocomposeuse Graphic Systems CAT,
achetée par le laboratoire. Cette machine expose du texte sur un film à
travers un disque de polices tournant, et ses contraintes matérielles sont
entrées dans le langage pour ne plus en sortir.

Le CAT porte quatre polices à la fois, d'où les quatre positions de montage
que groff conserve par défaut. On peut le vérifier aujourd'hui :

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
aux mêmes places. Dans un terminal, les trois dernières lignes s'affichent
réellement dans leur police, car `grotty` traduit les changements de police en
attributs de terminal.

> **Note.** Les sorties terminal de ce chapitre sont reproduites sans ces
> attributs. Pour obtenir le même texte nu, il y a deux moyens :
> `GROFF_NO_SGR=1 groff -Tascii fichier | col -b`, qui demande l'ancien
> surlignage par retour arrière puis le supprime, ou un filtre sur les
> séquences, `groff -Tutf8 fichier | sed 's/\x1b\[[0-9;]*m//g'`.

Demander la position 5 donne encore, en 2026, `warning: no font mounted at
position 5`.

Le CAT impose aussi des tailles de corps prises dans une liste fixe, et un jeu
de caractères limité. Les noms de requêtes de `troff` font deux caractères,
parce que l'analyseur de l'époque ne lisait pas plus loin. Cette limite survit
dans tous les noms historiques (`.sp`, `.br`, `.ll`, `.in`, `.ad`) et dans les
macros des anciens paquets (`.SH`, `.PP`, `.TH`, `.NH`). GNU troff l'a levée,
ce qui permet au paquet `-mom` d'offrir `.HEADING`, `.FOOTNOTE` et `.PT_SIZE`.

C'est aussi en 1973 qu'apparaît l'idée la plus en avance de l'ensemble, dans
un endroit où l'on ne pense pas à regarder : un fichier de description de
périphérique. troff ne connaît pas le CAT en dur. Au démarrage, il lit un
fichier qui décrit la résolution de la machine, ses polices et la largeur de
chaque caractère, et il calcule toute la mise en page à partir de ces
chiffres.

### 1979-1982 : ditroff et l'indépendance du périphérique

Ossanna avait réécrit troff en C vers 1975 ; il meurt en 1977. Brian Kernighan
reprend le programme et en fait `ditroff` (*device independent troff*).

Le principe est ce qu'on appellerait aujourd'hui une représentation
intermédiaire. troff ne produit plus les octets de commande d'une
photocomposeuse particulière, mais un flux de commandes abstraites, en texte :
« se déplacer à telle position », « écrire ce caractère », « tracer une ligne
jusqu'à tel point ». Un deuxième programme, le *pilote de sortie*, traduit ce
flux pour une machine donnée.

On peut regarder ce flux directement :

```bash
printf 'Bonjour\n' | groff -Z -Tps | head -12
```

L'option `-Z` arrête la chaîne avant le pilote : on voit la sortie de troff
elle-même, en clair.

Grâce à cette séparation, le même fichier source produit aujourd'hui un PDF,
une page HTML ou un affichage dans le terminal : il a suffi d'écrire un pilote
de plus. `grops` pour PostScript, `gropdf` pour PDF, `grotty` pour le
terminal, `grohtml` pour HTML. La source n'a pas changé, et les pilotes des
années 2020 lisent la sortie d'un formateur conçu pour une machine de 1973.

### 1974-1984 : les préprocesseurs et les petits langages

Dans la même décennie, l'équipe des Bell Labs écrit une série de programmes
qui ne mettent rien en page. Ils traduisent une notation spécialisée en code
troff, et se placent en amont dans un tube.

| Année | Programme | Auteurs | Domaine |
|---|---|---|---|
| 1974 | `eqn` | Kernighan, Cherry | formules mathématiques |
| 1976 | `tbl` | Lesk | tableaux |
| 1978 | `refer` | Lesk | références bibliographiques |
| 1982 | `pic` | Kernighan | schémas vectoriels |
| 1984 | `grap` | Bentley, Kernighan | graphes de données |

Les articles d'origine de `eqn` et de `pic`, cités dans la bibliographie,
valent d'être lus au-delà de leur contenu technique : ce sont les premiers textes qui décrivent explicitement la
méthode des *petits langages*. Plutôt que d'ajouter des fonctions à un gros
programme, on écrit un petit langage consacré à un seul domaine, dont le
compilateur produit l'entrée du gros programme.

La section *Les préprocesseurs et les petits langages* détaille ces outils.
Retenons ici la date : `eqn` est de 1974, un an après les tubes, et la méthode
est donc contemporaine du mécanisme qui la rend possible. Il faudra en
revanche douze ans pour que les « petits langages » fassent l'objet d'un
article : Jon Bentley leur consacre sa chronique *Programming Pearls* d'août
1986 dans les *Communications of the ACM*, avec `pic` pour exemple.

### 1990 : groff, une réécriture libre

James Clark écrit GNU troff à partir de zéro, en C++, sans regarder le code
d'AT&T. `groff` est compatible avec ditroff, ajoute beaucoup de fonctions, et
il est libre. Clark est aussi l'auteur d'`expat` et d'une grande partie des
outils SGML et XML des années quatre-vingt-dix, qui posent le même genre de
problème : un format texte structuré, un analyseur, une transformation.

Ce sont les ajouts de groff qui rendent l'outil utilisable aujourd'hui : noms
de requêtes, de registres et de macros de longueur libre ; registres d'état
lisibles depuis le document ; couleurs ; dessin vectoriel étendu ; `.while` et
des expressions conditionnelles complètes ; environnements multiples ; et une
documentation très abondante.

La version actuelle est **groff 1.23.0**, sortie en 2023. C'est celle
qu'utilise ce livre, et celle que décrit le chapitre.

### Ce que ces outils ont apporté en premier

Entre 1964 et 1984, cette lignée d'outils a établi plusieurs principes.

**Le texte brut comme format source.** Il se lit et se modifie avec n'importe
quel éditeur, se compare avec `diff` et se garde sous contrôle de version. Les
traitements de texte des années quatre-vingt ont pris le chemin inverse, avec
des formats binaires propriétaires, et il a fallu une trentaine d'années pour
revenir au texte.

**La séparation du contenu et du rendu.** L'auteur écrit « ceci est un titre
de niveau deux », et non « ceci est en Helvetica quatorze gras ». L'apparence
est décidée ailleurs, dans un fichier de style qu'on modifie sans toucher au
texte. C'est le même argument qui a fait adopter CSS en 1996.

**L'indépendance du périphérique.** Une représentation intermédiaire, et des
pilotes interchangeables en bout de chaîne.

**La composition par petits langages.** Un langage par domaine, enchaînés par
tube, chacun ne sachant rien des autres.

**Un langage de macros programmable.** Variables, conditionnelles, boucles,
procédures à arguments. L'auteur peut construire ses propres abstractions.

**La description par contraintes.** Avec `pic`, on écrit « une flèche depuis
la droite de cette boîte vers le haut de ce cercle », et non deux paires de
coordonnées. Le programme résout la géométrie.

Aucun de ces six principes n'allait de soi à l'époque. Tous sont devenus des
évidences, et chacun a été réinventé au moins une fois sous un autre nom.
C'est en ce sens précis que ces outils étaient en avance : pas seulement
anciens et respectables, mais justes avant les autres, et pour de bonnes
raisons.

---

## 10.3 Les commandes de base

Passons à la pratique.

### Vérifier l'installation

La plupart des distributions installent un groff minimal, parce que les pages
de manuel en dépendent, mais ce minimum ne suffit pas pour produire des PDF.
Sur Fedora et les distributions de la famille Red Hat :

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
toujours, mais la présence du périphérique de sortie et du paquet de macros
dont on a besoin :

```bash
ls /usr/share/groff/*/font/            # devps, devpdf, devutf8…
ls /usr/share/groff/*/tmac/ | grep -E 'mom|^s\.tmac'
```

Si `devpdf` manque, `groff -Tpdf` échoue avec `cannot load 'DESC' description
file for device 'pdf'`. Si `mom.tmac` manque, `-mom` échoue. Ces deux fichiers
arrivent avec le paquet complet, pas avec le socle.

### La forme générale de l'appel

```bash
groff [préprocesseurs] -m<paquet> -T<périphérique> source > sortie
```

Il n'y a que trois choix à faire : les préprocesseurs, le paquet de macros, le
périphérique de sortie.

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

groff écrit sur la sortie standard. Sans redirection, il affiche du PostScript
ou du PDF binaire dans le terminal, ce qui n'est jamais ce qu'on voulait.

### Les options utiles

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

Les options `-t -e -p -R -k -s` ne font que construire le tube à votre place :
`groff -t -e -ms f.ms` et `tbl f.ms | eqn | groff -ms` donnent le même
résultat. La forme explicite reste utile quand on veut examiner un étage, ou
insérer un programme que groff ne connaît pas. L'ordre de ces étages, et le
piège d'encodage qu'il cache, sont décrits dans la section *L'ordre de la
chaîne* du chapitre suivant.

### Lire le journal

La sortie d'erreur est le seul endroit où groff signale un problème. Il faut
l'envoyer dans un fichier, et lire ce fichier :

```bash
groff -ww -mom livre.mom -Tpdf > livre.pdf 2>groff.log
grep -vE '^$' groff.log | head -40
```

Les messages ont la forme `troff:fichier:ligne: warning: …`, que comprend tout
outil habitué aux erreurs de compilation, y compris la liste d'erreurs d'un
éditeur. Voici les plus fréquents :

| Message | Cause habituelle |
|---|---|
| `cannot break line` | mot ou bloc plus large que la longueur de ligne |
| `can't find special character` | caractère absent de la police du périphérique |
| `no font mounted at position N` | `.ft N` au-delà des quatre positions par défaut |
| `macro 'X' not defined` | paquet de macros oublié, ou faute de frappe ; n'apparaît qu'avec `-ww` |
| `cannot select font 'X'` | nom de police inconnu du périphérique |
| `warning: table wider than line width` | tableau à réduire, ou `.ll` à élargir |

Un avertissement ignoré finit toujours par poser problème, et au plus mauvais
moment : une figure décalée de trois pages, une note de bas de page disparue.
Il vaut mieux compiler après chaque section écrite et ramener le journal à
zéro ligne.

### Une boucle de travail

groff compile un livre entier en une fraction de seconde, ce qui permet une
boucle de travail très courte. Voici trois façons de l'organiser :

```bash
# Recompilation à chaque sauvegarde, avec entr
ls *.mom chapitres/*/*.mom | entr -c make

# Même chose avec make, cible watch du projet
make watch

# Depuis vim, à l'enregistrement
au BufWritePost *.mom !make
```

Avec un lecteur de PDF qui recharge le fichier quand il change, comme
`zathura` ou `evince`, on obtient un aperçu mis à jour au fil de l'écriture,
sans aucun composant graphique dans la chaîne.

---

## 10.4 Trois niveaux de syntaxe

Ce qui gêne le plus pour lire une source groff, ce n'est pas le nombre de
commandes, mais le fait qu'il en existe trois sortes, qui se ressemblent sans
être du même niveau. Une fois qu'on sait les distinguer, on ne se contente
plus de recopier des exemples : on lit la source.

### Niveau 1 : les requêtes

Une *requête* est une instruction native de troff. Elle s'écrit en minuscules,
historiquement sur deux caractères, en colonne 1, précédée d'un point.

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
base du périphérique. Les valeurs relatives, comme `+4n` ou `-2v`,
s'appliquent à l'état courant. C'est l'équivalent d'un langage assembleur pour
la mise en page.

Variante utile : une apostrophe à la place du point, `'br`, donne une requête
*sans rupture*. La différence concerne la ligne en cours de composition, et
sert surtout dans l'écriture des macros.

Pour fixer les idées, voici un document complet qui n'utilise que des
requêtes :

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

Tout le reste de groff repose sur ces requêtes.

### Niveau 2 : les macros

Une *macro* s'appelle exactement comme une requête : un point en colonne 1, un
nom, des arguments. La différence tient à son origine et non à sa syntaxe : la
macro est définie en langage groff, par un paquet ou par vous, alors que la
requête est intégrée au programme.

```
.SH "Introduction"          titre de section, paquet -man
.PP                         nouveau paragraphe, -ms et -man
.B "mot"                    gras, -man
.IP \[bu] 2                 élément de liste à puce, -man
.HEADING 1 "Chapitre"       titre de niveau 1, -mom
.FOOTNOTE                   ouverture d'une note de bas de page, -mom
```

Par convention, les macros s'écrivent en majuscules et les requêtes en
minuscules. Ce n'est qu'une convention : groff distingue la casse, et `.PP`,
`.pp` et `.Pp` sont trois macros différentes, qui peuvent coexister. Rien
n'empêche non plus de définir `.sp` et de masquer la requête, ce qui est un
vrai piège, sur lequel revient la section *Écrire ses propres macros*, en
annexe.

Appeler une macro de paquet sans charger le paquet est l'erreur de débutant la
plus fréquente. Avec l'option `-ww`, groff signale `macro 'PP' not defined` ;
sans elle, rien n'est signalé. Le texte continue comme si de rien n'était, et
on obtient un document sans structure.

### Niveau 3 : les séquences d'échappement

Une *séquence d'échappement* commence par `\` et se place *dans* le texte,
n'importe où sur la ligne. Elle agit sans interrompre le flux.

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

Le `\&` règle un problème qu'on rencontre tôt. Une ligne de texte qui commence
par un point est interprétée comme une requête. Pour écrire un texte qui
commence vraiment par un point, on le fait précéder de ce caractère de largeur
nulle :

```
\&... et la suite de la phrase.
```

### Structure et flux

Une règle permet de s'y retrouver :

> Un point en colonne 1 commande la *structure* ; un antislash dans le texte
> commande le *flux*.

Les requêtes et les macros agissent entre les lignes : elles décident des
blocs, des blancs, des ruptures, des pages. Les échappements agissent à
l'intérieur d'une ligne : ils décident des caractères, des polices locales,
des largeurs, des déplacements.

En pratique, pour changer quelque chose *au milieu d'une phrase*, on cherche
un échappement ; pour changer quelque chose *entre deux paragraphes*, une
requête ou une macro. Se tromper de niveau donne des résultats
incompréhensibles : un `.sp` au milieu d'une phrase coupe la ligne et ouvre un
blanc au milieu du paragraphe.

### Les registres

Il existe deux sortes de variables, avec deux syntaxes.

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

La requête `.af` change le format d'affichage d'un registre : `.af CHAPITRE i`
l'affiche en chiffres romains minuscules, `A` en lettres majuscules. C'est
ainsi que les paquets numérotent en romain les pages liminaires.

groff expose aussi, en lecture seule, des dizaines de registres qui décrivent
son propre état : `\n[.ll]` la longueur de ligne, `\n[nl]` la position
verticale courante, `\n[%]` le numéro de page. Ce sont eux qui permettent à
une macro de prendre des décisions ; l'annexe *Les mécanismes internes de
groff* leur est consacrée.

---

## 10.5 Les paquets de macros

Personne n'écrit un livre avec des requêtes. On travaille au niveau 2 : un
*paquet de macros* fournit le vocabulaire du document (titre, paragraphe,
liste, note, figure) et se charge de la mise en page.

Un paquet de macros est un simple fichier de code groff, nommé `nom.tmac` et
rangé dans `/usr/share/groff/<version>/tmac/`. L'option `-mnom` le charge. Il
n'y a aucune différence de nature entre un paquet livré avec groff et celui
qu'on écrit soi-même (voir la section *Écrire ses propres macros*, en
annexe).

### Les cinq paquets courants

**`-man`** et **`-mdoc`** servent aux pages de manuel, et à rien d'autre.
`-man`, le plus ancien, décrit la présentation : `.TH`, `.SH`, `.B`, `.IP`.
`-mdoc` vient de BSD et décrit le sens : on y écrit `.Fl` pour une option,
`.Ar` pour un argument, `.Fn` pour une fonction. `-mdoc` est plus riche, mais
`-man` est partout. Aucun des deux ne connaît les chapitres, la table des
matières ou les notes de bas de page : ce ne sont pas des paquets pour écrire
un livre.

**`-ms`** est le paquet classique pour les documents longs. Il date des Bell
Labs, il est documenté dans `man groff_ms`, solide, et stable depuis cinquante
ans. Son vocabulaire est court et facile à retenir :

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

Un document `-ms` complet tient en une trentaine de lignes : un titre, un
auteur, deux sections numérotées, des paragraphes, une liste et une note de
bas de page. Voici sa source, `rapport.ms`, suivie de la page qu'il produit :

```ms
.TL
Rapport d'avancement
.AU
Renaud de Villemeur
.NH 1
Contexte
.PP
Ce premier paragraphe reçoit un alinéa. La césure et la
justification sont assurées par le paquet de macros.\**
.FS
Une note de bas de page, numérotée et placée par -ms.
.FE
.PP
Le second paragraphe annonce une liste :
.IP \(bu 2
une source en texte brut ;
.IP \(bu
une commande pour la composer ;
.IP \(bu
un PDF prêt à imprimer.
.NH 2
Détail
.PP
Une sous-section, numérotée 1.1 sans intervention de l'auteur.
```

Une seule commande compose le document :

```bash
groff -k -ms -mfr -Tpdf rapport.ms > rapport.pdf
```

`-k` convertit les caractères accentués (voir la section *L'ordre de la
chaîne* au chapitre suivant), `-ms` charge le paquet de macros et `-mfr` les
règles de césure du français. La page ci-dessus a été composée au format A6,
avec des marges réduites en conséquence.

Quelques détails de la source méritent un mot. Les lignes de texte ne
correspondent pas aux lignes de la page : groff remplit et justifie les
paragraphes lui-même, et l'on peut couper ses lignes source où l'on veut, par
exemple après chaque phrase, ce qui donne des différences `git` lisibles.
`\**` place l'appel de note et le numérote ; le texte de la note, entre `.FS`
et `.FE`, descend en bas de la page. `.IP` ouvre un paragraphe en retrait
avec une étiquette, ici une puce, `\(bu`, sur deux cadratins. Les numéros
de section, `1.` et `1.1.`, viennent de `.NH`, sans que l'auteur les écrive.

Le défaut de `-ms` n'est pas technique mais pratique : son interface a
cinquante ans. Les noms font deux lettres, et les réglages passent par des
registres aux noms obscurs (`PS` pour le corps, `VS` pour l'interligne, `LL`
pour la longueur de ligne, `FM` pour la marge basse), qu'il faut fixer *avant*
le premier appel de macro, faute de quoi ils sont ignorés.

**`-mm`** est l'autre paquet d'AT&T, conçu pour les notes de service. Il est
plus riche que `-ms` pour les listes et la numérotation, mais sa documentation
GNU est incomplète, il n'a presque plus d'utilisateurs, et on trouve peu
d'exemples. Il n'y a guère de raison de le choisir pour un nouveau projet.

**`-me`** est le paquet de Berkeley, contemporain de `-ms`. En voici un petit
exemple :

```
.(c
.b hello
.i world!
.)c
```

Les noms de macros de `-me` empruntent à la ponctuation : `.(c` ouvre un bloc
centré, `.)c` le ferme. C'est ingénieux, mais difficile à lire. Comme `-mm`,
il a surtout un intérêt historique.

**`-mom`** est le paquet moderne, écrit par Peter Schaffter à partir de 1999
et livré avec groff depuis. C'est celui qu'utilise ce livre, et le choix le
plus simple pour un nouveau document long.

### Pourquoi `-mom`

D'abord, son vocabulaire. Les noms de macros sont des mots ordinaires, et les
réglages se font par des macros, pas par des registres à fixer au bon moment :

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

Ensuite, ce qu'il fournit en standard et qu'il faut construire à la main avec
`-ms` : table des matières avec liens PDF cliquables, notes de fin, index,
colonnes, lettrines, encadrés, numérotation des lignes, listes imbriquées,
en-têtes et pieds de page paramétrables, césure par langue.

Enfin, et c'est souvent ce qui décide, sa documentation. `-mom` est accompagné
d'un manuel HTML complet et d'un PDF de plusieurs centaines de pages, rédigés
par son auteur, avec des exemples qui compilent. C'est rare pour un paquet de
macros groff.

Une macro de `-mom` est à connaître dès le début, car elle détermine tout le
reste : `.PRINTSTYLE`. En `TYPESET`, `-mom` compose pour l'impression, avec
des polices proportionnelles, la justification et des corps variables. En
`TYPEWRITE`, il compose en chasse fixe et en double interligne, comme un
manuscrit tapé à la machine. La même source produit les deux : la séparation
du contenu et du rendu tient ici en une macro.

### Les défauts de `-mom`

`-mom` a aussi ses défauts, et la composition de ce livre en a rencontré
plusieurs. En voici deux.

La macro `.DATE` ne fonctionne pas avec `DOCTYPE DEFAULT` dans `-mom` 1.23.0 :
elle est prévue pour `DOCTYPE LETTER`, et son appel ouvre la diversion
`LETTERHEAD1` sans la refermer, ce qui avale tout le document. On obtient un
PDF vide, sans message d'erreur.

`-mom` ne sait pas souligner un titre qui tient sur deux lignes : le filet
barre la seconde ligne au lieu de passer dessous. Les titres de chapitre de ce
livre sont soulignés, et les plus longs ont donc demandé une petite macro de
plus, qui mesure la plus longue des deux lignes et trace le filet elle-même.

Ces contournements sont expliqués en commentaire dans la source, à l'endroit
exact où ils s'appliquent. La méthode vaut au-delà de groff : quand un outil
impose un compromis, le commentaire se place là où quelqu'un se posera la
question, et non dans un fichier de notes séparé.

### Lire le code des paquets

Pour comprendre un paquet, le mieux est de lire son code. Les sources sont
là :

```bash
ls /usr/share/groff/1.23.0/tmac/
less /usr/share/groff/1.23.0/tmac/s.tmac       # -ms,  2 177 lignes
less /usr/share/groff/1.23.0/tmac/om.tmac      # -mom, 24 571 lignes
```

Attention au nom : `mom.tmac` n'est qu'un fichier de trois lignes, qui charge
`om.tmac` avec `.do mso`. C'est ce dernier, 24 571 lignes, qui contient le
paquet. `s.tmac` fait 2 177 lignes de groff lisible et bien commenté, et c'est
le meilleur cours de programmation groff disponible. On y découvre les
conventions de nommage internes du paquet : le préfixe `@` pour les macros
privées (`@NH`, `@AU`, `@error`), et des espaces de noms en suffixe pour les
registres : `nh*hl` pour le niveau de titre courant, `pg@bottom` pour la
trappe de bas de page, `fn@div` pour la diversion des notes, `kp@div!0` pour
la file des flottants. Tous les noms étant globaux, ces préfixes évitent les
conflits entre paquets ; l'annexe *Les mécanismes internes de groff* y revient
à la section *Il n'y a pas de portée locale*.

Avec un paquet de macros et une commande, on a désormais de quoi composer un
document complet, du rapport de quelques pages au livre. Le chapitre suivant
décrit les programmes qui s'assemblent autour du formateur : les
préprocesseurs pour les tableaux, les formules et les schémas, le dessin, et
la chaîne de fabrication qui produit ce livre.

---

## Note de production

Tous les exemples de ce chapitre ont été exécutés avec groff 1.23.0 installé
dans le conteneur de rédaction, pilote `gropdf` compris, ainsi que `soelim`,
`preconv`, `tbl`, `pic`, `eqn`, `refer` et `chem`. Les numéros de version et
les sorties citées sont donc ceux de cette installation.

Le chapitre n'a aucune illustration et n'en demande pas : ses figures sont
les blocs de code eux-mêmes. Les figures de la partie sont listées dans la
note de production du chapitre *La chaîne de composition autour de groff*.

L'arbre et la commande de la section *Un livre composé avec groff* décrivent
la chaîne réelle (Markdown, `md2mom.pl`, `make livre`), mise à jour le
11 décembre 2026 ; la commande d'un chapitre seul a été exécutée.
