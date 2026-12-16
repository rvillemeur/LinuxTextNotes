# Chapitre 4 — Le texte, les filtres et les motifs

> Brouillon de rédaction. Ce fichier est la source de travail du chapitre ;
> la conversion vers `index.mom` (groff `-mom`) viendra ensuite.

Quels shells les comptes de cette machine utilisent-ils ?

```bash
cut -d: -f7 /etc/passwd | sort | uniq -c | sort -rn
```

`cut` extrait le septième champ de chaque ligne, `sort` regroupe les valeurs
identiques, `uniq -c` les compte, et le second `sort` met les plus fréquentes
en tête. Aucun de ces programmes ne sait ce qu'est un shell ni un compte : ils
lisent des lignes de texte sur leur entrée standard et en écrivent sur leur
sortie standard. Ce chapitre décrit cette convention, les filtres les plus
courants, et les expressions régulières qu'utilisent `grep`, `sed` et
`awk`.

---

## 4.1 Le texte comme interface commune

### Le tube ne transporte que des octets

Le tube `|` vu dans la partie précédente est un mécanisme très simple. Il
relie la sortie standard d'un processus à l'entrée standard d'un autre et
transporte des octets, sans rien savoir de leur sens : il ne connaît ni type,
ni schéma, ni encodage, ni enregistrement, ni champ.

C'est grâce à cette simplicité que n'importe quel programme peut s'y brancher.
Il lui suffit de lire sur l'entrée standard et d'écrire sur la sortie
standard, sans bibliothèque à lier, ni interface à implémenter, ni version de
protocole à négocier. Un programme écrit cette année en Rust peut ainsi lire
la sortie d'un programme écrit en C en 1979.

En contrepartie, **chaque étage du pipeline doit analyser le texte à
nouveau**. `sort` reçoit des lignes et doit les découper pour trier sur la
troisième colonne ; `awk` reçoit les mêmes lignes et les découpe une deuxième
fois ; `cut` les découperait une troisième. Rien ne garantit d'ailleurs que
les trois outils découpent de la même façon. La section *Texte ou objets typés : bash et PowerShell* revient sur ce coût.

### Les conventions d'un filtre

Les outils de ce chapitre sont presque tous des **filtres**, qui respectent
quatre conventions :

1. il lit son entrée sur **stdin**, ou dans les fichiers passés en arguments ;
2. il écrit son résultat sur **stdout** ;
3. il écrit ses diagnostics sur **stderr**, pour ne pas polluer le résultat ;
4. il rend un **code de retour** : 0 si tout va bien, autre chose sinon.

Un filtre se comporte de la même façon qu'on lui passe un fichier en argument
ou qu'il lise un tube, comme on peut le vérifier :

```bash
wc -l fichier.txt          # argument
wc -l < fichier.txt        # redirection
cat fichier.txt | wc -l    # tube
```

Les trois formes donnent le même nombre ; avec un argument, `wc` affiche en
plus le nom du fichier.

Quelques outils s'écartent de ces conventions, et ce sont justement ceux qui
posent problème dans un pipeline. `tr` ne lit que l'entrée standard et refuse
les noms de fichiers en argument. `xargs` traite son entrée comme des
arguments et non comme des données. `find` ne lit rien et produit un flux. Une
bonne partie des pipelines qui ne fonctionnent pas viennent de ces exceptions.

### Les outils disponibles

Une distribution Linux ordinaire fournit les outils suivants. La plupart sont
déjà installés. Ils viennent de quelques paquets : `coreutils`, `findutils`,
`diffutils`, `grep`, `sed`, `gawk`, `util-linux` et `less` pour l'essentiel,
`binutils` pour `strings` et `vim` pour `xxd`. `patch` vient d'un paquet
séparé, généralement présent mais pas toujours, et `hunspell` demande en plus un
dictionnaire (`hunspell-fr` pour le français), qui n'est jamais installé par
défaut.

| Outil | Ce qu'il fait |
|---|---|
| `cat` | concatène des fichiers sur la sortie standard |
| `head`, `tail` | début et fin d'un flux ; `tail -f` suit un fichier qui grandit |
| `less` | affiche page par page, sans tout charger en mémoire |
| `wc` | compte lignes, mots, caractères, octets |
| `nl` | numérote les lignes, avec plus de contrôle que `cat -n` |
| `cut` | extrait des colonnes, par champ ou par position de caractère |
| `paste` | colle des fichiers côte à côte en colonnes |
| `join` | jointure de deux fichiers triés sur un champ commun |
| `sort` | trie, par texte, par nombre, par version, par taille |
| `uniq` | supprime ou compte les lignes consécutives identiques |
| `tr` | traduit, supprime ou comprime des caractères |
| `fmt`, `fold` | reformate en paragraphes, ou coupe à largeur fixe |
| `column` | aligne un flux en colonnes ou en table |
| `expand`, `unexpand` | convertit tabulations en espaces et inversement |
| `tee` | duplique un flux vers un fichier et vers la suite du tube |
| `xargs` | transforme un flux en arguments de commande |
| `grep` | garde ou rejette les lignes selon un motif |
| `sed` | éditeur de flux : substitue, supprime, insère |
| `awk` | langage de traitement d'enregistrements et de champs |
| `diff`, `comm`, `cmp` | compare deux fichiers, par lignes, par ensembles, par octets |
| `patch` | applique un `diff` |
| `iconv` | convertit d'un encodage vers un autre |
| `strings`, `od`, `xxd` | lit le texte, l'octal et l'hexadécimal d'un binaire |
| `hunspell` | vérifie l'orthographe, dictionnaires `fr_FR` inclus |

Combinés, ces trente et un programmes couvrent la plupart des besoins pour
lesquels on ouvrirait un tableur ou on écrirait un petit script Python.

### La forme d'un pipeline

Un pipeline bien construit a généralement une forme en entonnoir :

![Un pipeline en entonnoir : produire, réduire, transformer, agréger, présenter](assets/entonnoir-pipeline.png)

Le pipeline classique d'analyse de journal en est un exemple :

```bash
grep "Accepted" /var/log/secure \
  | awk '{print $11}' \
  | sort \
  | uniq -c \
  | sort -rn \
  | head -10
```

Chaque étage a un rôle. `grep` **réduit** : il élimine le plus tôt possible
les lignes inutiles, ce qui allège tout ce qui suit. `awk` **transforme** : il
ne garde que le champ qui nous intéresse. `sort` prépare, `uniq -c`
**agrège**, `sort -rn` classe, `head` **présente**.

L'ordre compte. Filtrer avant de trier, c'est trier moins de lignes. Trier
avant `uniq` est obligatoire, puisque `uniq` ne compare que des lignes
voisines. Et `head` vient en dernier, car il est inutile de mettre en forme
dix mille lignes pour n'en montrer que dix.

> **Note.** Réduire tôt et agréger tard a un effet direct sur les
> performances. Sur un journal de plusieurs gigaoctets, la différence entre
> `grep | sort` et `sort | grep` se compte en minutes. Le tube n'optimise rien :
> il n'y a pas de planificateur de requêtes, c'est à vous d'ordonner les
> étages.

### Le tampon, les codes de retour, le parallélisme

Le tube a un tampon : le noyau alloue en général 64 Kio par tube. Un
programme qui écrit peu continue donc à tourner alors que rien n'apparaît
encore à l'écran. La bibliothèque C ajoute un second tampon : elle écrit par
blocs quand sa sortie n'est pas un terminal, et ligne par ligne quand c'en est
un. D'où l'effet bien connu : `commande | grep motif` semble bloqué pendant
une minute, puis affiche tout d'un coup. Pour l'éviter, on force l'écriture
ligne par ligne :

```bash
tail -f journal.log | grep --line-buffered "ERREUR"
commande_bavarde | stdbuf -oL grep "ERREUR"
```

Le tube ne transmet pas les codes de retour, sauf si on le demande : un
pipeline renvoie par défaut le code du *dernier* étage. Si `grep` échoue au
premier étage mais que `wc -l` réussit, le pipeline réussit. C'est pour cela
que la section *Le filet de sécurité : `set -euo pipefail`* recommandait cette
option, et que `${PIPESTATUS[@]}` existe.

Enfin, les processus d'un pipeline s'exécutent tous en même temps. Quand
`head -3` s'arrête, le producteur en amont reçoit `SIGPIPE` et se termine
(voir la section *Les signaux*). Un autre piège tient à l'ordre
des opérations : on ne peut pas écrire dans le fichier qu'on est en train de
lire.

```bash
sort fichier.txt > fichier.txt      # DÉTRUIT fichier.txt
sort fichier.txt > tmp && mv tmp fichier.txt   # correct
sort -o fichier.txt fichier.txt     # correct : sort gère le cas
```

Le shell ouvre la redirection, et vide donc le fichier, avant que `sort` ne
commence à lire : le contenu est perdu avant la première ligne. `sed -i` et
`sort -o` contournent ce piège en écrivant d'abord dans un fichier temporaire.

---

## 4.2 Les filtres courants

Cette section sert aussi de référence : chaque outil y est présenté par ses
usages les plus utiles, puis par ses pièges.

### Lire et découper : `cat`, `head`, `tail`, `less`

`cat` concatène des fichiers ; son nom vient de l'anglais *concatenate*.

```bash
cat fichier.txt                     # afficher
cat partie1.txt partie2.txt > tout.txt   # concaténer
cat -n fichier.txt                  # numéroter les lignes
cat -A fichier.txt                  # montrer les caractères invisibles
cat -s fichier.txt                  # comprimer les lignes vides répétées
```

`cat -A` rend visibles les caractères invisibles : il affiche `$` en fin de
ligne, `^I` pour une tabulation et `^M` pour un retour chariot. Un fichier
venu de Windows se reconnaît tout de suite, ses lignes se terminant par `^M$`.

`head` et `tail` affichent le début et la fin d'un fichier. `tail -n +N`,
moins connu, affiche tout à partir de la ligne N : c'est la façon correcte
d'ignorer l'en-tête d'un CSV.

```bash
head -n 20 fichier.txt              # 20 premières lignes
tail -n 20 fichier.txt              # 20 dernières
tail -n +2 donnees.csv              # tout sauf la ligne d'en-tête
head -c 100 fichier.bin             # 100 premiers octets
```

`tail -f` suit un fichier qui grandit, et `tail -F` résiste en plus à la
rotation des journaux : quand le fichier est recréé sous le même nom, `-F` le
retrouve, alors que `-f` reste attaché à l'ancien fichier. Sur un serveur, il
faut donc préférer `-F`.

`less` est le *pager* : il n'affiche qu'une page et ne charge pas tout le
fichier, ce qui le rend utilisable sur un journal de dix gigaoctets.

| Touche | Action |
|---|---|
| `Espace`, `f` | page suivante |
| `b` | page précédente |
| `g`, `G` | début, fin du fichier |
| `/motif`, `?motif` | chercher vers le bas, vers le haut |
| `n`, `N` | occurrence suivante, précédente |
| `&motif` | n'afficher *que* les lignes correspondantes |
| `F` | suivre le fichier, comme `tail -f` |
| `q` | quitter |

`&motif` est sans doute la fonction la plus utile de `less` : elle agit comme
un `grep` interactif, qu'on annule d'une touche. `F` transforme `less` en
`tail -f`, avec en plus la possibilité d'interrompre le suivi pour remonter
dans le fichier.

> **Note.** `less` est aussi le visualiseur par défaut de `man`, de `git log`
> et de `systemctl status`. La variable `LESS` configure tout cela d'un coup ;
> `LESS=-FRX` est un choix courant : quitter si le contenu tient sur un écran,
> interpréter les couleurs, ne pas effacer l'écran en sortant.

### Compter : `wc`

```bash
wc fichier.txt          # lignes, mots, octets
wc -l fichier.txt       # lignes
wc -w fichier.txt       # mots
wc -c fichier.txt       # octets
wc -m fichier.txt       # caractères
```

La différence entre `-c` et `-m` est le premier piège lié à Unicode :

```bash
echo "café" | wc -c     # 6
echo "café" | wc -m     # 5
```

Quatre lettres et un saut de ligne font cinq caractères, mais `é` occupe deux
octets en UTF-8, d'où six octets. Dans la suite du chapitre, « caractère » et
« octet » désignent deux choses différentes, et nous signalons les outils qui
les confondent.

Deuxième piège : `wc -l` compte les **sauts de ligne**, pas les lignes. Un
fichier dont la dernière ligne n'est pas terminée par `\n` est compté une
ligne de moins qu'on ne croit.

```bash
printf 'a\nb' | wc -l   # 1, alors qu'on voit deux lignes
```

C'est conforme à POSIX, qui définit une ligne comme une suite de caractères
*terminée* par un saut de ligne. `awk` donnera pourtant `NR` égal à 2, parce
qu'il traite le dernier fragment comme un enregistrement. Chacun applique sa
propre définition, et c'est à vous de choisir celle qui convient.

### Extraire des colonnes : `cut`

```bash
cut -d':' -f1 /etc/passwd      # premier champ
cut -d':' -f1,7 /etc/passwd    # champs 1 et 7
cut -d':' -f1-3 /etc/passwd    # champs 1 à 3
cut -c1-10 fichier.txt         # dix premiers caractères
cut -d':' -f2 --complement /etc/passwd   # tout sauf le champ 2
```

`cut` est rapide et suffit pour les formats à séparateur unique, comme
`/etc/passwd`. Il a cependant deux limites.

**Un séparateur répété crée des champs vides.**

```bash
echo "a  b  c" | cut -d' ' -f2    # vide
echo "a  b  c" | awk '{print $2}' # b
```

Avec deux espaces entre `a` et `b`, le champ 2 est la chaîne vide. `awk`, lui,
traite par défaut toute suite d'espaces et de tabulations comme un seul
séparateur, ce qui correspond presque toujours à ce qu'on attend d'un texte
aligné à la main. Avec `cut`, il faut d'abord comprimer les espaces :

```bash
echo "a  b  c" | tr -s ' ' | cut -d' ' -f2    # b
```

**`cut` ne peut pas réordonner les champs.** `cut -f3,1` affiche les champs
dans l'ordre du fichier, pas dans l'ordre demandé. Pour changer l'ordre des
colonnes, il faut `awk`.

### Coller et joindre : `paste`, `join`

`paste` colle des fichiers côte à côte, ligne par ligne :

```bash
paste noms.txt ages.txt           # séparés par une tabulation
paste -d',' noms.txt ages.txt     # séparés par une virgule
paste -sd',' noms.txt             # aplatir une colonne en une ligne
```

La forme `-sd','` est la plus utile : elle transforme une colonne en liste
séparée par des virgules, pratique pour construire l'argument d'une autre
commande. C'est l'équivalent de `tr '\n' ','`, sans la virgule finale.

`join` est une jointure relationnelle sur un champ commun. Elle exige que les
deux fichiers soient **triés sur la clé** :

```bash
join employes.txt salaires.txt       # jointure interne
join -a1 employes.txt salaires.txt   # jointure externe à gauche
join -1 2 -2 1 fich1 fich2           # clé en champ 2 à gauche, 1 à droite
join -t',' -o 1.1,2.3 a.csv b.csv    # CSV, colonnes de sortie choisies
```

Comme le tri est obligatoire, on l'associe souvent à la substitution de
processus vue dans le chapitre *Redirections et tubes* :

```bash
join <(sort employes.txt) <(sort salaires.txt)
```

En pratique, on utilise peu `join` : une seule clé, un tri obligatoire et une
sortie difficile à contrôler. Dès que les données sont un peu irrégulières, on
écrit la même jointure en une ligne d'`awk`, sans tri :

```bash
awk 'NR==FNR { sal[$1]=$2; next } $1 in sal { print $2, sal[$1] }' \
    salaires.txt employes.txt
```

Nous reverrons cette construction dans le chapitre consacré à `awk`, dont
c'est l'un des idiomes les plus utiles. `join` reste pratique dans un script
qui doit être strictement portable, ou sur des fichiers déjà triés, comme deux
journaux horodatés.

### Trier : `sort`

`sort` sait faire bien plus qu'un tri alphabétique :

```bash
sort fichier.txt           # ordre du jeu de caractères et de la locale
sort -r fichier.txt        # décroissant
sort -n nombres.txt        # numérique
sort -g nombres.txt        # numérique général, accepte 1e-3
sort -h tailles.txt        # tailles humaines : 2K < 500M < 1G
sort -V versions.txt       # numéros de version : v1.2 < v1.9 < v1.10
sort -u fichier.txt        # dédoublonne
sort -s -k2 fichier.txt    # tri stable sur le champ 2
sort -t',' -k3,3n a.csv    # CSV, champ 3, numérique
sort -z                    # enregistrements séparés par NUL
```

Certaines de ces options évitent d'écrire un script.

Le tri numérique, d'abord. Sans `-n`, `sort` compare des chaînes, et `"10"`
passe avant `"9"` parce que `1` précède `9` :

```
$ printf '9\n10\n100\n' | sort
10
100
9
$ printf '9\n10\n100\n' | sort -n
9
10
100
```

`-V` comprend les numéros de version. C'est le seul outil standard qui sache
que `v1.10` est postérieur à `v1.9` :

```
$ printf 'v1.10\nv1.9\nv1.2\n' | sort -V
v1.2
v1.9
v1.10
```

`-h`, enfin, comprend les suffixes de `du -h` et de `ls -lh` :

```
$ printf '2K\n1G\n500M\n' | sort -h
2K
500M
1G
```

La syntaxe de `sort -k` est trompeuse : `-k2` ne veut pas dire « le champ 2 »,
mais « du champ 2 jusqu'à la fin de la ligne ». Pour trier sur le champ 2
seul, il faut écrire `-k2,2`. D'où un bogue discret : `sort -k2 -n` sur trois
colonnes trie sur la concaténation des colonnes 2 et 3, ce qui donne parfois
le bon résultat, et parfois non.

```bash
sort -k2,2n fichier.txt       # champ 2, numérique, sans ambiguïté
sort -k3,3nr -k1,1 fichier.txt  # champ 3 décroissant, puis champ 1 croissant
```

> **Note sur la locale.** L'ordre de tri dépend de la variable `LC_COLLATE`.
> En locale française, `sort` ignore largement la casse et les accents : il
> place `Avion` avant `banane`, et `École` ou `évier` à leur place
> alphabétique. En locale `C`, il compare des codets : toutes les majuscules
> passent avant les minuscules, et les mots accentués se retrouvent après
> `zèbre`. Un script qui a besoin d'un ordre reproductible, pour comparer deux
> listes triées avec `diff` ou calculer une somme de contrôle sur un fichier
> trié, doit donc forcer `LC_ALL=C`, qui est en plus nettement plus rapide. Un
> affichage destiné à un lecteur humain doit au contraire garder la locale de
> l'utilisateur.

### Dédoublonner et compter : `uniq`

`uniq` ne compare que des lignes **voisines**. Cette restriction lui permet de
traiter un flux de taille illimitée sans le garder en mémoire, mais elle
oblige à trier avant.

```bash
sort fichier.txt | uniq        # dédoublonnage complet
sort fichier.txt | uniq -c     # avec le nombre d'occurrences
sort fichier.txt | uniq -d     # seulement les lignes en doublon
sort fichier.txt | uniq -u     # seulement les lignes uniques
sort fichier.txt | uniq -i     # en ignorant la casse
uniq -f1 fichier.txt           # ignorer le premier champ dans la comparaison
uniq -w10 fichier.txt          # ne comparer que les 10 premiers caractères
```

`sort -u` fait le même travail que `sort | uniq`, en une passe et plus vite.
En revanche, `sort` n'a pas d'équivalent à `uniq -c`, l'option la plus
utilisée : elle compte les occurrences de chaque valeur, comme un `GROUP BY`.

```bash
# les dix adresses les plus fréquentes dans un journal web
awk '{print $1}' access.log | sort | uniq -c | sort -rn | head -10
```

Ce pipeline équivaut à `SELECT ip, COUNT(*) FROM log GROUP BY ip ORDER BY 2
DESC LIMIT 10`, mais sans base de données, sans schéma et sans import : il
s'applique directement au fichier.

`uniq -f` et `uniq -w`, moins connues, permettent de dédoublonner des lignes
dont le début varie, par exemple un journal horodaté dont on veut un
exemplaire de chaque message :

```bash
sort -k3 journal.log | uniq -f2     # ignorer les deux premiers champs
```

### Traduire des caractères : `tr`

`tr` opère caractère par caractère. Il ne lit que stdin, et il ne connaît pas
les expressions régulières.

```bash
tr 'a-z' 'A-Z' < fichier.txt      # en majuscules
tr ':' ',' < fichier.txt          # remplacer un caractère
tr -d '\r' < windows.txt          # supprimer les retours chariot
tr -d '[:digit:]' < fichier.txt   # supprimer les chiffres
tr -s ' ' < fichier.txt           # comprimer les espaces répétés
tr -c '[:print:]\n' '?' < bin     # remplacer tout ce qui n'est pas imprimable
```

On l'utilise surtout dans deux cas. Le premier est la conversion des fins de
ligne CRLF en LF, à faire en priorité sur un fichier venu de Windows :

```bash
tr -d '\r' < fichier_windows.txt > fichier_unix.txt
```

Le second est le découpage en mots, qui met un mot par ligne et permet ensuite
de compter leur fréquence :

```bash
tr -cs '[:alpha:]' '\n' < texte.txt \
  | tr 'A-Z' 'a-z' \
  | sort | uniq -c | sort -rn | head -20
```

On obtient ainsi les mots les plus fréquents d'un livre. Cet exemple
classique, repris de Kernighan et Pike, fonctionne toujours.

Attention cependant : `tr` travaille par octets et non par caractères. En
UTF-8, `tr 'a-z' 'A-Z'` transforme `café` en `CAFé`, parce que `é` est formé
de deux octets dont aucun n'est dans la plage. Pour un changement de casse
correct en français, il faut `sed 's/.*/\U&/'` avec GNU sed, ou `awk '{print
toupper($0)}'`, qui respectent la locale.

### Dupliquer un flux : `tee`

`tee` écrit son entrée à la fois dans un fichier et sur sa sortie standard, ce
qui permet de voir un résultat tout en le conservant.

```bash
make 2>&1 | tee build.log                 # compiler, voir, et garder
commande | tee -a journal.log | suite     # en ajout
commande | tee f1.txt f2.txt | suite      # plusieurs fichiers
commande | tee >(grep ERREUR > err.txt) | suite   # vers un processus
```

Les deux derniers usages sont les plus utiles. `tee` vers plusieurs fichiers
enregistre un flux en plusieurs exemplaires en une seule passe, et `tee`
combiné à la substitution de processus du chapitre *Redirections et tubes*
envoie une copie du flux vers un autre pipeline sans interrompre le principal.

`tee` sert aussi à écrire dans un fichier qui demande des droits particuliers,
depuis un pipeline qui ne les a pas :

```bash
echo "parametre = valeur" | sudo tee -a /etc/application.conf
```

La forme naïve `sudo echo ... >> /etc/application.conf` échoue, parce que la
redirection est faite par le shell de l'utilisateur, avant que `sudo` ne
s'exécute. Avec `tee`, c'est le processus lancé par `sudo` qui écrit.

### Transformer un flux en arguments : `xargs`

La plupart des commandes ne lisent pas l'entrée standard et attendent des
arguments, comme `rm` :

```bash
find . -name '*.tmp' | rm          # ne fait rien : rm ignore stdin
find . -name '*.tmp' | xargs rm    # fonctionne
```

`xargs` lit l'entrée standard et construit des lignes de commande, en
regroupant autant d'arguments que le système en accepte. Il ne lance donc pas
une commande par ligne d'entrée, mais le moins de commandes possible.

```bash
ls *.txt | xargs wc -l                     # un seul appel à wc
find . -name '*.log' -print0 | xargs -0 rm # robuste aux espaces
cat liste.txt | xargs -I{} cp {} /dest/    # placer l'argument
echo "a b c d" | xargs -n2 echo            # deux arguments par appel
find . -name '*.png' -print0 | xargs -0 -P4 -I{} optimiser {}  # 4 en parallèle
xargs -p rm < a_supprimer.txt              # confirmation interactive
```

Deux options servent presque à chaque fois.

**`-0` avec `find -print0`.** Par défaut, `xargs` découpe sur les espaces : un
fichier nommé `mon rapport.txt` devient deux arguments, et `rm` essaie de
supprimer deux fichiers qui n'existent pas, ou pire, deux fichiers qui
existent. Le caractère NUL est le seul octet qui ne peut pas apparaître dans
un nom de fichier, d'où son usage comme séparateur.

**`-P` pour le parallélisme.** Cette option n'a pas d'équivalent simple dans
le shell. `xargs -P$(nproc)` occupe tous les cœurs disponibles sur un travail
découpé par fichier, et le gain est réel sur une conversion d'images ou une
compression en masse.

Faut-il préférer `xargs` ou une boucle `for` ? La boucle est plus lisible, et
elle gère correctement les noms avec espaces si les variables sont entre
guillemets. `xargs` a deux avantages : le parallélisme, et un nombre de
processus réduit, puisqu'il regroupe les arguments au lieu de lancer une
commande par fichier. Il évite aussi l'erreur « liste d'arguments trop longue »
que provoque une commande comme `rm *.txt` au-delà de quelques dizaines de
milliers de fichiers.

### Mettre en forme : `fmt`, `fold`, `column`, `expand`

```bash
fmt -w 72 texte.txt           # reformater en paragraphes de 72 colonnes
fmt -s -w 72 texte.txt        # sans jamais fusionner de lignes courtes
fold -w 80 -s fichier.txt     # couper à 80 colonnes, aux espaces
expand -t4 code.py            # tabulations vers espaces
unexpand -t4 code.py          # l'inverse
column -t fichier.txt         # aligner en colonnes
column -t -s',' donnees.csv   # aligner un CSV
column -J -N a,b,c            # produire du JSON (util-linux récent)
```

`column -t` est utile à la fin d'un pipeline : il aligne les colonnes d'un
flux sur la valeur la plus longue.

```
$ awk '{print $1","$2","$3}' emp.txt | column -t -s,
Alice  30  45000
Bob    25  52000
Carol  35  38000
```

C'est l'étage « présenter » de l'entonnoir décrit dans la section *La forme
d'un pipeline*.

### Convertir l'encodage : `iconv`

```bash
iconv -f latin1 -t utf-8 fichier.txt > utf8.txt
iconv -f cp1252 -t utf-8 fichier.txt > utf8.txt     # Windows occidental
iconv -f utf-16 -t utf-8 fichier.txt > utf8.txt
iconv -f utf-8 -t ascii//TRANSLIT texte.txt         # café → cafe
iconv -f utf-8 -t utf-8 fichier.txt > /dev/null     # valider l'encodage
iconv -l                                            # lister les encodages
```

Deux usages sont utiles. `//TRANSLIT` translittère au lieu d'échouer, ce
qui sert à fabriquer des noms de fichiers sans accents. Et `iconv -f utf-8 -t
utf-8` ne convertit rien mais **valide** : si le fichier contient une séquence
UTF-8 invalide, `iconv` échoue en indiquant la position de l'octet fautif.
C'est le moyen le plus simple de détecter un fichier corrompu.

Pour deviner l'encodage d'un fichier inconnu, `file` donne une réponse
approximative et `uchardet` une réponse plus fiable. Aucun des deux n'est sûr,
car l'encodage n'est pas inscrit dans le fichier : c'est une information
extérieure, qu'un flux d'octets ne transporte pas. La section *Texte ou
objets typés : bash et PowerShell* revient sur cette limite.

---

## 4.3 Les expressions régulières

`grep`, `sed` et `awk` utilisent tous les trois les expressions régulières :
il suffit donc de les apprendre une fois. Une expression régulière décrit un
**ensemble de chaînes** au moyen d'un motif ; c'est l'outil qui décide de ce
qu'il en fait (afficher, remplacer, découper).

### BRE, ERE et PCRE

Pour des raisons historiques, il existe trois syntaxes, et beaucoup d'erreurs
viennent de ce qu'on utilise l'une en croyant écrire l'autre.

| Dialecte | Où | Caractéristique |
|---|---|---|
| **BRE** (regex de base) | `grep`, `sed` par défaut | `+`, `?`, `\|`, `()` doivent être échappés |
| **ERE** (regex étendue) | `grep -E`, `sed -E`, `awk` | les métacaractères sont actifs tels quels |
| **PCRE** (à la Perl) | `grep -P`, `pcregrep` | `\d`, `\b`, groupes non capturants, assertions de contexte |

En BRE, le groupement et l'alternative s'écrivent avec des antislashs, ce qui
rend les motifs difficiles à lire :

```bash
grep '^\(erreur\|alerte\)' journal.log     # BRE
grep -E '^(erreur|alerte)' journal.log     # ERE : la même chose, en lisible
```

En pratique, **utilisez `-E` partout**. Pour `awk`, la question ne se pose pas :
il ne connaît que la syntaxe ERE. Pour `sed`, `-E` est normalisé par POSIX
depuis 2024, et disponible depuis longtemps dans GNU sed comme dans BSD sed.

`grep -P` apporte deux choses qui n'existent pas en ERE : les **assertions**
(`\b` pour une limite de mot, `(?=...)` et `(?<=...)` pour examiner le
contexte sans l'inclure dans le résultat) et les **classes abrégées** (`\d`,
`\w`, `\s`).

```
$ echo "2026-12-03 ERROR disque plein" | grep -oP '^\S+(?=\s+ERROR)'
2026-12-03
```

Le motif cherche, depuis le début de la ligne, une suite de caractères autres
que des espaces, à condition qu'elle soit suivie d'espaces puis de `ERROR`, et
n'affiche que cette suite. La condition ne fait pas partie du résultat, ce
qu'on ne peut pas exprimer en ERE.

### Résumé de la syntaxe

| Construction | Sens |
|---|---|
| `.` | n'importe quel caractère, sauf le saut de ligne |
| `^`, `$` | début, fin de ligne |
| `[abc]`, `[^abc]` | un caractère de l'ensemble, hors de l'ensemble |
| `[a-z]` | plage, **dépendante de la locale** (voir la note) |
| `*`, `+`, `?` | zéro ou plus, un ou plus, zéro ou un |
| `{n}`, `{n,}`, `{n,m}` | répétition exacte, minimale, bornée |
| `\|` | alternative (ERE) |
| `(...)` | groupement et capture |
| `\1`, `\2` | rappel du groupe capturé |
| `\<`, `\>`, `\b` | limites de mot (GNU) |
| `\.`, `\*` | le caractère littéral |

Les **classes POSIX** sont à retenir en priorité, car ce sont les seules qui
fonctionnent correctement pour d'autres langues que l'anglais :

| Classe | Contenu |
|---|---|
| `[[:alpha:]]` | lettres, accents compris selon la locale |
| `[[:digit:]]` | chiffres |
| `[[:alnum:]]` | lettres et chiffres |
| `[[:space:]]` | espace, tabulation, saut de ligne |
| `[[:upper:]]`, `[[:lower:]]` | majuscules, minuscules |
| `[[:punct:]]` | ponctuation |
| `[[:print:]]`, `[[:cntrl:]]` | imprimables, caractères de contrôle |

> **Note.** `[a-z]` n'est pas `[[:lower:]]`. La plage `a-z` désigne un
> intervalle dans l'ordre de tri de la locale courante, et cet ordre
> décide seul de son contenu. Mesuré avec GNU grep 3.12 : en `fr_FR.UTF-8`,
> `[a-z]` retient `é`, `è`, `ç` et `ü`, que l'ordre de tri français classe avec
> leur lettre de base, mais ni `A` ni `É` ; en `C.utf8`, elle se réduit aux
> vingt-six lettres sans accent alors que `[[:lower:]]` y garde les
> accentuées ; en locale `C`, les deux formes valent les vingt-six lettres.
> Autrement dit `[a-z]` ne désigne pas le même ensemble sur deux machines.
> Pour un texte français, `[[:alpha:]]` est la seule forme correcte :
>
> ```
> $ echo "Été 2026" | grep -o '[[:alpha:]]*' | head -1
> Été
> ```
>
> Le résultat ci-dessus a été obtenu en locale `C.UTF-8`, où les classes POSIX
> sont déjà conscientes de l'Unicode. En `fr_FR.UTF-8`, le résultat est le
> même, `Été`. C'est en locale `C` tout court que la ligne se casse : elle
> affiche `t`, parce que `É` n'y est pas une lettre, que la première
> correspondance est donc vide, et que `grep -o` saute les correspondances
> vides jusqu'à trouver la suivante. La locale ne décide pas seulement de
> l'affichage : elle détermine aussi ce qui compte comme une lettre.

### Les quantificateurs gourmands

Les quantificateurs sont **gourmands** : ils prennent le plus de caractères
possible. C'est la source d'erreur la plus fréquente.

```bash
echo '<b>gras</b> et <i>italique</i>' | sed -E 's/<.*>//'
# résultat :  (vide)
```

`<.*>` a pris toute la ligne, du premier `<` au dernier `>`. Le motif fait
exactement ce qu'il dit, mais pas ce qu'on attendait. Deux solutions :

```bash
echo '<b>gras</b> et <i>italique</i>' | sed -E 's/<[^>]*>//g'
# gras et italique
echo '<b>gras</b> et <i>italique</i>' | grep -oP '<.*?>' | head -2
# <b>
# </b>
```

La première solution, `[^>]*`, est à privilégier : au lieu de « n'importe quoi
», on demande « n'importe quoi sauf le caractère de fin ». Elle fonctionne
dans les trois outils. La seconde, `*?`, est le quantificateur paresseux de
PCRE, disponible seulement avec `grep -P` et dans les langages de
programmation.

### Ce qu'une expression régulière ne peut pas faire

Une expression régulière reconnaît un **langage régulier**. Elle ne peut pas
compter les niveaux d'imbrication, ce qui demanderait une pile. Elle ne peut
donc pas analyser du HTML, du XML, du JSON ni du code source, non par
faiblesse des outils, mais pour une raison mathématique. Un motif qui
fonctionne sur trois exemples échouera sur la première imbrication qu'on n'a
pas testée.

Dans ce cas, il ne faut pas compliquer le motif, mais changer d'outil :

```bash
jq '.items[].nom' donnees.json        # JSON : un vrai analyseur
xmlstarlet sel -t -v '//titre' f.xml  # XML
python3 -c 'import csv,sys; …'        # CSV avec guillemets et virgules
```

Le CSV est un piège fréquent : un CSV dont les champs contiennent des
guillemets et des virgules **ne peut pas être découpé** par `cut -d,` ni par
`awk -F,`. Le format ressemble à du texte simple, mais il a une grammaire, et
cette grammaire n'est pas régulière. Pour du CSV réel, il faut un analyseur :
`csvtool`, `mlr`, `xsv`, `gawk --csv` (voir le chapitre *`grep`, `sed` et
`awk`*), ou le module `csv` de Python.

Enfin, certains motifs peuvent être extrêmement lents. Les moteurs à retour
arrière, comme PCRE, peuvent prendre un temps exponentiel sur des motifs à
quantificateurs imbriqués. Les moteurs de `grep` et d'`awk`, eux, construisent
un automate déterministe et restent linéaires, au prix de l'absence
d'assertions. C'est pourquoi `grep` sans `-P` est à la fois plus limité et
plus robuste.

Ces expressions régulières descendent de celles que Ken Thompson a écrites
pour l'éditeur `ed`, à la fin des années soixante. On écrit encore les mêmes
motifs aujourd'hui, dans les éditeurs de code, les langages de programmation
et les fichiers de configuration. Le chapitre suivant les met au travail dans
les trois outils qui s'en servent le plus.

---
