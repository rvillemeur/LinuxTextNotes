# Chapitre 2 — Les outils en ligne de commande

> Brouillon de rédaction. Ce fichier est la source de travail du chapitre ;
> la conversion vers `index.mom` (groff `-mom`) viendra ensuite.

Le chapitre précédent a décrit un chef de gare. Bash sait aiguiller des flux,
décider d'un ordre, raccorder une sortie à une entrée — et il ne sait faire
que cela. Il ne compte pas les lignes d'un fichier, ne trie rien, n'extrait
aucune colonne. Toute la matière du travail est ailleurs : dans quelques
centaines de petits programmes installés avec le système, dont aucun ne
connaît les autres.

Ce chapitre est consacré à ces programmes. Il se lit en deux moitiés qui
défendent la même thèse par deux chemins.

La première moitié traite du **texte**. Linux arrive avec tout ce qu'il faut
pour le filtrer, le découper, le réécrire, le trier, le joindre et le compter,
sans rien installer. Nous y regarderons de près les trois outils qui portent
l'essentiel : `grep` pour filtrer, `sed` pour éditer un flux, `awk` pour
traiter du texte structuré champ par champ. Et nous regarderons en face
l'objection sérieuse : un flux d'octets porte moins d'information qu'un objet
typé. C'est vrai, cela coûte quelque chose, et nous dirons quoi.

La seconde moitié montre que cette même interface pauvre suffit à **piloter le
système entier**. Les paquets installés, les disques, le réseau, le son, les
périphériques, l'environnement de bureau, l'isolation des programmes dans des
conteneurs : tout cela se commande depuis la ligne de commande, et tout cela
produit du texte qu'on peut reprendre avec les outils de la première moitié.
Le pilotage complet de la machine est la conséquence directe du choix fait en
1970.

---

## Moitié A — Traiter le texte

## 2.1 Le texte comme interface commune

### Ce que le chapitre 1 a laissé en suspens

Le tube `|` du chapitre 1 est un mécanisme remarquablement bête. Il relie la
sortie standard d'un processus à l'entrée standard d'un autre, et il transporte
des octets. Il ne sait rien du sens de ces octets. Il ne connaît ni type, ni
schéma, ni encodage, ni enregistrement, ni champ.

Cette bêtise est la condition de l'universalité. Pour entrer dans un pipeline,
un programme n'a qu'une exigence à satisfaire : lire sur l'entrée standard,
écrire sur la sortie standard. Rien d'autre. Pas de bibliothèque à lier, pas
d'interface à implémenter, pas de version de protocole à négocier, pas de
déclaration à publier. Un programme écrit cette année en Rust se branche
derrière un programme écrit en 1979 en C, et les deux fonctionnent.

Le prix de cette universalité, c'est que **chaque étage du pipeline doit
réanalyser le texte**. `sort` reçoit des lignes et doit les découper pour
trier sur la troisième colonne ; `awk` reçoit les mêmes lignes et les découpe
une seconde fois ; `cut` les découperait une troisième. Le travail
d'interprétation est refait à chaque fois, et il n'est jamais garanti que les
trois outils découpent de la même façon. Nous y reviendrons longuement en 2.8 ;
pour l'instant, retenons que c'est le marché : on paie en analyse répétée ce
qu'on gagne en liberté de composition.

### Le contrat du filtre

Les outils de ce chapitre sont presque tous des **filtres**, et un filtre
respecte un contrat en quatre points :

1. il lit son entrée sur **stdin**, ou dans les fichiers passés en arguments ;
2. il écrit son résultat sur **stdout** ;
3. il écrit ses diagnostics sur **stderr**, pour ne pas polluer le résultat ;
4. il rend un **code de retour** : 0 si tout va bien, autre chose sinon.

Ce contrat est si régulier qu'on peut le vérifier. Un filtre correct se
comporte de la même façon qu'on l'appelle avec un fichier ou avec un tube :

```bash
wc -l fichier.txt          # argument
wc -l < fichier.txt        # redirection
cat fichier.txt | wc -l    # tube
```

Les trois formes donnent le même nombre. La seule différence est cosmétique :
avec un argument, `wc` affiche aussi le nom du fichier, parce qu'il le connaît.

Quelques outils dérogent au contrat, et ce sont exactement ceux qui posent
problème dans un pipeline. `tr` ne lit que stdin et refuse les arguments de
fichier. `xargs` ne traite pas son entrée comme des données mais comme des
arguments. `find` ne lit rien du tout et produit un flux. Chaque fois qu'un
outil s'écarte du contrat, il faut le savoir — c'est la source de la moitié
des pipelines qui ne marchent pas.

### L'inventaire, en une page

Voici l'outillage texte installé d'office sur toute distribution Linux. Aucun
de ces programmes n'est à installer ; ils font partie de `coreutils`, de
`findutils`, de `grep`, de `sed` et de `gawk`.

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

Vingt-cinq programmes, aucun n'excède quelques milliers de lignes de code, et
leur combinaison couvre à peu près tout ce qu'on demande ordinairement à un
tableur ou à un script Python de cinquante lignes.

### La structure que prend un pipeline

Les pipelines bien faits ont tous la même forme, et c'est une forme en
entonnoir.

```
produire  →  réduire  →  transformer  →  agréger  →  présenter
```

Le pipeline classique d'analyse de journal l'illustre entièrement :

```bash
grep "Accepted" /var/log/secure \
  | awk '{print $11}' \
  | sort \
  | uniq -c \
  | sort -rn \
  | head -10
```

Cinq étages, cinq rôles distincts. `grep` **réduit** : il jette les lignes
inutiles le plus tôt possible, ce qui allège tout ce qui suit. `awk`
**transforme** : il ne garde que le champ qui intéresse. `sort` prépare,
`uniq -c` **agrège**, `sort -rn` classe, `head` **présente**.

L'ordre n'est pas interchangeable. Filtrer avant de trier, c'est trier moins
de lignes. Trier avant `uniq`, c'est obligatoire, puisque `uniq` ne compare
que des lignes voisines. Et `head` en dernier, parce qu'il n'y a pas de raison
de formater dix mille lignes pour n'en montrer que dix.

> **Note.** Cette discipline — réduire tôt, agréger tard — n'est pas une
> question de style. Sur un journal de plusieurs gigaoctets, la différence
> entre `grep | sort` et `sort | grep` se mesure en minutes. Le tube n'optimise
> rien pour vous : il n'y a pas de planificateur de requêtes, c'est vous le
> planificateur.

### Ce qui coule entre deux outils

Trois détails du tube surprennent toujours, et chacun a causé son lot de
pipelines cassés.

**Le tube a un tampon.** Le noyau alloue typiquement 64 Kio par tube. Un
programme qui écrit peu continue donc à tourner alors que rien n'est encore
apparu à l'écran. La bibliothèque C aggrave la chose : elle écrit par blocs
quand sa sortie n'est pas un terminal, et ligne par ligne quand c'en est un.
D'où l'effet classique : `commande | grep motif` qui semble figé pendant une
minute, puis crache tout d'un coup. Le remède est de forcer le débit :

```bash
tail -f journal.log | grep --line-buffered "ERREUR"
commande_bavarde | stdbuf -oL grep "ERREUR"
```

**Le tube ne transporte pas les codes de retour, sauf si on le demande.** Un
pipeline rend par défaut le code du *dernier* étage. Si `grep` échoue au
premier étage mais que `wc -l` réussit, le pipeline réussit. C'est pour cela
que le chapitre 1 recommandait `set -o pipefail`, et que `${PIPESTATUS[@]}`
existe.

**Les deux côtés tournent en même temps.** Un pipeline n'est pas une suite
d'étapes : c'est un ensemble de processus concurrents reliés par des tuyaux.
`head -3` qui s'arrête ferme son entrée, et le producteur en amont reçoit
`SIGPIPE` et meurt. C'est voulu, c'est ce qui rend `yes | head -3`
instantané — mais c'est aussi pourquoi on ne peut jamais écrire dans le
fichier qu'on est en train de lire :

```bash
sort fichier.txt > fichier.txt      # DÉTRUIT fichier.txt
sort fichier.txt > tmp && mv tmp fichier.txt   # correct
sort -o fichier.txt fichier.txt     # correct : sort gère le cas
```

Le shell crée la redirection — donc vide le fichier — avant que `sort` ne
commence à lire. Le fichier est perdu avant la première ligne lue. `sed -i` et
`sort -o` existent précisément pour contourner ce piège, et ils le font en
écrivant dans un fichier temporaire.

---

## 2.2 Les filtres, un par un

Cette section parcourt l'outillage de base. Elle est volontairement dense :
c'est un chapitre de référence autant qu'un chapitre de lecture, et chaque
outil est présenté par ce qu'il fait de mieux, puis par ce qui coince.

### Lire et découper : `cat`, `head`, `tail`, `less`

`cat` concatène. C'est tout, et c'est son nom : *concatenate*.

```bash
cat fichier.txt                     # afficher
cat partie1.txt partie2.txt > tout.txt   # concaténer
cat -n fichier.txt                  # numéroter les lignes
cat -A fichier.txt                  # montrer les caractères invisibles
cat -s fichier.txt                  # comprimer les lignes vides répétées
```

`cat -A` est l'outil de diagnostic du texte invisible. Il affiche `$` en fin de
ligne, `^I` pour une tabulation, `^M` pour un retour chariot. Un fichier venu
de Windows se reconnaît immédiatement : ses lignes finissent par `^M$`.

`head` et `tail` prennent les extrémités. La forme la moins connue est la plus
utile : `tail -n +N` saute les premières lignes, ce qui est la façon correcte
d'ignorer un en-tête de CSV.

```bash
head -n 20 fichier.txt              # 20 premières lignes
tail -n 20 fichier.txt              # 20 dernières
tail -n +2 donnees.csv              # tout sauf la ligne d'en-tête
head -c 100 fichier.bin             # 100 premiers octets
```

`tail -f` suit un fichier qui grandit, et `tail -F` survit à la rotation du
journal — le fichier est recréé sous le même nom, et `-F` le retrouve, là où
`-f` reste accroché à l'ancien descripteur devenu orphelin. Sur un serveur, la
seule forme à utiliser est `-F`.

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

La commande `&motif` est la fonction la moins connue et la plus utile de
`less` : c'est un `grep` interactif qu'on peut relâcher d'une touche. Et `F`
transforme `less` en `tail -f` qu'on peut interrompre pour remonter, ce que
`tail -f` ne sait pas faire.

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

La distinction `-c` / `-m` est le premier piège Unicode du chapitre, et il
vaut d'être vu une fois pour toutes :

```bash
echo "café" | wc -c     # 6
echo "café" | wc -m     # 5
```

Quatre lettres, un saut de ligne : cinq caractères. Mais `é` occupe deux
octets en UTF-8, d'où six. Partout dans ce chapitre, « caractère » et
« octet » seront deux mots différents, et chaque fois qu'un outil confond les
deux, nous le dirons.

Deuxième piège : `wc -l` compte les **sauts de ligne**, pas les lignes. Un
fichier dont la dernière ligne n'est pas terminée par `\n` est compté une
ligne de moins qu'on ne croit.

```bash
printf 'a\nb' | wc -l   # 1, alors qu'on voit deux lignes
```

C'est conforme à POSIX, qui définit une ligne comme une suite de caractères
*terminée* par un saut de ligne. Les outils Unix sont cohérents sur ce point :
`awk` dira `NR` égal à 2, parce qu'il traite le dernier fragment comme un
enregistrement, mais `wc -l` dira 1. Les deux ont raison selon leur définition,
et c'est à vous de savoir laquelle vous voulez.

### Extraire des colonnes : `cut`

```bash
cut -d':' -f1 /etc/passwd      # premier champ
cut -d':' -f1,7 /etc/passwd    # champs 1 et 7
cut -d':' -f1-3 /etc/passwd    # champs 1 à 3
cut -c1-10 fichier.txt         # dix premiers caractères
cut -d':' -f2 --complement /etc/passwd   # tout sauf le champ 2
```

`cut` est rapide et suffit pour les formats à séparateur unique, comme
`/etc/passwd`. Il a deux limites qui décident de son usage.

La première est connue : **un séparateur répété crée des champs vides.**

```bash
echo "a  b  c" | cut -d' ' -f2    # vide
echo "a  b  c" | awk '{print $2}' # b
```

Deux espaces entre `a` et `b` font que le champ 2 est la chaîne vide. `awk`,
lui, traite par défaut toute suite d'espaces et de tabulations comme un seul
séparateur — c'est le comportement qu'on attend presque toujours d'un texte
aligné à la main. Pour `cut`, le remède est de normaliser d'abord :

```bash
echo "a  b  c" | tr -s ' ' | cut -d' ' -f2    # b
```

La seconde limite est moins connue : **`cut` ne peut pas réordonner.**
`cut -f3,1` affiche les champs dans l'ordre du fichier, pas dans l'ordre
demandé. Dès qu'il faut changer l'ordre des colonnes, c'est `awk`.

### Coller et joindre : `paste`, `join`

`paste` colle des fichiers côte à côte, ligne par ligne :

```bash
paste noms.txt ages.txt           # séparés par une tabulation
paste -d',' noms.txt ages.txt     # séparés par une virgule
paste -sd',' noms.txt             # aplatir une colonne en une ligne
```

La forme `-sd','` est celle qu'on utilise vraiment : elle transforme une
colonne en liste séparée par des virgules, ce qui sert à construire un argument
pour une autre commande. C'est le pendant de `tr '\n' ','`, en plus propre,
parce qu'il n'ajoute pas de virgule finale.

`join` est une jointure relationnelle sur un champ commun. Elle exige que les
deux fichiers soient **triés sur la clé** :

```bash
join employes.txt salaires.txt       # jointure interne
join -a1 employes.txt salaires.txt   # jointure externe à gauche
join -1 2 -2 1 fich1 fich2           # clé en champ 2 à gauche, 1 à droite
join -t',' -o 1.1,2.3 a.csv b.csv    # CSV, colonnes de sortie choisies
```

Et comme le tri est obligatoire, la substitution de processus du chapitre 1 est
son compagnon naturel :

```bash
join <(sort employes.txt) <(sort salaires.txt)
```

En pratique, `join` est peu employée, et pour une raison précise : une seule
clé, un tri obligatoire, et une sortie difficile à contrôler. Dès que les
données ont la moindre irrégularité, la même jointure s'écrit en `awk` en une
ligne, sans tri :

```bash
awk 'NR==FNR { sal[$1]=$2; next } $1 in sal { print $2, sal[$1] }' \
    salaires.txt employes.txt
```

Nous reverrons cette tournure en 2.6 ; c'est l'idiome `awk` le plus rentable à
connaître. `join` garde son usage dans un script strictement portable, ou sur
des fichiers déjà triés par nature — deux journaux horodatés, par exemple.

### Trier : `sort`

`sort` est beaucoup plus riche que son nom ne le laisse croire.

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

Trois de ces options méritent une démonstration, parce qu'elles règlent chacune
un problème qui autrement se termine en script.

Le tri numérique, d'abord. Sans `-n`, `sort` compare des chaînes, et `"10"`
vient avant `"9"` parce que `1` vient avant `9` :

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

`-V` ensuite, qui comprend la numérotation de version — le seul outil standard
qui sache que `v1.10` est postérieur à `v1.9` :

```
$ printf 'v1.10\nv1.9\nv1.2\n' | sort -V
v1.2
v1.9
v1.10
```

`-h` enfin, qui lit les suffixes de `du -h` et de `ls -lh` :

```
$ printf '2K\n1G\n500M\n' | sort -h
2K
500M
1G
```

`sort -k` demande un mot d'explication, parce que sa syntaxe est trompeuse.
`-k2` ne veut pas dire « le champ 2 » : il veut dire « du champ 2 jusqu'à la
fin de la ligne ». Pour trier sur le champ 2 seul, il faut écrire `-k2,2`.
C'est la source d'un bogue discret : `sort -k2 -n` sur trois colonnes trie sur
la concaténation des colonnes 2 et 3, ce qui donne parfois le bon résultat et
parfois non.

```bash
sort -k2,2n fichier.txt       # champ 2, numérique — sans ambiguïté
sort -k3,3nr -k1,1 fichier.txt  # champ 3 décroissant, puis champ 1 croissant
```

> **Note sur la locale.** L'ordre de tri dépend de la variable `LC_COLLATE`.
> En locale française, `sort` ignore largement la casse et les accents et place
> `Avion` avant `banane` ; en locale `C`, il compare des codets, et toutes les
> majuscules passent avant toutes les minuscules. Un script qui a besoin d'un
> ordre reproductible — un `diff` de deux listes triées, une somme de contrôle
> sur un fichier trié — doit donc forcer `LC_ALL=C`, qui a l'avantage
> supplémentaire d'être nettement plus rapide. Un affichage destiné à un
> lecteur humain, au contraire, doit garder la locale de l'utilisateur. Ce
> point est à vérifier sur une machine disposant de la locale `fr_FR.UTF-8` ;
> le conteneur de rédaction n'a que `C.UTF-8`.

### Dédoublonner et compter : `uniq`

`uniq` ne compare que des lignes **voisines**. Ce n'est pas une limitation
arbitraire : c'est ce qui lui permet de traiter un flux infini sans mémoire. Le
corollaire est qu'il faut trier avant.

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
Mais `uniq -c` n'a pas d'équivalent dans `sort`, et c'est précisément `uniq -c`
qu'on utilise le plus : le comptage par valeur, c'est-à-dire un `GROUP BY`.

```bash
# les dix adresses les plus fréquentes dans un journal web
awk '{print $1}' access.log | sort | uniq -c | sort -rn | head -10
```

Ce pipeline de quatre étages est l'équivalent exact d'un
`SELECT ip, COUNT(*) FROM log GROUP BY ip ORDER BY 2 DESC LIMIT 10`. La
différence est qu'il n'y a pas de base de données, pas de schéma, pas
d'import : il tourne sur le fichier tel qu'il est arrivé.

`uniq -f` et `uniq -w` sont les options oubliées, et elles résolvent un vrai
problème : dédoublonner des lignes dont le début varie. Un journal horodaté
dont on veut un exemplaire de chaque message, par exemple :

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

Deux usages justifient à eux seuls son existence. Le premier est la conversion
CRLF vers LF, qui est la première chose à faire d'un fichier venu de Windows :

```bash
tr -d '\r' < fichier_windows.txt > fichier_unix.txt
```

Le second est la découpe en mots, qui transforme un texte en un mot par ligne
et ouvre la porte au comptage de fréquence :

```bash
tr -cs '[:alpha:]' '\n' < texte.txt \
  | tr 'A-Z' 'a-z' \
  | sort | uniq -c | sort -rn | head -20
```

Six étages, et on obtient la distribution des mots d'un livre. C'est
l'exemple canonique de Kernighan et Pike, et il tient toujours.

Attention cependant : `tr` travaille par octets et non par caractères. En
UTF-8, `tr 'a-z' 'A-Z'` passe `café` en `CAFé`, parce que `é` est fait de deux
octets dont aucun n'est dans la plage. Pour un changement de casse correct en
français, il faut `sed 's/.*/\U&/'` avec GNU sed, ou
`awk '{print toupper($0)}'`,
qui respectent la locale.

### Dupliquer un flux : `tee`

`tee` écrit son entrée à la fois dans un fichier et sur sa sortie standard.
Sans lui, il faut choisir entre voir et garder.

```bash
make 2>&1 | tee build.log                 # compiler, voir, et garder
commande | tee -a journal.log | suite     # en ajout
commande | tee f1.txt f2.txt | suite      # plusieurs fichiers
commande | tee >(grep ERREUR > err.txt) | suite   # vers un processus
```

Les deux derniers usages sont les intéressants. `tee` vers plusieurs fichiers
permet de trier un flux en une passe ; `tee` combiné à la substitution de
processus du chapitre 1 permet de brancher un pipeline complet en dérivation,
sans arrêter le principal.

Et `tee` résout un problème précis d'administration : écrire dans un fichier
qui demande des droits, depuis un pipeline qui n'en a pas.

```bash
echo "parametre = valeur" | sudo tee -a /etc/application.conf
```

La forme naïve `sudo echo ... >> /etc/application.conf` échoue, parce que la
redirection est faite par le shell de l'utilisateur, avant que `sudo` ne
s'exécute. Avec `tee`, c'est le processus privilégié qui écrit.

### Transformer un flux en arguments : `xargs`

La plupart des commandes ne lisent pas stdin : elles attendent des arguments.
`rm` en est l'exemple parfait.

```bash
find . -name '*.tmp' | rm          # ne fait rien : rm ignore stdin
find . -name '*.tmp' | xargs rm    # fonctionne
```

`xargs` lit stdin et construit des lignes de commande, en regroupant autant
d'arguments que le système en accepte — ce n'est donc pas une boucle, c'est un
regroupeur.

```bash
ls *.txt | xargs wc -l                     # un seul appel à wc
find . -name '*.log' -print0 | xargs -0 rm # robuste aux espaces
cat liste.txt | xargs -I{} cp {} /dest/    # placer l'argument
echo "a b c d" | xargs -n2 echo            # deux arguments par appel
find . -name '*.png' -print0 | xargs -0 -P4 -I{} optimiser {}  # 4 en parallèle
xargs -p rm < a_supprimer.txt              # confirmation interactive
```

Deux options sont des obligations plutôt que des options.

**`-0` avec `find -print0`.** Par défaut, `xargs` découpe sur les espaces, donc
un fichier nommé `mon rapport.txt` devient deux arguments et `rm` détruit deux
fichiers qui n'existent pas — ou, pire, deux qui existent. Le séparateur NUL
est le seul octet qui ne peut pas apparaître dans un nom de fichier, et c'est
pour cela qu'il est le bon séparateur.

**`-P` pour la parallélisation.** C'est la fonction qui n'a pas d'équivalent
simple ailleurs. `xargs -P$(nproc)` sature les cœurs disponibles sur un travail
découpé par fichier, et le gain est réel sur une conversion d'images ou une
compression en masse.

Faut-il `xargs` ou une boucle `for` ? La boucle est plus lisible et gère
naturellement les noms avec espaces si les variables sont entre guillemets.
`xargs` gagne sur deux terrains : le parallélisme, et le nombre d'arguments
— une boucle `for f in *.txt` échoue avec « liste d'arguments trop longue »
au-delà de quelque dizaines de milliers de fichiers, là où le découpage
automatique de `xargs` passe sans broncher.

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

`column -t` est l'outil de présentation qui manque à la fin de beaucoup de
pipelines. Il lit un flux en colonnes et les aligne sur la plus longue valeur :

```
$ awk '{print $1","$2","$3}' emp.txt | column -t -s,
Alice  30  45000
Bob    25  52000
Carol  35  38000
```

C'est l'étage « présenter » de l'entonnoir de 2.1, et il coûte une seule
commande.

### Convertir l'encodage : `iconv`

```bash
iconv -f latin1 -t utf-8 fichier.txt > utf8.txt
iconv -f cp1252 -t utf-8 fichier.txt > utf8.txt     # Windows occidental
iconv -f utf-16 -t utf-8 fichier.txt > utf8.txt
iconv -f utf-8 -t ascii//TRANSLIT texte.txt         # café → cafe
iconv -f utf-8 -t utf-8 fichier.txt > /dev/null     # valider l'encodage
iconv -l                                            # lister les encodages
```

Deux formes sont à retenir. `//TRANSLIT` translittère au lieu d'échouer, ce qui
sert à fabriquer des noms de fichiers sans accents. Et `iconv -f utf-8 -t utf-8`
ne convertit rien mais **valide** : si le fichier contient une séquence UTF-8
invalide, `iconv` échoue en donnant la position de l'octet fautif. C'est le
détecteur de fichier corrompu le plus simple qui existe.

Pour deviner l'encodage d'un fichier inconnu, `file` donne une réponse
heuristique et `uchardet` une réponse plus fiable. Aucun des deux n'est sûr :
l'encodage n'est pas dans le fichier, c'est une convention extérieure, et c'est
exactement le genre d'information qu'un flux d'octets ne porte pas. Retenons-le
pour 2.8.

---

## 2.3 Les expressions régulières

`grep`, `sed` et `awk` partagent un même sous-langage, et c'est lui qu'il faut
apprendre une fois pour pouvoir utiliser les trois. Une expression régulière
décrit un **ensemble de chaînes** par un motif. Elle ne décrit pas une
opération : c'est une spécification, que l'outil applique.

### Trois dialectes, et pourquoi

L'histoire a laissé trois syntaxes, et savoir laquelle on utilise évite la
moitié des erreurs.

| Dialecte | Où | Caractéristique |
|---|---|---|
| **BRE** — regex de base | `grep`, `sed` par défaut | `+`, `?`, `|`, `()` doivent être échappés |
| **ERE** — regex étendue | `grep -E`, `sed -E`, `awk` | les métacaractères sont actifs tels quels |
| **PCRE** — à la Perl | `grep -P`, `pcregrep` | `\d`, `\b`, groupes non capturants, lookahead |

En BRE, le groupement et l'alternative s'écrivent avec des antislashs, ce qui
donne des motifs pénibles :

```bash
grep '^\(erreur\|alerte\)' journal.log     # BRE
grep -E '^(erreur|alerte)' journal.log     # ERE — la même chose, lisible
```

La règle pratique tient en une ligne : **utiliser `-E` partout**. Pour `awk`,
la question ne se pose pas, il ne connaît qu'ERE. Pour `sed`, `-E` est
normalisé par POSIX depuis 2024 et disponible depuis longtemps dans GNU sed
comme dans BSD sed.

PCRE mérite un détour, parce que `grep -P` apporte deux choses qui n'existent
pas en ERE : les **assertions** (`\b` limite de mot, `(?=...)` et `(?<=...)`
pour regarder autour sans consommer) et les **classes abrégées** (`\d`, `\w`,
`\s`).

```
$ echo "2026-12-03 ERROR disque plein" | grep -oP '^\S+(?=\s+ERROR)'
2026-12-03
```

Le motif dit : depuis le début, une suite de non-espaces, à condition d'être
suivie d'espaces puis de `ERROR` — et n'affiche que la suite de non-espaces.
La condition n'est pas incluse dans le résultat. Impossible à exprimer en ERE.

### La syntaxe, en une page

| Construction | Sens |
|---|---|
| `.` | n'importe quel caractère, sauf le saut de ligne |
| `^`, `$` | début, fin de ligne |
| `[abc]`, `[^abc]` | un caractère de l'ensemble, hors de l'ensemble |
| `[a-z]` | plage — **dépendante de la locale**, voir la note |
| `*`, `+`, `?` | zéro ou plus, un ou plus, zéro ou un |
| `{n}`, `{n,}`, `{n,m}` | répétition exacte, minimale, bornée |
| `|` | alternative (ERE) |
| `(...)` | groupement et capture |
| `\1`, `\2` | rappel du groupe capturé |
| `\<`, `\>`, `\b` | limites de mot (GNU) |
| `\.`, `\*` | le caractère littéral |

Les **classes POSIX** sont la partie à retenir en priorité, parce qu'elles sont
les seules à être correctes en dehors de l'anglais :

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
> intervalle dans l'ordre de collation de la locale courante, ce qui veut dire
> qu'elle peut inclure des majuscules dans certaines locales, et qu'elle
> n'inclut jamais `é`, `ç` ni `ü`. Pour un texte français, `[[:alpha:]]` est la
> seule forme correcte :
>
> ```
> $ echo "Été 2026" | grep -o '[[:alpha:]]*' | head -1
> Été
> ```
>
> Le résultat ci-dessus a été obtenu en locale `C.UTF-8`, où les classes POSIX
> sont déjà conscientes de l'Unicode. Le comportement exact en `fr_FR.UTF-8`
> reste à vérifier sur une machine qui dispose de cette locale.

### La gourmandise, et comment la dompter

Les quantificateurs sont **gourmands** : ils prennent le plus possible. C'est
la cause de l'erreur la plus fréquente de toutes.

```bash
echo '<b>gras</b> et <i>italique</i>' | sed -E 's/<.*>//'
# résultat :  (vide)
```

`<.*>` a mangé toute la ligne, du premier `<` au dernier `>`. Le motif est
correct, l'attente était fausse. Deux remèdes :

```bash
echo '<b>gras</b> et <i>italique</i>' | sed -E 's/<[^>]*>//g'
# gras et italique
echo '<b>gras</b> et <i>italique</i>' | grep -oP '<.*?>' | head -2
# <b>  </b>
```

Le premier remède, `[^>]*`, est le bon réflexe : au lieu de demander
« n'importe quoi », on dit « n'importe quoi sauf ce qui termine ». Il
fonctionne dans les trois outils. Le second, `*?`, est le quantificateur
paresseux de PCRE, qui ne marche qu'avec `grep -P` et les langages de
programmation.

### Ce qu'une expression régulière ne peut pas faire

C'est le point qui manque dans la plupart des présentations, et il évite des
journées perdues.

Une expression régulière reconnaît un **langage régulier**. Elle ne peut pas
compter les imbrications, parce que cela demande une pile. Elle ne peut donc
pas analyser du HTML, du XML, du JSON ni du code source — pas par faiblesse
d'implémentation, mais par nature mathématique. Un motif qui semble marcher sur
vos trois exemples échouera sur l'imbrication que vous n'avez pas essayée.

La bonne réaction n'est pas de raffiner le motif, c'est de changer d'outil :

```bash
jq '.items[].nom' donnees.json        # JSON — un analyseur réel
xmlstarlet sel -t -v '//titre' f.xml  # XML
python3 -c 'import csv,sys; …'        # CSV avec guillemets et virgules
```

Le CSV mérite une mention spéciale, parce que c'est le piège tendu à tout le
monde : un CSV avec des guillemets et des virgules dans les champs **n'est pas
découpable** par `cut -d,` ni par `awk -F,`. Le format ressemble à du texte
plat, mais il a une grammaire, et cette grammaire n'est pas régulière. Pour du
CSV réel, il faut un analyseur : `csvtool`, `mlr`, `xsv`, ou le module `csv`
de Python.

Dernier point, qui sert surtout à garder son calme : il arrive qu'un motif
soit pathologiquement lent. Les moteurs à retour sur trace, comme PCRE,
peuvent partir en temps exponentiel sur des motifs à quantificateurs
imbriqués. Les moteurs de `grep` et d'`awk`, eux, construisent un automate
déterministe et restent linéaires, au prix de l'absence d'assertions — ce qui
explique pourquoi `grep` sans `-P` est à la fois plus limité et plus robuste.
---

## 2.4 `grep` — garder ou jeter des lignes

`grep` répond à une seule question, pour chaque ligne : correspond-elle au
motif ? Son nom vient de la commande `ed` qui faisait déjà cela —
`g/re/p`, *globally search a regular expression and print*. Cinquante ans
plus tard la commande s'écrit pareil, et c'est sans doute le programme le plus
appelé de tout l'écosystème.

### Les options qui servent vraiment

```bash
grep motif fichier              # lignes correspondantes
grep -i motif fichier           # insensible à la casse
grep -v motif fichier           # inverser : les lignes qui ne correspondent pas
grep -n motif fichier           # avec le numéro de ligne
grep -c motif fichier           # compter les lignes correspondantes
grep -l motif *.txt             # seulement les noms de fichiers
grep -L motif *.txt             # les fichiers qui ne correspondent pas
grep -o motif fichier           # seulement la partie correspondante
grep -w mot fichier             # mot entier
grep -x ligne fichier           # ligne entière
grep -q motif fichier           # rien afficher, répondre par le code de retour
grep -r motif repertoire/       # récursif
grep -E 'a|b' fichier           # regex étendue
grep -F 'chaîne' fichier        # chaîne littérale, pas de regex
grep -P '\d+' fichier           # regex Perl
grep -A3 -B3 motif fichier      # 3 lignes après, 3 avant
grep -C3 motif fichier          # 3 lignes de contexte des deux côtés
grep -m5 motif fichier          # s'arrêter après 5 correspondances
grep -f motifs.txt fichier      # lire les motifs dans un fichier
```

Quatre de ces options changent la façon de travailler.

**`-q`, pour tester.** `grep -q` n'affiche rien et rend 0 s'il a trouvé. C'est
la forme correcte d'un test dans un script, et elle s'arrête à la première
correspondance au lieu de lire tout le fichier :

```bash
if grep -q "^PRETS=oui" /etc/application.conf; then
    demarrer_le_service
fi
```

**`-o`, pour extraire.** Au lieu de la ligne, `grep -o` affiche la portion qui
correspond, une par ligne. Associé à `-P`, cela remplace souvent un `sed`
complet :

```bash
grep -oP '\b\d{1,3}(\.\d{1,3}){3}\b' journal.log | sort -u   # les IPv4 du journal
grep -oE '[[:alnum:]._%+-]+@[[:alnum:].-]+' courriers.txt    # les adresses
```

**`-F`, pour la vitesse et la littéralité.** Sans regex à compiler, `grep -F`
est nettement plus rapide, et surtout il ne surprend pas : un point reste un
point.

```bash
grep -F '198.51.100.1' access.log   # pas d'interprétation du point
grep -Ff ips_a_bannir.txt access.log  # des milliers de motifs littéraux
```

La combinaison `-Ff` est l'arme contre les grandes listes : `grep` construit
un automate unique pour tous les motifs du fichier et lit l'entrée une seule
fois. Comparer dix mille adresses à un journal d'un million de lignes prend
quelques secondes, là où une boucle shell prendrait des heures.

**`-r` avec `--include`, pour fouiller un dépôt.**

```bash
grep -rn --include='*.py' 'def traiter' .
grep -rn --exclude-dir=.git 'TODO' .
grep -rl 'ancienne_fonction' src/ | xargs sed -i 's/ancienne_fonction/nouvelle/g'
```

Ce dernier pipeline est le remplacement global dans un projet : `grep -rl`
donne la liste des fichiers concernés, `xargs sed -i` les réécrit. Trois
commandes, et c'est l'opération que les éditeurs présentent comme une
fonctionnalité.

### Ce que `grep` ne fait pas

`grep` travaille **ligne par ligne**, et c'est sa limite structurelle. Un motif
qui s'étend sur deux lignes lui échappe. Il n'a ni mémoire ni état : il ne peut
pas dire « affiche la ligne qui suit la troisième occurrence », ni « affiche
les lignes entre tel marqueur et tel autre ».

Ces besoins sont exactement ceux de `sed` et d'`awk`. Le partage est net :

| Besoin | Outil |
|---|---|
| Garder ou jeter des lignes selon un motif | `grep` |
| Modifier le contenu des lignes | `sed` |
| Travailler sur des plages entre deux marqueurs | `sed` ou `awk` |
| Travailler champ par champ | `awk` |
| Compter, agréger, calculer | `awk` |
| Mémoriser quelque chose d'une ligne à l'autre | `awk` |

### Les variantes modernes

`ripgrep` (`rg`), `ugrep` et `ag` sont des `grep` réécrits, plus rapides sur
une arborescence parce qu'ils parallélisent et respectent `.gitignore`. Ils
valent l'installation pour fouiller du code, et le conteneur de rédaction de ce
livre dispose d'ailleurs d'`ugrep`.

Ils ne remplacent pas `grep` pour autant. Dans un script destiné à durer,
`grep` est présent partout, son comportement est normalisé par POSIX, et il n'a
pas d'opinion sur les fichiers qu'il doit ignorer — ce qui est précisément ce
qu'on veut d'un outil appelé par un programme.

---

## 2.5 `sed` — éditer un flux

`sed` est un éditeur de texte sans écran. Il reçoit un flux, applique un
programme d'édition à chaque ligne, et émet le résultat. Il descend
directement de l'éditeur `ed`, et sa syntaxe est celle des commandes qu'on
tapait dans `ed` — ce qui explique sa concision et son aspect hermétique.

Son intérêt pratique est immense : c'est le seul outil qui permette de modifier
du texte dans un pipeline, sans fichier temporaire, sans charger le fichier en
mémoire, sur un flux de n'importe quelle taille.

### Le modèle d'exécution

Comprendre `sed` demande de comprendre une boucle de cinq temps, qui tourne
une fois par ligne d'entrée :

1. lire la ligne suivante dans l'**espace de travail** (*pattern space*), sans
   son saut de ligne ;
2. appliquer, dans l'ordre, chaque commande du programme dont l'adresse
   correspond ;
3. afficher l'espace de travail, sauf si `-n` a été demandé ;
4. vider l'espace de travail ;
5. recommencer.

Deux conséquences se déduisent de ce modèle, et elles expliquent presque tous
les comportements surprenants de `sed`.

La première : **les commandes s'enchaînent sur le même espace de travail.** Un
`sed 's/a/b/; s/b/c/'` transforme `a` en `c`, parce que la deuxième
substitution voit le résultat de la première. C'est une fonctionnalité, et
c'est aussi un piège quand on écrit deux substitutions sans y penser.

La seconde : **`sed` ne voit qu'une ligne à la fois**, sauf si on le lui fait
changer d'avis avec `N`, `n`, `H`, `G` et `x`, qui sont décrits plus loin.

Il existe un second tampon, l'**espace de réserve** (*hold space*), qui n'est
jamais affiché et qui survit d'une ligne à l'autre. C'est la seule mémoire de
`sed`, et c'est elle qui le rend, techniquement, Turing-complet.

### La substitution

La commande `s` est 90 % de l'usage de `sed`.

```bash
sed 's/ancien/nouveau/' fichier       # première occurrence de chaque ligne
sed 's/ancien/nouveau/g' fichier      # toutes les occurrences
sed 's/ancien/nouveau/2' fichier      # la deuxième occurrence seulement
sed 's/ancien/nouveau/3g' fichier     # de la troisième à la fin
sed 's/ancien/nouveau/I' fichier      # insensible à la casse (GNU)
sed 's/ancien/nouveau/w trace.txt' f  # écrire les lignes modifiées dans un fichier
sed 's/ancien/nouveau/p' fichier      # afficher les lignes modifiées (avec -n)
```

Dans le remplacement, `&` représente tout ce qui a été reconnu, et `\1` à `\9`
les groupes capturés :

```
$ echo "jean dupont" | sed -E 's/(\w+) (\w+)/\2, \1/'
dupont, jean
```

```bash
sed -E 's/[0-9]+/[&]/g' fichier         # encadrer chaque nombre
sed -E 's/^/> /' message.txt            # citer un message
sed -E 's/$/;/' lignes.txt              # ajouter un point-virgule
```

GNU sed ajoute les conversions de casse, qui sont souvent exactement ce qu'il
faut et qui respectent la locale, là où `tr` échouerait :

```
$ echo "café" | sed 's/.*/\U&/'
CAFÉ
```

| Séquence | Effet |
|---|---|
| `\U`, `\L` | tout en majuscules, en minuscules, jusqu'à `\E` |
| `\u`, `\l` | le caractère suivant seulement |
| `\E` | fin de la conversion |

Le délimiteur de `s` n'est pas obligatoirement `/`. C'est le détail qui rend
lisibles les substitutions sur des chemins :

```bash
sed 's|/usr/local/bin|/opt/bin|g' script.sh      # au lieu de s/\/usr\/local…
sed 's#http://#https://#g' config.txt
```

### Les adresses

Chaque commande peut être restreinte à certaines lignes.

| Adresse | Sélectionne |
|---|---|
| `5` | la ligne 5 |
| `$` | la dernière ligne |
| `5,10` | les lignes 5 à 10 |
| `5,$` | de la ligne 5 à la fin |
| `/motif/` | les lignes correspondant au motif |
| `/debut/,/fin/` | de la première correspondance de `debut` à celle de `fin` |
| `/motif/,+3` | la correspondance et les trois lignes suivantes (GNU) |
| `0~3` | une ligne sur trois (GNU) |
| `1~2` | les lignes impaires (GNU) |
| `/motif/!` | la négation : toutes les lignes *sauf* celles qui correspondent |

La plage entre deux motifs est la fonctionnalité qu'on ne trouve nulle part
ailleurs, et elle sert tous les jours :

```
$ printf 'x\nDEBUT\na\nb\nFIN\ny\n' | sed -n '/DEBUT/,/FIN/p'
DEBUT
a
b
FIN
```

```bash
sed -n '/^\[reseau\]/,/^\[/p' config.ini     # une section d'un fichier INI
sed -n '/BEGIN CERTIFICATE/,/END CERTIFICATE/p' chaine.pem   # un certificat
sed '/^#/d; /^$/d' config.conf               # ôter commentaires et lignes vides
```

### Les autres commandes

```bash
sed -n '10,20p' fichier        # p : afficher
sed '5d' fichier               # d : supprimer
sed '2,5d' fichier             # supprimer une plage
sed '/motif/d' fichier         # supprimer par motif
sed '3i\texte' fichier         # i : insérer avant
sed '3a\texte' fichier         # a : ajouter après
sed '3c\texte' fichier         # c : remplacer la ligne
sed '/motif/q' fichier         # q : quitter — s'arrête de lire
sed 'y/abc/xyz/' fichier       # y : translittérer, comme tr
sed -n '$=' fichier            # = : afficher le numéro de ligne
sed -n '/motif/w extrait.txt' f  # w : écrire dans un fichier
sed 's/a/b/; T; s/c/d/' f      # T : brancher si la substitution a échoué
```

`q` mérite une mention : il arrête `sed`, donc il arrête la lecture. C'est la
façon la plus rapide d'extraire le début d'un fichier énorme selon une
condition, parce qu'on ne lit pas la suite :

```bash
sed '1000q' enorme.log            # équivaut à head -1000, sans lire le reste
sed -n '/^FIN_ENTETE/q;p' f.txt   # tout jusqu'au marqueur, puis stop
```

Et `w` permet de ventiler un flux en plusieurs fichiers en une seule passe :

```
$ sed -n '/Paris/w paris.txt' p.csv
$ cat paris.txt
Alice;30;45000;Paris
Carol;35;38000;Paris
```

### L'édition en place

```bash
sed -i 's/ancien/nouveau/g' fichier.txt        # modifier le fichier
sed -i.bak 's/http:/https:/g' config.txt       # avec une sauvegarde .bak
sed -i 's/a/b/g' *.conf                        # plusieurs fichiers
```

`-i` n'est pas magique et il n'est pas standard POSIX : GNU sed écrit un
fichier temporaire et le renomme par-dessus l'original. Trois conséquences
pratiques, et la troisième a déjà fait perdre des données à beaucoup de monde :

- le fichier change d'inode, donc les liens physiques sont rompus ;
- les permissions et le propriétaire sont normalement préservés, mais pas les
  attributs étendus ni le contexte SELinux dans tous les cas ;
- **`-i` sans sauvegarde est irréversible**, et un motif mal écrit détruit le
  fichier sans avertissement.

La discipline est simple : toujours essayer sans `-i` d'abord, regarder le
résultat, et seulement ensuite ajouter `-i`. Ou utiliser `-i.bak`, qui coûte
un fichier et évite une mauvaise soirée.

> **Avertissement.** `sed -i` sur un lien symbolique remplace le lien par un
> fichier régulier, sauf avec `--follow-symlinks`. Sur `/etc`, où beaucoup de
> fichiers sont des liens gérés par `alternatives` ou par `systemd`, c'est un
> vrai danger.

### Le multiligne, et l'espace de réserve

Les six commandes qui franchissent la frontière de la ligne sont la partie
difficile de `sed`, et elles ne servent qu'une fois de temps en temps — mais
cette fois-là, rien d'autre ne fait l'affaire.

| Commande | Effet |
|---|---|
| `n` | affiche l'espace de travail et lit la ligne suivante dedans |
| `N` | **ajoute** la ligne suivante à l'espace de travail, séparée par `\n` |
| `D` | supprime jusqu'au premier `\n` et relance le cycle sans relire |
| `h`, `H` | copie, ajoute l'espace de travail dans l'espace de réserve |
| `g`, `G` | copie, ajoute l'espace de réserve dans l'espace de travail |
| `x` | échange les deux espaces |

Deux exemples valent mieux qu'une explication. D'abord, grouper les lignes par
paires, avec `N` :

```
$ printf '1\n2\n3\n4\n' | sed -n 'N;s/\n/ /p'
1 2
3 4
```

Ensuite, le classique : inverser l'ordre des lignes d'un fichier, ce qui est
exactement ce que fait `tac`, avec l'espace de réserve pour seule mémoire :

```
$ printf '1\n2\n3\n' | sed -n '1!G;h;$p'
3
2
1
```

Le programme se lit ainsi : sauf à la première ligne (`1!`), ajouter l'espace
de réserve à l'espace de travail (`G`) ; puis copier le tout dans l'espace de
réserve (`h`) ; et à la dernière ligne seulement (`$`), afficher (`p`). Le
fichier est accumulé à l'envers, puis émis d'un coup.

Et l'usage le plus utile de tous : recoller les lignes de continuation d'un
fichier de configuration, avec une boucle et une étiquette :

```
$ printf 'a\\\nb\nc\n' | sed -e ':a' -e '/\\$/N; s/\\\n//; ta'
ab
c
```

`:a` définit une étiquette, `ta` y branche si la dernière substitution a
réussi. C'est une boucle, dans un éditeur de flux de 1974.

> **Note.** Si un programme `sed` dépasse trois lignes ou commence à utiliser
> l'espace de réserve, c'est presque toujours le signe qu'il faut passer à
> `awk`. `sed` est imbattable sur la substitution et sur les plages ; au-delà,
> sa concision devient de l'illisibilité, et son programme n'aura pas de
> commentaires ni de noms de variables pour aider le prochain lecteur.

### `sed` ou `awk` ?

```bash
# remplacer le troisième champ d'un CSV — pénible en sed :
sed -E 's/^(([^,]*,){2})[^,]*/\1NOUVEAU/' fichier.csv

# naturel en awk :
awk -F',' 'BEGIN{OFS=","} {$3="NOUVEAU"; print}' fichier.csv
```

La ligne de partage est celle-ci : `sed` voit du **texte**, `awk` voit des
**enregistrements découpés en champs**. Dès que la position d'une donnée
compte, `awk` l'exprime directement et `sed` doit la reconstruire à coups de
groupes de capture.

---

## 2.6 `awk` — le texte structuré

`awk` est le point culminant de ce chapitre. Ce n'est pas un filtre : c'est un
**langage de programmation complet**, spécialisé dans une forme de données —
des enregistrements découpés en champs. Il a été écrit en 1977 par Alfred Aho,
Peter Weinberger et Brian Kernighan, dont il porte les initiales, et il est
resté une référence : son manuel tient en soixante pages, et il n'a eu besoin
d'aucune refonte depuis cinquante ans.

Sa raison d'être est exactement celle qui manquait à la fin de 2.1. Un flux de
texte n'a pas de structure déclarée ; `awk` lui en impose une, à peu de frais,
et donne aussitôt les moyens de calculer dessus.

### Le modèle

Trois idées, et tout le reste en découle.

**Un : l'entrée est une suite d'enregistrements.** Par défaut, un
enregistrement est une ligne. Le séparateur est la variable `RS`, qu'on peut
changer.

**Deux : chaque enregistrement est découpé en champs.** Les champs sont `$1`,
`$2`, … et `$0` est l'enregistrement entier. Le séparateur est `FS`, par défaut
« toute suite d'espaces et de tabulations ». `NF` donne le nombre de champs, ce
qui permet `$NF` pour le dernier champ et `$(NF-1)` pour l'avant-dernier.

**Trois : un programme `awk` est une liste de règles `motif { action }`.** Pour
chaque enregistrement, `awk` évalue chaque motif, et exécute l'action de ceux
qui sont vrais. Un motif sans action veut dire « afficher » ; une action sans
motif veut dire « pour tout enregistrement ».

```bash
awk 'motif { action }' fichier
awk '{ action }' fichier            # pour chaque ligne
awk 'motif' fichier                 # afficher les lignes qui correspondent
awk 'BEGIN { action }' fichier      # avant toute lecture
awk 'END { action }' fichier        # après la dernière ligne
```

`BEGIN` et `END` sont deux motifs spéciaux qui transforment `awk` en outil
d'agrégation : on initialise dans `BEGIN`, on accumule dans les règles, on
conclut dans `END`.

### Les variables internes

| Variable | Rôle |
|---|---|
| `$0` | l'enregistrement entier |
| `$1`…`$NF` | les champs |
| `NF` | nombre de champs de l'enregistrement courant |
| `NR` | numéro d'enregistrement depuis le début |
| `FNR` | numéro d'enregistrement dans le fichier courant |
| `FILENAME` | nom du fichier courant |
| `FS` | séparateur de champs en entrée |
| `OFS` | séparateur de champs en sortie |
| `RS` | séparateur d'enregistrements en entrée |
| `ORS` | séparateur d'enregistrements en sortie |
| `SUBSEP` | séparateur des indices de tableau multiples |
| `ENVIRON` | tableau des variables d'environnement |
| `CONVFMT`, `OFMT` | format de conversion nombre vers chaîne |

`NR` et `FNR` sont les deux variables à retenir en premier : leur différence
est le fondement de l'idiome à deux fichiers qui termine cette section.

### Sélectionner

```bash
awk '$3 > 40000' emp.txt                  # comparaison numérique
awk '$1 == "Alice"' emp.txt               # égalité de chaîne
awk '$4 ~ /^Par/' emp.txt                 # le champ correspond au motif
awk '$4 !~ /^Par/' emp.txt                # ne correspond pas
awk '/erreur/ && !/ignorer/' journal.log  # combinaison booléenne
awk 'NF == 0' fichier                     # les lignes vides
awk 'NF > 5' fichier                      # plus de cinq champs
awk 'NR >= 10 && NR <= 20' fichier        # une plage de lignes
awk 'length($0) > 80' fichier             # les lignes trop longues
awk '/DEBUT/,/FIN/' fichier               # une plage entre deux motifs
awk 'END { print NR }' fichier            # compter les lignes, comme wc -l
```

La comparaison de `awk` est typée dynamiquement, et c'est à la fois ce qui le
rend agréable et ce qui exige de l'attention. `$3 > 40000` compare des nombres
si `$3` ressemble à un nombre, et des chaînes sinon. Un champ contenant `12 ans`
sera traité comme le nombre 12 dans un contexte numérique. C'est le confort du
texte non typé — et sa principale faiblesse, sur laquelle nous reviendrons
en 2.8.

### Afficher

`print` sépare ses arguments par `OFS` et termine par `ORS` :

```bash
awk '{print $1, $3}' emp.txt           # séparés par OFS (espace par défaut)
awk '{print $1 $3}' emp.txt            # collés, sans séparateur
awk -v OFS=';' '{print $1, $3}' e.txt  # séparateur personnalisé
awk '{print NR": "$0}' fichier         # numéroter
awk '{print $NF}' fichier              # dernier champ
awk '{print > "sortie.txt"}' f         # écrire dans un fichier
awk '{print > ($4 ".txt")}' p.csv      # un fichier par valeur du champ 4
```

Cette dernière forme est remarquable : `awk` ouvre autant de fichiers de sortie
qu'il y a de valeurs distinctes, et ventile le flux. Une ligne de code pour
découper un gros fichier par catégorie.

`printf` suit la syntaxe du C et sert dès qu'il faut aligner :

```
$ awk -F';' 'BEGIN{printf "%-10s %3s %9s\n","NOM","AGE","SALAIRE"}
             {printf "%-10s %3d %9.2f\n",$1,$2,$3}' p.csv
NOM        AGE   SALAIRE
Alice       30  45000.00
Bob         25  52000.00
Carol       35  38000.00
Dan         41  61000.00
```

| Format | Sens |
|---|---|
| `%s` | chaîne |
| `%d`, `%i` | entier |
| `%f`, `%.2f` | flottant, avec deux décimales |
| `%e` | notation scientifique |
| `%x`, `%o` | hexadécimal, octal |
| `%c` | caractère |
| `%%` | un pour cent littéral |
| `%-10s` | aligné à gauche sur dix colonnes |
| `%*d` | largeur donnée par l'argument suivant |

### Les séparateurs

```bash
awk -F':' '{print $1}' /etc/passwd        # séparateur simple
awk -F',' '{print $2}' fichier.csv        # CSV sans guillemets
awk -F'\t' '{print $2}' fichier.tsv       # tabulation
awk -F'[,;]' '{print $2}' fichier         # une regex : virgule ou point-virgule
awk -F' *, *' '{print $2}' fichier        # virgule entourée d'espaces
awk -v FS=':' -v OFS=',' '{print $1,$6}' /etc/passwd
awk 'BEGIN{FS=":"} {print $1}' /etc/passwd  # équivalent
```

Le séparateur peut être une expression régulière complète, ce qui est la
réponse à la moitié des formats mal faits qu'on reçoit. Multi-caractères
inclus :

```
$ echo "aXXbXXc" | awk -F'XX' '{print $2}'
b
```

Un piège mérite d'être connu, parce qu'il est contre-intuitif. Changer `OFS` ne
suffit pas à changer la sortie de `print` : `awk` ne reconstruit `$0` que si un
champ a été **modifié**. D'où l'idiome `$1=$1`, qui ne change rien mais force
la reconstruction :

```
$ echo "a:b:c" | awk -F: -v OFS=- '{print}'
a:b:c
$ echo "a:b:c" | awk -F: -v OFS=- '{$1=$1; print}'
a-b-c
```

Enfin, `RS` change la notion d'enregistrement, et le cas `RS=""` est le plus
utile : il active le **mode paragraphe**, où un enregistrement est un bloc
séparé par des lignes vides, et où le saut de ligne devient un séparateur de
champs en plus de `FS`.

```
$ printf 'a1\na2\n\nb1\nb2\n' | awk -v RS= '{print NR": "$1"/"$2}'
1: a1/a2
2: b1/b2
```

C'est la façon de traiter un fichier `.ini`, un courriel, un en-tête HTTP, ou
la sortie de `lspci -v` — tout format où l'unité logique est un bloc et non
une ligne.

### Calculer et agréger

C'est le domaine où `awk` n'a pas de concurrent parmi les filtres.

```bash
awk '{s += $3} END {print "Total :", s}' emp.txt
awk '{s += $3} END {print "Moyenne :", s/NR}' emp.txt
awk 'NR==1 || $3>max {max=$3; qui=$1} END {print qui, max}' emp.txt
awk '{s += $3; s2 += $3*$3} END {print sqrt(s2/NR - (s/NR)^2)}' emp.txt
awk '{if (min=="" || $3<min) min=$3} END {print min}' emp.txt
```

Les variables n'ont pas besoin d'être déclarées, et une variable non
initialisée vaut 0 dans un contexte numérique et la chaîne vide dans un
contexte de chaîne. C'est ce qui permet `s += $3` sans préambule — et c'est
aussi ce qui fait qu'une faute de frappe dans un nom de variable ne produit
aucune erreur, juste un zéro. `gawk --lint` signale ces cas.

Les fonctions mathématiques disponibles sont `sqrt`, `exp`, `log`, `sin`,
`cos`, `atan2`, `int`, `rand` et `srand`.

### Les tableaux associatifs

Tout tableau `awk` est associatif : les indices sont des chaînes. C'est la
structure de données qui fait de `awk` un outil d'analyse et non un simple
filtre.

```bash
# compter les occurrences de chaque valeur
awk '{n[$1]++} END {for (k in n) print k, n[k]}' fichier

# somme par catégorie
awk -F';' '{s[$4] += $3} END {for (v in s) print v, s[v]}' p.csv

# dédoublonner sans trier, en gardant l'ordre d'apparition
awk '!vu[$0]++' fichier

# dédoublonner sur une clé
awk '!vu[$1]++' fichier

# tester l'appartenance
awk '$1 in connus { print "déjà vu :", $1 }' fichier
```

L'idiome `awk '!vu[$0]++'` vaut d'être décortiqué, parce qu'il est partout. À
la première rencontre d'une ligne, `vu[$0]` vaut 0, donc `!0` est vrai, donc la
ligne est affichée — et le `++` la marque. Aux rencontres suivantes, `vu[$0]`
est non nul, `!` le rend faux, la ligne est jetée. C'est un `sort -u` qui
préserve l'ordre d'origine et ne lit le fichier qu'une fois.

Un rapport complet par catégorie tient en une ligne :

```
$ awk -F';' '{s[$4]+=$3; n[$4]++}
             END {for (v in s) printf "%-8s %2d %8.0f\n", v, n[v], s[v]/n[v]}' p.csv \
  | sort
Lille     1    61000
Lyon      1    52000
Paris     2    41500
```

Ville, effectif, salaire moyen. L'équivalent SQL serait
`SELECT ville, COUNT(*), AVG(salaire) FROM … GROUP BY ville`, et l'équivalent
tableur demanderait un tableau croisé dynamique.

> **Note.** L'ordre de parcours de `for (k in tableau)` n'est **pas défini**.
> Il ne faut jamais compter dessus : on canalise la sortie dans `sort`, comme
> ci-dessus, ou bien on utilise `PROCINFO["sorted_in"]` de gawk. Un script qui
> semble trier correctement par hasard cassera sur une autre version d'`awk`.

Les tableaux à plusieurs indices existent, via `SUBSEP` :

```
$ awk -F';' '{c[$4, ($2>30 ? "senior" : "junior")]++}
             END {for (k in c) {split(k, p, SUBSEP); print p[1], p[2], c[k]}}' p.csv \
  | sort
Lille senior 1
Lyon junior 1
Paris junior 1
Paris senior 1
```

`awk` concatène les indices avec `SUBSEP`, et `split` les sépare au retour.
C'est un tableau croisé à deux dimensions, en trois lignes.

### Les fonctions de chaîne

| Fonction | Effet |
|---|---|
| `length(s)` | longueur |
| `substr(s, i, n)` | sous-chaîne depuis la position `i` (à partir de 1) |
| `index(s, t)` | position de `t` dans `s`, ou 0 |
| `split(s, t, sep)` | découpe `s` dans le tableau `t`, rend le nombre d'éléments |
| `sub(re, r)` | remplace la première occurrence dans `$0` |
| `gsub(re, r, cible)` | remplace toutes les occurrences, rend le compte |
| `match(s, re)` | position de la correspondance, et fixe `RSTART`, `RLENGTH` |
| `sprintf(fmt, …)` | formate dans une chaîne |
| `toupper(s)`, `tolower(s)` | changement de casse |
| `gensub(re, r, h, s)` | substitution qui **rend** le résultat (gawk) |

```bash
awk '{gsub(/[0-9]/, "#"); print}' fichier         # masquer les chiffres
awk '{print substr($0, 1, 40)}' fichier           # tronquer à 40 caractères
awk '{n = gsub(/a/, "a"); print n, $0}' fichier   # compter les « a » par ligne
awk '{split($0, m, "-"); print m[3]"/"m[2]"/"m[1]}' dates.txt  # ISO vers français
```

`gensub` est propre à gawk et résout un défaut réel de `sub`/`gsub` : celles-ci
modifient leur cible au lieu de rendre un résultat, ce qui empêche de les
composer.

```
$ echo "a-b-c" | awk '{print gensub(/-/, "+", "g")}'
a+b+c
```

### Les fonctions définies par l'utilisateur

`awk` accepte des fonctions, avec des paramètres, et c'est ce qui en fait un
langage plutôt qu'une notation.

```
$ awk -F';' 'function impot(s) { return s > 50000 ? s*0.3 : s*0.2 }
             {printf "%s %.0f\n", $1, impot($3)}' p.csv
Alice 9000
Bob 15600
Carol 7600
Dan 18300
```

Une particularité à connaître : il n'y a pas de variables locales. La
convention consiste à déclarer les variables de travail comme paramètres
supplémentaires, que l'appelant ne fournit pas :

```awk
function joindre(tab, n, sep,    i, r) {    # i et r sont locaux par convention
    r = tab[1]
    for (i = 2; i <= n; i++) r = r sep tab[i]
    return r
}
```

Les espaces avant `i, r` sont purement cosmétiques et signalent au lecteur que
ces deux paramètres sont des variables locales. C'est une convention, pas une
règle du langage — un rappel que `awk` est un langage de 1977.

### Les structures de contrôle

```awk
if (condition) { … } else { … }
for (i = 1; i <= NF; i++) { … }
for (cle in tableau) { … }
while (condition) { … }
do { … } while (condition)
next          # passer à l'enregistrement suivant
nextfile      # passer au fichier suivant (gawk)
exit code     # arrêter, en exécutant END
break, continue
```

`next` est la commande qui structure les programmes `awk` lisibles : au lieu
d'imbriquer des conditions, on sort tôt.

```awk
/^#/   { next }           # ignorer les commentaires
NF == 0 { next }          # ignorer les lignes vides
         { traiter() }    # tout le reste
```

### Entrées et sorties extérieures

`awk` peut lire et écrire ailleurs que dans son flux, ce qui le rend capable de
piloter d'autres commandes — un point qui servira dans la seconde moitié de ce
chapitre.

```bash
# lire la sortie d'une commande
awk 'BEGIN { "date +%Y" | getline annee; print "annee=" annee }'

# lire un fichier ligne par ligne
awk 'BEGIN { while ((getline l < "liste.txt") > 0) print "lu: " l }'

# écrire dans une commande
awk '{print $1 | "sort"} END {close("sort")}' fichier

# écrire sur stderr
awk '{if (NF != 3) print "ligne " NR " malformée" > "/dev/stderr"}' fichier

# lire l'environnement
awk 'BEGIN { print ENVIRON["HOME"] }'
```

```
$ awk 'BEGIN{ "date +%Y" | getline a; print "annee="a }'
annee=2026
```

Il faut fermer les flux avec `close()` quand on en ouvre beaucoup : `awk` a
une limite au nombre de descripteurs simultanés, et un script qui ventile vers
mille fichiers l'atteindra.

### L'idiome à deux fichiers

C'est le plus rentable de tous. `NR == FNR` est vrai uniquement pendant la
lecture du **premier** fichier, puisque `FNR` repart à 1 au fichier suivant. On
charge donc le premier fichier dans un tableau, puis on traite le second.

```
$ awk 'NR==FNR { sal[$1]=$2; next } $1 in sal { print $2, sal[$1] }' \
      sal.txt e2.txt
Alice 45000
Carol 52000
```

C'est une jointure, sans tri préalable, en une ligne, avec le contrôle complet
de la sortie. Les variantes sont immédiates :

```bash
# lignes de b.txt absentes de a.txt
awk 'NR==FNR {vu[$0]; next} !($0 in vu)' a.txt b.txt

# filtrer un journal avec une liste d'adresses
awk 'NR==FNR {bloque[$1]; next} $1 in bloque' liste.txt access.log

# enrichir un fichier avec un dictionnaire
awk -F';' 'NR==FNR {lib[$1]=$2; next} {print $0 ";" lib[$1]}' codes.csv data.csv
```

### Deux études de cas

**Analyser un journal web.** Compter les requêtes par code de réponse, avec le
volume transféré, en une seule lecture du fichier :

```bash
awk '{codes[$9]++; octets[$9] += $10}
     END {printf "%-6s %8s %12s\n", "CODE", "NOMBRE", "OCTETS"
          for (c in codes) printf "%-6s %8d %12d\n", c, codes[c], octets[c]}' \
    access.log | sort -k1,1
```

Le pipeline équivalent en `grep`/`sort`/`uniq` demanderait une passe par code
de réponse. `awk` fait tout en une passe, parce qu'il a de la mémoire.

**Convertir un relevé en table.** Un fichier à largeur fixe, avec en-tête et
pied de page à ignorer, vers du CSV propre :

```bash
awk 'NR <= 2 || /^-+$/ || /^Total/ { next }
     { date = substr($0, 1, 10)
       libelle = substr($0, 12, 30)
       montant = substr($0, 42, 12)
       gsub(/^ +| +$/, "", libelle)
       gsub(/[ ,]/, "", montant)
       printf "%s,\"%s\",%s\n", date, libelle, montant }' releve.txt
```

Sélection par règles, extraction par position, nettoyage par `gsub`, sortie
formatée. C'est le genre de tâche pour laquelle on installe une bibliothèque
dans un langage généraliste, et qui tient en huit lignes d'`awk` déjà installé.

### Les variantes d'`awk`

| Implémentation | Statut |
|---|---|
| `gawk` | GNU awk, le plus riche ; par défaut sur la plupart des distributions |
| `mawk` | très rapide, POSIX strict, souvent `awk` sur Debian |
| `busybox awk` | minimal, pour l'embarqué |
| `onetrue awk`, `bwk` | l'awk original de Kernighan, maintenu, support UTF-8 depuis 2023 |

Sur la machine de rédaction, `awk` est `gawk 5.3.2`. Les fonctionnalités qui
n'existent qu'en gawk et qu'on utilise sans y penser : `gensub`,
`PROCINFO["sorted_in"]`, `nextfile`, `--lint`, les expressions régulières
d'intervalle en mode par défaut, les tableaux à plusieurs dimensions réels,
et les grands nombres avec `-M`. Un script destiné à plusieurs systèmes se
vérifie avec `gawk --posix` ou avec `mawk`.

### Quand s'arrêter

`awk` est un langage complet, et c'est précisément pour cela qu'il faut savoir
en sortir. Trois signaux :

- le programme dépasse une cinquantaine de lignes et mériterait d'être
  découpé en fichiers ;
- il faut des structures de données autres qu'un tableau associatif plat ;
- il faut lire un format réel — JSON, XML, CSV avec guillemets, YAML — qui
  demande un analyseur et non un découpage.

Dans ces trois cas, Python ou Perl sont plus lisibles et plus maintenables.
Mais le seuil est beaucoup plus haut qu'on ne le croit : un grand nombre de
scripts Python de cent lignes qu'on rencontre en production sont des
programmes `awk` de dix lignes écrits par quelqu'un qui ne connaissait
pas `awk`.
---

## 2.7 Fichiers, archives et binaires

Le texte ne vit pas en l'air : il vit dans des fichiers, qu'il faut trouver,
comparer, archiver, et parfois inspecter alors qu'ils ne sont pas du texte du
tout. Cette section complète l'outillage.

### Trouver : `find`

`find` parcourt une arborescence et évalue une expression sur chaque entrée.
Il ne lit pas stdin : il produit un flux. C'est le point d'entrée de la plupart
des pipelines qui touchent à des fichiers.

```bash
find /etc -type f -name '*.conf'           # par nom
find . -iname '*.JPG'                      # sans tenir compte de la casse
find . -type d -empty                      # répertoires vides
find . -type l -xtype l                    # liens symboliques cassés
find . -mtime -1                           # modifiés depuis moins d'un jour
find . -mmin -30                           # modifiés depuis moins de 30 minutes
find . -newer reference.txt                # plus récents qu'un fichier donné
find . -size +100M                         # plus de 100 Mio
find . -user alice -perm -o+w              # à alice et accessibles en écriture à tous
find . -maxdepth 2 -mindepth 1             # borner la profondeur
find . -name '*.o' -delete                 # supprimer
find . -name '*.log' -printf '%s %p\n'     # format personnalisé
find . -path './cache' -prune -o -print    # exclure une branche
```

Trois points méritent plus qu'une ligne.

**Les actions terminales.** `find` sait exécuter lui-même, et les deux formes
ne sont pas équivalentes :

```bash
find . -name '*.tmp' -exec rm {} \;        # un processus rm par fichier
find . -name '*.tmp' -exec rm {} +         # regroupe, comme xargs
find . -name '*.tmp' -print0 | xargs -0 rm # équivalent, avec parallélisme possible
```

La forme `+` regroupe les arguments comme `xargs` et doit être préférée à `\;`
dès qu'il y a plus d'une poignée de fichiers. Et `-execdir` exécute depuis le
répertoire du fichier, ce qui évite une classe d'attaques par lien symbolique.

**Le format de `-printf`.** C'est la façon de faire produire à `find` du texte
exploitable directement :

```
$ find . -maxdepth 1 -name '*.txt' -printf '%s %p\n' | sort -rn | head -3
43 ./emp.txt
42 ./paris.txt
22 ./e2.txt
```

`%s` la taille, `%p` le chemin, `%T@` la date en secondes, `%u` le
propriétaire, `%m` les permissions en octal. Avec `-printf`, `find` devient un
producteur de table et le reste du pipeline fait l'analyse.

**L'ordre des opérateurs.** L'expression de `find` est booléenne, avec `-a`
implicite, `-o` pour le ou, `!` pour la négation et des parenthèses à échapper.
Comme `-print` est une action qui rend vrai, l'ordre change le résultat :

```bash
find . -name '*.c' -o -name '*.h' -print       # n'affiche que les .h
find . \( -name '*.c' -o -name '*.h' \) -print # affiche les deux
```

C'est le bogue le plus courant de `find`, et il est silencieux.

> **Note.** `-size` arrondit à l'unité supérieure. `find . -size -1k` ne
> renvoie rien même sur un fichier de six octets, parce que six octets occupent
> « un bloc de 1 Kio », qui n'est pas strictement inférieur à 1. Vérifié sur le
> conteneur de rédaction. Pour raisonner en octets exacts, il faut
> `-size -1024c`.

`locate` et `plocate` répondent à la même question en consultant une base de
données reconstruite périodiquement : instantané mais potentiellement périmé.
`which`, `type` et `command -v` cherchent dans `PATH`, ce qui est une question
différente, traitée au chapitre 1.

### Comparer : `diff`, `comm`, `cmp`

Trois outils pour trois questions distinctes.

`diff` répond à « quelles modifications transforment A en B ? » :

```
$ diff -u A B
--- A	2026-12-03 02:24:17.596652712 +0000
+++ B	2026-12-03 02:24:17.596652712 +0000
@@ -1,3 +1,3 @@
-a
 b
 c
+d
```

```bash
diff -u ancien nouveau > correctif.patch   # format unifié, le standard
diff -r rep1/ rep2/                        # récursif
diff -q rep1/ rep2/                        # seulement les noms qui diffèrent
diff -w ancien nouveau                     # ignorer les espaces
diff -y ancien nouveau                     # côte à côte
diff <(sort a.txt) <(sort b.txt)           # comparer après tri
patch -p1 < correctif.patch                # appliquer
```

Le format unifié de `diff` est l'un des formats de texte les plus importants de
l'informatique : c'est celui de `patch`, de `git`, des revues de code et des
listes de diffusion du noyau depuis trente ans. Un format texte, lisible par
un humain et traitable par un programme, qui a survécu à tous ses concurrents
binaires.

`comm` répond à « qu'ont-ils en commun ? », sur deux fichiers **triés**, en
trois colonnes : propre à A, propre à B, commun.

```
$ comm -13 A B
d
```

```bash
comm -12 a.txt b.txt      # seulement les lignes communes
comm -23 a.txt b.txt      # seulement celles propres à A
comm -13 a.txt b.txt      # seulement celles propres à B
```

Les chiffres suppriment des colonnes, ce qui donne les trois opérations
d'ensemble : intersection, différence, différence inverse. C'est plus rapide et
plus clair qu'un `grep -vf`.

`cmp` répond à « sont-ils identiques, octet pour octet ? » et s'arrête à la
première différence :

```
$ cmp A B
A B differ: byte 1, line 1
$ echo $?
1
```

Sur deux fichiers binaires de plusieurs gigaoctets, `cmp -s` est la bonne
réponse — `diff` essaierait de calculer un plus long sous-ensemble commun et y
passerait la journée.

### Archiver et comprimer

Unix sépare deux opérations que les formats Windows réunissent : **archiver**
— mettre plusieurs fichiers dans un seul — et **comprimer** — réduire la
taille d'un flux. `tar` archive, `gzip`, `xz` et `zstd` compriment, et le tube
les relie.

```bash
tar -cf archive.tar repertoire/            # archiver, sans compression
tar -czf archive.tar.gz repertoire/        # avec gzip
tar -cJf archive.tar.xz repertoire/        # avec xz : plus lent, plus compact
tar --zstd -cf archive.tar.zst repertoire/ # avec zstd : rapide et efficace
tar -tf archive.tar.gz                     # lister le contenu
tar -xf archive.tar.gz                     # extraire
tar -xf archive.tar.gz -C /dest            # extraire ailleurs
tar -xf archive.tar.gz chemin/fichier      # extraire un seul membre
tar --exclude='*.o' -czf a.tgz src/        # exclure un motif
```

```
$ tar --zstd -cf t.tar.zst A B && tar --zstd -tf t.tar.zst
A
B
```

`tar` lit et écrit sur stdin et stdout, ce qui est la propriété qui lui donne
tout son intérêt. Copier une arborescence vers une autre machine sans fichier
intermédiaire, par exemple :

```bash
tar -cf - repertoire/ | ssh distant 'tar -xf - -C /destination'
```

Ou sauvegarder en comprimant et en chiffrant à la volée :

```bash
tar -cf - /home/alice | zstd -19 | gpg -c > sauvegarde.tar.zst.gpg
```

Chaque étage est un programme qui ne connaît pas les autres. Le même principe
qu'au chapitre 1, appliqué à des octets qui ne sont plus du texte.

| Compresseur | Compromis |
|---|---|
| `gzip` | universel, rapide, compression modeste |
| `bzip2` | plus compact que gzip, lent, en voie d'abandon |
| `xz` | très compact, compression très lente, décompression correcte |
| `zstd` | rapide à la compression et à la décompression, compact ; le choix actuel |
| `lz4` | extrêmement rapide, compression faible ; pour un flux en direct |

Les versions `z` des outils texte évitent de décomprimer à la main :
`zgrep`, `zless`, `zcat`, `zdiff`, et leurs équivalents `xz` et `zstd`.

```bash
zgrep "ERREUR" /var/log/journal-*.gz       # chercher dans les journaux archivés
zstdcat sauvegarde.zst | tar -tf -         # lister sans décomprimer sur disque
```

### Inspecter un binaire

Trois outils lisent ce qui n'est pas du texte, et chacun est l'outil de
diagnostic d'une situation précise.

`od`, l'historique POSIX, est le meilleur pour voir les caractères invisibles :

```
$ printf 'a\tb\r\n' | od -c
0000000   a  \t   b  \r  \n
0000005
```

```bash
od -c fichier.txt            # caractères avec échappements
od -An -tx1 -N8 fichier.png  # les huit premiers octets, en hexadécimal
od -An -c fichier            # sans les adresses
```

`xxd` affiche l'hexadécimal avec l'ASCII en regard, et sait faire le chemin
inverse :

```
$ printf '\x89PNG' | xxd
00000000: 8950 4e47                                .PNG
```

```bash
xxd -l 64 fichier.bin        # les 64 premiers octets
xxd -s 256 fichier.bin       # à partir de l'offset 256
xxd -p fichier.bin           # hexadécimal brut
xxd fichier > dump.hex       # extraire
xxd -r dump.hex > fichier    # reconstruire après édition
```

L'aller-retour `xxd` / `xxd -r` est la façon la plus simple de modifier un
octet dans un fichier binaire avec un éditeur de texte.

`strings` extrait les suites de caractères imprimables d'un binaire. C'est le
premier réflexe face à un fichier inconnu :

```bash
strings executable | grep -i version
strings document.pdf | less
strings -n 8 fichier.bin | sort -u
```

> **Note.** `strings` appartient à `binutils` et n'est pas installé dans le
> conteneur de rédaction de ce livre ; les trois exemples ci-dessus sont donnés
> d'après la documentation et non vérifiés en local.

Et `file` donne le type d'un fichier d'après son contenu — pas d'après son
extension, qui n'est qu'une convention sous Unix :

```bash
file *                       # type de chaque fichier
file -i document             # type MIME
file -z archive.gz           # regarder à l'intérieur de la compression
```

### Les métadonnées

Les métadonnées de fichiers sont elles aussi exposées comme du texte, ce qui
les rend exploitables par les mêmes outils :

```
$ stat -c '%s %n %U %a' A
6 A me 644
```

```bash
stat -c '%y %n' *                # date de modification et nom
du -sh repertoire/               # taille occupée
du -h --max-depth=1 . | sort -h  # les sous-répertoires, du plus petit au plus grand
df -h                            # espace libre par système de fichiers
lsof -p $$                       # fichiers ouverts par un processus
```

Le `-c` de `stat` est un format, comme celui de `find -printf` : c'est encore
une fois un outil qui accepte de produire exactement le texte dont le pipeline
a besoin. Cette régularité n'est pas un hasard — c'est la conséquence du choix
de l'interface texte, qui oblige chaque outil à offrir un moyen de formater sa
sortie.

---

## 2.8 Texte contre objets : la comparaison honnête

Il est temps de regarder l'objection en face, parce qu'elle est sérieuse et
qu'un livre qui la contournerait ne vaudrait pas la lecture.

### Le coût réel du texte

Reprenons le pipeline de 2.1 :

```bash
awk '{print $1}' access.log | sort | uniq -c | sort -rn | head -10
```

Combien de fois ces données sont-elles analysées ? `awk` découpe chaque ligne
en champs, puis réassemble du texte. `sort` relit ce texte et le découpe à
nouveau pour comparer. `uniq -c` le relit. `sort -rn` le relit et convertit en
nombres. `head` le relit. Cinq analyses pour une donnée qui n'a jamais changé
de nature.

Et ce n'est pas que du temps perdu. Quatre problèmes bien réels en découlent.

**Les types sont perdus à chaque étage.** `sort` ne sait pas que la troisième
colonne est un nombre : il faut le lui dire avec `-n`. Si on l'oublie, le tri
est faux et rien ne proteste. Le fameux `10 < 9` de 2.2 n'est pas une
bizarrerie de `sort` : c'est la conséquence directe de ce qu'un flux de texte
ne porte pas de type.

**La structure est une convention, pas une garantie.** « Le champ 11 est
l'adresse IP » est vrai jusqu'au jour où le format du journal change, où une
ligne contient un espace de plus, où un nom d'utilisateur contient un espace.
Rien ne vérifie cette hypothèse ; le pipeline donne simplement un résultat
faux. Le CSV à guillemets de 2.3 en est l'illustration canonique : le texte
*ressemble* à une table, il n'en est pas une.

**Les caractères spéciaux cassent tout.** Un nom de fichier contenant un
espace, un saut de ligne ou un guillemet casse tout pipeline naïf. C'est
pourquoi `find -print0` et `xargs -0` existent, et pourquoi `IFS` est la
variable la plus dangereuse de bash. Le séparateur fait partie des données, et
rien ne protège le séparateur.

**L'encodage n'est pas dans le flux.** Un fichier ne dit pas s'il est en UTF-8
ou en Latin-1 ; `file` devine et `iconv` convertit, mais aucun des deux ne
*sait*. C'est l'information manquante par excellence.

### Ce que PowerShell fait réellement mieux

Windows PowerShell, sorti en 2006, a pris le problème dans l'autre sens : son
pipeline transporte des **objets .NET**, pas du texte. Il faut reconnaître ce
que cela règle.

```powershell
Get-Process | Where-Object { $_.CPU -gt 100 } | Sort-Object WorkingSet -Descending
```

Il n'y a ici aucune analyse de texte. `CPU` est un nombre parce que c'est un
nombre, `WorkingSet` se trie numériquement sans qu'on le demande, et le nom du
champ ne dépend pas de sa position dans un affichage. Quatre avantages
concrets :

1. **pas de réanalyse** : les données traversent le pipeline sous leur forme
   native ;
2. **les types sont préservés** : un entier reste un entier, une date reste une
   date, donc le tri et la comparaison sont corrects par défaut ;
3. **les champs ont des noms** : `$_.CPU` ne se décale pas si l'affichage
   change, là où `$11` se décale ;
4. **l'interface est découvrable** : `Get-Member` énumère les propriétés d'un
   objet, ce qui remplace la lecture d'une page de manuel pour savoir que
   l'adresse est en colonne 11.

Ce dernier point est le plus fort et le moins souvent cité. Sous Unix, savoir
quel champ contient quoi suppose de lire la documentation de la commande
productrice — ou, plus souvent, de regarder la sortie et de compter sur ses
doigts. Un objet typé se décrit lui-même.

### Ce que le texte fait réellement mieux

L'avantage inverse est d'une autre nature, et il est plus difficile à voir
parce qu'il ne se manifeste pas dans un exemple mais dans la durée.

**Aucun accord préalable n'est nécessaire.** Pour qu'un outil entre dans un
pipeline PowerShell de plein droit, il doit produire des objets .NET, donc
connaître .NET, donc être écrit pour cet écosystème. Pour entrer dans un
pipeline Unix, il faut savoir écrire sur stdout. C'est pourquoi `jq`, écrit en
2012, se branche derrière `curl`, écrit en 1996, sans que ni l'un ni l'autre
n'ait été modifié.

**La compatibilité se compte en décennies.** Un script `awk` de 1985 tourne
aujourd'hui. Le format `diff` unifié de 1990 est celui de `git`. `grep` accepte
les mêmes options qu'il acceptait il y a quarante ans. Cette stabilité n'est
pas de la sentimentalité : elle est la conséquence du fait qu'il n'y a pas
d'interface typée à faire évoluer, donc rien à casser. Un format d'objets, lui,
a des versions, et des versions ont des incompatibilités.

**Le débogage est trivial.** On peut toujours insérer `| tee /tmp/etape3 |` au
milieu d'un pipeline et regarder ce qui passe, avec un éditeur de texte. Un
pipeline d'objets demande un inspecteur.

**N'importe quel langage participe.** Un programme de dix lignes en Python, en
Rust, en Go ou en bash qui lit stdin et écrit stdout est un citoyen de plein
droit du pipeline. Il n'y a ni SDK, ni déclaration, ni enregistrement.

### La réponse moderne : des analyseurs dans le pipeline

La position défendue par ce livre n'est pas que le texte brut suffise à tout.
Elle est que l'interface texte, parce qu'elle est pauvre, **permet d'ajouter
les formats structurés après coup** — ce qu'un pipeline typé ne permet pas,
puisque son type est décidé à l'avance.

C'est exactement ce qui s'est produit. Depuis une quinzaine d'années, des
outils apportent au pipeline Unix le typage qui lui manquait, un format à la
fois, sans rien changer au tube.

**`jq` pour JSON.** C'est devenu l'outil indispensable, parce que JSON est
devenu le format de sortie de toutes les commandes modernes.

```
$ lsblk -J -o NAME,SIZE | jq -r '.blockdevices[] | "\(.name) \(.size)"'
zram0 8G
nvme0n1 476.9G
```

```bash
curl -s https://api.exemple.org/v1/objets \
  | jq -r '.items[] | select(.actif) | [.id, .nom] | @tsv' \
  | sort -k2
echo '[{"a":1,"b":"x"},{"a":2,"b":"y"}]' | jq -r '.[] | [.a,.b] | @csv'
```

Noter le passage de relais : `jq` analyse le JSON — vraie analyse, pas regex —
en extrait des champs typés, puis **repasse au texte** avec `@tsv` ou `@csv`
pour que `sort`, `awk` et `column` reprennent la main. Le pipeline est typé là
où il doit l'être, et plat ailleurs.

**`mlr` (Miller) pour CSV, TSV et JSON.** Miller est, littéralement, `awk`,
`cut`, `sort` et `join` réécrits pour des enregistrements nommés :

```bash
mlr --icsv --opprint cat donnees.csv
mlr --icsv --ojson put '$total = $prix * $quantite' ventes.csv
mlr --icsv stats1 -a mean,max -f salaire -g ville employes.csv
mlr --icsv join -j id -f clients.csv commandes.csv
```

Les champs sont désignés par leur **nom**, les guillemets du CSV sont gérés
correctement, et la jointure ne demande pas de tri. C'est la réponse directe au
point faible nº 2 de la section précédente.

**`yq` pour YAML**, avec la syntaxe de `jq` ; **`xmlstarlet`** pour XML ;
**`xsv`** et **`csvkit`** pour les gros CSV ; **`dasel`** pour plusieurs
formats à la fois.

**`nushell` pour aller au bout de l'idée.** Nushell est un shell dont le
pipeline transporte des tables typées — l'approche PowerShell, appliquée à
Unix :

```nu
ls | where size > 1mb | sort-by modified | first 5
open donnees.csv | group-by ville | transpose ville lignes
sys | get host.name
```

Il sait lire du JSON, du CSV, du TOML, du YAML et du SQLite comme des tables,
et il sait appeler les commandes externes en convertissant leur texte. C'est,
de loin, la tentative la plus sérieuse, et elle mérite d'être essayée.

### Le verdict

Le choix n'est pas entre deux philosophies dont l'une aurait raison. C'est un
arbitrage entre deux propriétés qui ne peuvent pas coexister complètement.

| | Pipeline de texte | Pipeline d'objets |
|---|---|---|
| Entrée d'un nouvel outil | gratuite | demande d'implémenter l'interface |
| Analyse | répétée à chaque étage | faite une fois |
| Types | perdus, à redéclarer | conservés |
| Noms de champs | positionnels, fragiles | nommés, stables |
| Découvrabilité | documentation à lire | introspection |
| Compatibilité dans le temps | des décennies | liée à une plateforme |
| Débogage | lecture directe | outil dédié |

La position du texte se résume ainsi : **il est moins bon pour chaque tâche
prise séparément, et meilleur pour l'ensemble des tâches qu'on n'avait pas
prévues.** Un pipeline typé est plus sûr sur le travail qu'il a été conçu pour
faire ; un pipeline de texte accepte le travail auquel personne n'avait pensé,
avec un outil que personne n'avait écrit.

Et la pratique recommandée découle de l'analyse : garder l'interface pauvre
comme **colle**, et utiliser un analyseur réel **à chaque fois que le format en
a un**. Du JSON se lit avec `jq`, pas avec `grep`. Du CSV à guillemets se lit
avec `mlr`, pas avec `cut`. Du XML se lit avec `xmlstarlet`, pas avec `sed`.
Le texte reste la langue commune entre les étages ; il n'a pas à être le format
de travail à l'intérieur de chaque étage.

> **Note.** `mlr` et `nu` ne sont pas installés dans le conteneur de rédaction ;
> les exemples qui les concernent viennent de leur documentation. Les exemples
> `jq` ont été exécutés avec jq 1.8.1.
---

## Moitié B — Piloter le système

La première moitié de ce chapitre a montré que le texte, malgré sa pauvreté,
suffit à extraire et à transformer de l'information. La seconde moitié fait une
affirmation plus forte, et c'est celle que le chapitre 4 annonçait : **tout ce
qu'une machine Linux sait faire est accessible depuis la ligne de commande**,
des périphériques au réseau, du son au bureau graphique, jusqu'à la création
d'environnements isolés.

Ce n'est pas une affirmation de principe. C'est une conséquence
architecturale, et elle a deux causes.

La première est que le noyau n'expose pas d'interface graphique : il expose
des fichiers. `/proc`, `/sys`, `/dev` et les appels système sont la seule porte
d'entrée, et tout ce qui est graphique est bâti **au-dessus**. Un outil en
ligne de commande n'est donc jamais en train de contourner l'interface
normale ; il est au contraire plus proche d'elle que l'application graphique
qui l'appelle.

La seconde est que les services de l'espace utilisateur — le son, le réseau,
le bureau — exposent leur interface sur D-Bus ou par un socket, et qu'un
client en ligne de commande est un client comme un autre. Quand on clique sur
une icône de volume, un programme envoie un message ; `wpctl` envoie le même
message.

D'où la règle pratique qui structure cette moitié : **si une application
graphique sait le faire, il existe un moyen de le faire en ligne de commande**,
parce que l'application graphique elle-même passe par ce moyen.

> **Note de vérification.** Le conteneur dans lequel ce livre est rédigé n'a
> pas `systemd` comme PID 1 et n'a pas de bus D-Bus : `systemctl`, `localectl`,
> `loginctl` et `busctl list` y échouent tous avec *« System has not been
> booted with systemd as init system »*. Les commandes de `rpm`, `lsblk`,
> `/proc` et `/sys` de cette moitié ont été exécutées ; celles qui concernent
> `systemd`, D-Bus, le réseau, le son et les conteneurs sont données d'après
> leur documentation. Le lecteur est invité à les essayer sur une machine
> complète, ce qui est de toute façon la seule façon d'apprendre.

---

## 2.9 L'inventaire, par domaine

Avant d'entrer dans les détails, voici la carte. Chaque ligne est un domaine,
et chaque domaine a son outil en ligne de commande de référence.

| Domaine | Outils |
|---|---|
| Processus | `ps`, `top`, `htop`, `pgrep`, `pkill`, `kill`, `nice`, `renice` |
| Services | `systemctl`, `journalctl`, `systemd-analyze`, `systemd-run` |
| Matériel | `lspci`, `lsusb`, `lscpu`, `lsblk`, `lsmod`, `dmidecode`, `sensors` |
| Noyau | `/proc`, `/sys`, `sysctl`, `dmesg`, `modprobe` |
| Disques | `lsblk`, `blkid`, `fdisk`, `parted`, `mkfs`, `mount`, `smartctl` |
| Réseau | `ip`, `ss`, `nmcli`, `dig`, `curl`, `ssh`, `tcpdump`, `nftables` |
| Son | `wpctl`, `pactl`, `amixer`, `aplay`, `sox`, `ffmpeg` |
| Paquets | `rpm`, `dnf`, `dpkg`, `apt`, `pacman`, `flatpak` |
| Bureau | `xdotool`, `wmctrl`, `kwriteconfig6`, `gsettings`, `dconf`, `qdbus6` |
| D-Bus | `busctl`, `gdbus`, `dbus-send`, `qdbus6`, `dbus-monitor` |
| Conteneurs | `podman`, `docker`, `buildah`, `systemd-nspawn`, `bwrap` |
| Utilisateurs | `useradd`, `passwd`, `id`, `getent`, `loginctl`, `sudo` |
| Heure et locale | `timedatectl`, `localectl`, `date`, `hwclock` |
| Secrets | `pass`, `gpg`, `secret-tool`, `ssh-agent` |

Quinze domaines, plus de quatre-vingts commandes, et aucune n'a besoin d'un
serveur graphique. Le reste de ce chapitre en détaille cinq : les paquets, le
réseau, le son et les périphériques, D-Bus, les conteneurs — parce que ce sont
ceux qui montrent le mieux comment le pilotage fonctionne.

### Les deux systèmes de fichiers qui ne sont pas des fichiers

Avant les domaines, un mot sur ce qui les rend tous accessibles. `/proc` et
`/sys` ne contiennent aucun fichier sur aucun disque : ce sont des vues du
noyau présentées sous la forme d'une arborescence de fichiers textes. Lire un
de ces fichiers appelle une fonction du noyau qui formate une réponse.

```
$ cat /proc/loadavg
1.88 2.10 1.87 2/2007 41959
$ awk '/MemTotal|MemAvailable/' /proc/meminfo
MemTotal:       15930048 kB
MemAvailable:    4398148 kB
```

```bash
cat /proc/cpuinfo                      # les processeurs
cat /proc/mounts                       # les montages, vus par le noyau
cat /proc/1234/cmdline | tr '\0' ' '   # la ligne de commande d'un processus
ls -l /proc/1234/fd/                   # les descripteurs ouverts
cat /proc/sys/net/ipv4/ip_forward      # un paramètre du noyau
cat /sys/class/power_supply/BAT0/capacity   # la charge de la batterie
cat /sys/class/thermal/thermal_zone0/temp   # une température, en milli-degrés
cat /sys/class/net/eth0/address             # l'adresse MAC
echo 1 | sudo tee /proc/sys/net/ipv4/ip_forward   # écrire un paramètre
```

C'est le choix de conception le plus conséquent de tout ce livre. Le noyau
aurait pu exposer une interface d'appels système typés, interrogeable par une
bibliothèque C et par elle seule. Il a exposé des fichiers textes, donc `cat`,
`grep` et `awk` savent lire l'état du noyau, et un script shell de trois lignes
surveille une température.

`sysctl` n'est rien d'autre qu'un emballage pour `/proc/sys` :

```bash
sysctl -a                              # tous les paramètres
sysctl net.ipv4.ip_forward             # équivaut à cat /proc/sys/net/ipv4/ip_forward
sudo sysctl -w vm.swappiness=10        # temporaire
echo 'vm.swappiness=10' | sudo tee /etc/sysctl.d/99-local.conf   # permanent
```

---

## 2.10 Paquets et provenance des fichiers

Le gestionnaire de paquets est l'exemple le plus net du pilotage complet : tout
ce que le centre de logiciels graphique propose, `dnf` et `rpm` le font, et ils
font en plus ce dont le centre de logiciels est incapable — répondre à des
questions.

### Les deux niveaux

`rpm` manipule la base de données locale des paquets installés : il sait ce qui
est là, à quel paquet appartient chaque fichier, et si un fichier a été
modifié. Il ne sait rien des dépôts et ne résout pas les dépendances. `dnf` est
le niveau au-dessus : il parle aux dépôts, résout les dépendances, et appelle
`rpm` pour l'installation.

Cette séparation est la même que celle du chapitre 1 entre `bash` et les
commandes : un outil qui décide, un outil qui exécute.

### Les questions que `rpm` sait répondre

```
$ rpm -qf /usr/bin/awk
gawk-5.3.2-3.fc44.x86_64
```

C'est la question la plus utile de toutes : « d'où vient ce fichier ? » Elle n'a
pas d'équivalent dans une interface graphique.

```bash
rpm -qa                     # tous les paquets installés
rpm -qi gawk                # les informations détaillées d'un paquet
rpm -ql gawk                # tous les fichiers d'un paquet
rpm -qd gawk                # seulement la documentation
rpm -qc gawk                # seulement les fichiers de configuration
rpm -qR gawk                # ses dépendances
rpm -q --whatprovides awk   # qui fournit cette capacité
rpm -V gawk                 # vérifier l'intégrité des fichiers installés
rpm -qa --last              # les paquets, du plus récemment installé
```

```
$ rpm -ql gawk | head -4
/etc/profile.d/gawk.csh
/etc/profile.d/gawk.sh
/usr/bin/awk
/usr/bin/gawk
```

`rpm -V` mérite une mention à part. Il compare chaque fichier installé à
l'empreinte enregistrée dans la base et signale les différences : taille, somme
de contrôle, permissions, propriétaire, date. Silence veut dire « rien n'a
bougé ».

```
$ rpm -V gawk
$ echo $?
0
```

C'est un outil de diagnostic de première valeur — « cette machine a-t-elle été
modifiée ? » — et il est là, sans rien installer.

### Le format `--queryformat`

C'est le point qui relie cette section à la première moitié du chapitre. `rpm`
accepte un format de sortie, exactement comme `find -printf` et `stat -c` :

```
$ rpm -q --queryformat '%{NAME} %{VERSION}-%{RELEASE} %{SIZE}\n' gawk
gawk 5.3.2-3.fc44 1906093
```

À partir de là, les outils de la première moitié prennent le relais. Les trois
paquets les plus volumineux de la machine, par exemple :

```
$ rpm -qa --queryformat '%{SIZE} %{NAME}\n' | sort -rn | head -3
83033267 nodejs22-libs
52206135 nodejs22-docs
46230454 python3-libs
```

Et le total occupé par les paquets installés, en mégaoctets :

```bash
rpm -qa --queryformat '%{SIZE}\n' | awk '{s+=$1} END {printf "%.0f Mio\n", s/1048576}'
```

Ou la répartition par groupe de licences :

```bash
rpm -qa --queryformat '%{LICENSE}\n' | sort | uniq -c | sort -rn | head
```

Aucune de ces trois questions n'est prévue par `rpm`. Elles sont possibles
parce que `rpm` sait écrire du texte dans le format qu'on lui demande, et parce
que `sort`, `uniq` et `awk` savent lire du texte. C'est exactement l'argument
de la section 2.8 : une interface pauvre, mais composable avec ce qui n'avait
pas été prévu.

### `dnf` et les dépôts

```bash
dnf search awk                    # chercher
dnf info gawk                     # décrire
dnf install gawk                  # installer
dnf remove gawk                   # retirer
dnf upgrade                       # mettre à jour
dnf list --installed              # lister
dnf provides '*/bin/awk'          # quel paquet fournit ce chemin, même non installé
dnf repoquery --requires gawk     # dépendances, sans installer
dnf repoquery --whatrequires gawk # qui en dépend
dnf repoquery -l gawk             # les fichiers d'un paquet non installé
dnf history                       # l'historique des transactions
dnf history undo 42               # annuler une transaction
dnf download gawk                 # récupérer le .rpm sans installer
dnf --setopt=install_weak_deps=False install paquet
```

Deux commandes valent d'être retenues. `dnf provides` répond à « quel paquet
devrais-je installer pour avoir cette commande ? », ce qui est la question du
débutant et aussi celle du script d'installation. Et `dnf history undo` est un
retour en arrière transactionnel : chaque opération est enregistrée, et
réversible.

> **Note.** `dnf repoquery` demande un accès en écriture au cache de
> métadonnées ; dans le conteneur de rédaction il échoue avec *« Failed to set
> up metadata download »*, faute de pouvoir créer `~/.cache/libdnf5`. Les
> commandes `rpm` ci-dessus, elles, ont toutes été exécutées — `rpm` lit une
> base locale et n'a besoin de rien.

### Les autres familles

| Famille | Bas niveau | Haut niveau |
|---|---|---|
| Red Hat, Fedora | `rpm` | `dnf` |
| Debian, Ubuntu | `dpkg` | `apt`, `apt-get` |
| Arch | `pacman` | `pacman`, `paru` |
| Alpine | `apk` | `apk` |
| openSUSE | `rpm` | `zypper` |
| Indépendant du système | — | `flatpak`, `snap`, `nix`, `guix` |

Les équivalences utiles, pour passer d'une famille à l'autre :

```bash
dpkg -S /usr/bin/awk              # équivaut à rpm -qf
dpkg -L gawk                      # équivaut à rpm -ql
dpkg -l                           # équivaut à rpm -qa
apt-file search bin/awk           # équivaut à dnf provides
pacman -Qo /usr/bin/awk           # équivaut à rpm -qf
pacman -Ql gawk                   # équivaut à rpm -ql
```

### La gestion de versions, en passant

Le même raisonnement s'applique au suivi des sources, et l'histoire est
instructive. `diff` et `patch`, décrits en 2.7, ont suffi pendant dix ans :
on s'échangeait des correctifs textuels par courriel. `SCCS` (1972) puis
`RCS` (1982) ont ajouté l'historique, fichier par fichier. `CVS` (1990) a ajouté
le projet entier et le travail à plusieurs. `Subversion` (2000) a corrigé les
défauts de CVS — les commits atomiques, les renommages. `Git` (2005) a changé
le modèle : chaque copie de travail contient l'histoire complète.

Ce qui n'a pas changé en cinquante ans : l'unité d'échange reste un **diff
textuel**, au format unifié de 1990. Git stocke des objets compressés, mais il
montre et accepte des diffs, et c'est pourquoi `git format-patch` et
`git am` permettent encore aujourd'hui de développer le noyau Linux par
courriel.

Git ne sera pas décrit ici : c'est le sujet d'un livre entier, et il en existe
de bons. Pour l'écosystème Pharo et Iceberg, le livret *Managing your code with
Iceberg* de `books.pharo.org` est la référence ; pour Git lui-même, *Pro Git*
de Scott Chacon est libre et complet. Ce qui importe pour ce chapitre, c'est
que l'outil le plus utilisé du développement moderne a pour format d'échange un
fichier texte lisible par `less`.

---

## 2.11 Réseau

Le réseau est le domaine où la ligne de commande garde l'avantage le plus net,
parce que les questions qu'on se pose en cas de panne sont des questions
précises, et qu'une interface graphique n'en montre que des réponses résumées.

Les exemples qui suivent utilisent un réseau local fictif mais réaliste :
`198.51.100.0/24`, passerelle en `.1`, serveur DNS local en `.53`, poste de
travail en `.25`. Les plages `192.0.2.0/24`, `198.51.100.0/24` et
`203.0.113.0/24` sont réservées par la RFC 5737 pour la documentation,
précisément pour cet usage.

### `ip`, la commande unique

`ifconfig`, `route` et `arp` sont obsolètes depuis plus de quinze ans, même
s'ils fonctionnent encore. `ip` les remplace tous, avec une grammaire
régulière : `ip OBJET COMMANDE`.

```bash
ip addr                             # les adresses de toutes les interfaces
ip -br addr                         # version compacte, une ligne par interface
ip -4 addr show dev eth0            # seulement IPv4, une interface
ip link                             # les interfaces, couche liaison
ip link set eth0 up                 # activer une interface
ip route                            # la table de routage
ip route get 203.0.113.9            # par où passerait ce paquet ?
ip neigh                            # le cache ARP, ex-arp -a
ip -s link show eth0                # les compteurs d'erreurs et de paquets
ip addr add 198.51.100.25/24 dev eth0   # adresse statique, non persistante
ip route add default via 198.51.100.1   # passerelle par défaut
ip netns list                       # les espaces de noms réseau
```

`ip route get` est la commande de diagnostic que personne ne connaît et qui
répond directement à « pourquoi ce paquet ne part-il pas ? » : elle donne
l'interface, la source choisie et la passerelle pour une destination donnée.

L'option `-j` donne du JSON, et le pipeline de 2.8 reprend la main :

```bash
ip -j addr | jq -r '.[] | "\(.ifname) \(.addr_info[0].local // "—")"'
ip -j route | jq -r '.[] | select(.dst=="default") | .gateway'
```

### `ss`, les sockets

`ss` remplace `netstat`, et il est beaucoup plus rapide parce qu'il interroge
le noyau par `netlink` au lieu de lire `/proc` ligne par ligne.

```bash
ss -tuln                   # TCP et UDP en écoute, sans résolution de noms
ss -tp                     # connexions TCP avec le processus propriétaire
ss -tn state established   # seulement les connexions établies
ss -s                      # le résumé des compteurs
ss -tn dst 198.51.100.0/24 # filtrer par destination
ss -lx                     # les sockets Unix en écoute
```

La question « quel programme écoute sur le port 8080 ? » se règle ainsi :

```bash
sudo ss -tlnp 'sport = :8080'
```

Et la liste des ports ouverts, triée, qui mérite d'être regardée de temps en
temps sur une machine qu'on croit connaître :

```bash
sudo ss -tlnp | awk 'NR>1 {print $4, $6}' | sort -t: -k2 -n
```

### `nmcli`, la configuration persistante

`ip` modifie l'état courant, qui disparaît au redémarrage. Pour une
configuration persistante, il faut parler au gestionnaire de connexions, et
`nmcli` est le client en ligne de commande de NetworkManager — le même service
que l'applet du bureau.

```bash
nmcli device status                 # l'état de chaque interface
nmcli connection show               # les profils de connexion
nmcli connection up "Maison"        # activer un profil
nmcli device wifi list              # les réseaux visibles
nmcli device wifi connect "SSID" password "secret"
nmcli connection add type ethernet con-name bureau ifname eth0 \
      ip4 198.51.100.25/24 gw4 198.51.100.1
nmcli connection modify bureau ipv4.dns "198.51.100.53"
nmcli connection modify bureau ipv4.method manual
nmcli general logging level DEBUG   # tracer le gestionnaire
nmcli -t -f NAME,DEVICE connection show   # sortie exploitable par un script
```

L'option `-t` donne une sortie délimitée par `:`, prévue pour les scripts, et
`-f` choisit les champs. C'est, une fois de plus, la même idée que
`rpm --queryformat`.

Le profil créé par la commande `nmcli connection add` ci-dessus est enregistré
dans un fichier texte sous `/etc/NetworkManager/system-connections/`. On peut
le lire, le copier sur une autre machine, le mettre dans un dépôt Git. Le
bureau graphique affichera exactement la même connexion, parce qu'il lit le
même fichier.

### Le DNS

```bash
dig exemple.org                        # la réponse complète
dig +short exemple.org                 # juste les adresses
dig @198.51.100.53 exemple.org         # interroger un serveur précis
dig -x 198.51.100.25                   # résolution inverse
dig exemple.org MX                     # un type d'enregistrement
dig +trace exemple.org                 # suivre la délégation depuis la racine
getent hosts exemple.org               # la résolution telle que la voit la libc
resolvectl status                      # ce que systemd-resolved utilise vraiment
resolvectl query exemple.org
```

La distinction entre `dig` et `getent hosts` est importante en cas de panne :
`dig` parle directement à un serveur DNS, `getent` suit la configuration de la
bibliothèque C — `/etc/hosts`, `/etc/nsswitch.conf`, mDNS, cache local. Quand
`dig` répond et que l'application échoue, la différence est là.

### Transférer et diagnostiquer

```bash
curl -I https://exemple.org              # juste les en-têtes
curl -sS -o fichier https://exemple.org/f  # silencieux mais signale les erreurs
curl -w '%{time_total} %{http_code}\n' -o /dev/null -s https://exemple.org
curl -X POST -H 'Content-Type: application/json' -d '{"a":1}' https://api.exemple.org
wget -c https://exemple.org/gros.iso     # reprendre un téléchargement
rsync -avz --partial source/ distant:/dest/   # synchroniser, reprenable
scp fichier distant:/tmp/                     # copier
ping -c4 198.51.100.1                         # joignabilité
mtr 203.0.113.9                               # traceroute continu
traceroute 203.0.113.9
sudo tcpdump -i eth0 -n 'port 53'             # capturer le DNS
sudo tcpdump -i eth0 -w capture.pcap 'host 198.51.100.25'
nc -zv 198.51.100.1 22                        # un port est-il ouvert ?
nmap -sn 198.51.100.0/24                      # qui répond sur le réseau local
```

Le format `-w` de `curl` est encore un format de sortie paramétrable, et il
transforme `curl` en sonde de mesure :

```bash
for i in $(seq 10); do
    curl -w '%{time_connect} %{time_total}\n' -o /dev/null -s https://exemple.org
done | awk '{c+=$1; t+=$2} END {printf "connect %.3f total %.3f\n", c/NR, t/NR}'
```

Dix mesures, deux moyennes, deux commandes. C'est le pipeline de 2.1 appliqué
à de la métrologie réseau.

### Un exemple complet : découper un réseau local

Voici un cas réel de planification, entièrement traitable en ligne de commande.
Un réseau `198.51.100.0/24` doit être séparé en deux moitiés : les postes de
travail d'un côté, les équipements de l'autre, pour pouvoir filtrer entre les
deux. Le découpage en deux `/25` donne `198.51.100.0/25` — adresses `.1` à
`.126` — et `198.51.100.128/25` — adresses `.129` à `.254`.

```bash
ipcalc 198.51.100.0/25          # vérifier le calcul
sipcalc 198.51.100.0/24 -s 25   # découper automatiquement
```

Reste à décider où placer les plages dynamiques. Si le serveur DHCP distribue
`.100` à `.199` sur le `/24` d'origine, ce choix devient invalide après le
découpage, parce que la plage chevauche la frontière des deux sous-réseaux. Il
faut deux plages, une par moitié : par exemple `.50` à `.120` d'un côté,
`.180` à `.250` de l'autre, en laissant les adresses basses aux équipements
fixes — passerelle, serveur DNS, imprimante.

```
198.51.100.0/25     postes de travail
  .1                passerelle
  .2 – .49          réservé, adresses fixes
  .50 – .120        plage DHCP
  .121 – .126       réservé

198.51.100.128/25   équipements
  .129              interface de la passerelle côté équipements
  .130 – .179       adresses fixes (DNS en .153, imprimante en .160)
  .180 – .250       plage DHCP
```

La vérification se fait aussi en ligne de commande : balayer la plage pour voir
ce qui répond déjà, et comparer à la liste prévue.

```bash
nmap -sn 198.51.100.0/24 -oG - \
  | awk '/Up$/ {print $2}' | sort -t. -k4 -n > presents.txt
comm -13 prevus.txt presents.txt      # ce qui répond sans être prévu
```

`comm -13`, de la section 2.7, appliqué à un audit réseau. C'est encore le même
outil, sur des données qui n'ont rien à voir avec son usage d'origine.

---

## 2.12 Son, périphériques et bureau

Trois domaines qu'on croit réservés au graphique, et qui ne le sont pas.

### Le son

L'empilement sonore de Linux a trois couches : ALSA dans le noyau, qui parle à
la carte ; PipeWire en espace utilisateur, qui mélange et route ; et les
applications. Chaque couche a son client en ligne de commande.

```bash
wpctl status                        # l'état de PipeWire : nœuds, liens, défauts
wpctl get-volume @DEFAULT_SINK@     # le volume de la sortie par défaut
wpctl set-volume @DEFAULT_SINK@ 0.5 # régler à 50 %
wpctl set-volume @DEFAULT_SINK@ 5%+ # augmenter de 5 points
wpctl set-mute @DEFAULT_SINK@ toggle
wpctl set-default 42                # changer de sortie par défaut, par identifiant
pw-link -o                          # les ports de sortie disponibles
pw-link sortie_a entree_b           # connecter deux ports
pw-top                              # l'activité temps réel, comme top
pactl list sinks short              # compatibilité PulseAudio
amixer -c0 sset Master 50%          # directement ALSA, si PipeWire est absent
aplay -l                            # les périphériques ALSA
speaker-test -c2 -twav              # tester les enceintes
```

`pw-link` est celui qui mérite l'attention : PipeWire est un graphe de nœuds
reliés par des liens, et `pw-link` permet de reconfigurer ce graphe — router la
sortie d'une application vers un enregistreur, par exemple. C'est ce que fait
une table de mixage graphique, en montrant des câbles ; `pw-link` fait la même
chose, en nommant les ports.

Et la lecture, la conversion, l'analyse :

```bash
ffplay -nodisp -autoexit fichier.flac
ffmpeg -i entree.flac -b:a 192k sortie.mp3
ffmpeg -i video.mkv -vn -acodec copy piste.aac     # extraire la piste sonore
sox entree.wav sortie.wav norm -3                  # normaliser
soxi fichier.flac                                  # les métadonnées
ffprobe -v quiet -print_format json -show_format f.mp3 | jq .format.duration
```

La dernière ligne ferme la boucle avec la première moitié du chapitre :
`ffprobe` sait écrire du JSON, `jq` sait le lire, et la durée d'un fichier
sonore devient un nombre qu'un script peut additionner.

### Les périphériques

```
$ lsblk -o NAME,SIZE,FSTYPE,MOUNTPOINT
NAME          SIZE FSTYPE MOUNTPOINT
zram0           8G        [SWAP]
nvme0n1     476.9G
├─nvme0n1p1   318M
```

```bash
lsblk -f                            # avec les systèmes de fichiers et les UUID
lsblk -J | jq -r '.blockdevices[].name'   # en JSON
lspci -nnk                          # les périphériques PCI, avec le pilote utilisé
lsusb -tv                           # l'arborescence USB
lscpu                               # le processeur, synthétique
lsmod                               # les modules chargés
dmidecode -t memory                 # les barrettes, depuis le BIOS
sensors                             # les températures et ventilateurs
smartctl -H /dev/nvme0n1            # l'état de santé du disque
hdparm -I /dev/sda                  # les capacités déclarées
blkid                               # les UUID et les types
findmnt                             # les montages, en arbre
```

Le `-k` de `lspci -nnk` est le détail qui résout les problèmes de matériel : il
indique **quel pilote est effectivement attaché**, ce qui distingue « le noyau
ne voit pas la carte » de « le noyau la voit mais aucun pilote ne la prend ».

`udevadm` descend d'un cran et montre comment le noyau décrit un périphérique :

```bash
udevadm info --query=property --name=/dev/sda
udevadm info -a -n /dev/sda          # toute la chaîne des parents
udevadm monitor                      # suivre les événements en direct
udevadm trigger --subsystem-match=usb  # rejouer les règles
```

`udevadm monitor` pendant qu'on branche une clé USB est l'un des meilleurs
exercices pour comprendre comment Linux découvre son matériel : les événements
défilent en texte, avec leurs propriétés, et ce sont ces propriétés que les
règles `udev` filtrent pour décider du nom du périphérique et de ses
permissions.

> **Note.** `udevadm info --name=/dev/nvme0n1` échoue dans le conteneur de
> rédaction avec *« Unknown device: No such device »*, parce que le nœud de
> périphérique n'y est pas exposé, alors que `lsblk` lit `/sys` et répond. La
> différence illustre bien la séparation entre les deux sources d'information.

Les journaux du noyau complètent le tableau :

```bash
sudo dmesg -T | tail -40                 # les derniers messages, datés
sudo dmesg -w                            # en continu
journalctl -k -b -1                      # le noyau, démarrage précédent
journalctl -f -u nom.service             # suivre un service
journalctl -p err -S "2 hours ago"       # les erreurs des deux dernières heures
journalctl -u nom.service -o json | jq -r .MESSAGE   # en JSON
```

`journalctl -o json` est encore une interface pauvre qui sait se présenter
richement quand on le demande. Le journal de `systemd` est un format binaire
indexé, et il consent pourtant à sortir en JSON, en texte simple, ou au format
syslog — parce que ses auteurs savaient qu'un pipeline voudrait le lire.

### Le bureau

C'est le cas le plus contre-intuitif : même l'environnement graphique se
pilote en texte.

KDE enregistre sa configuration dans des fichiers `.ini` sous
`~/.config/`. Pas de base de données binaire, pas de registre : des fichiers
texte, modifiables avec `sed` si on y tient, et avec `kreadconfig6` et
`kwriteconfig6` si on veut que le bureau soit prévenu du changement.

```bash
kreadconfig6 --file kdeglobals --group General --key ColorScheme
kwriteconfig6 --file kdeglobals --group General --key ColorScheme BreezeDark
kwriteconfig6 --file kwinrc --group Desktops --key Number 4
qdbus6 org.kde.KWin /KWin reconfigure     # demander à KWin de relire
```

Le fichier modifié est lisible, versionnable, et comparable d'une machine à
l'autre avec `diff`. C'est ce qui permet de garder sa configuration de bureau
dans un dépôt Git, à côté de ses fichiers de configuration de shell.

GNOME a fait l'autre choix : la configuration vit dans `dconf`, une base de
données binaire. Le pilotage reste possible, mais il passe obligatoirement par
un outil :

```bash
gsettings list-recursively org.gnome.desktop.interface
gsettings get org.gnome.desktop.interface color-scheme
gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark'
dconf dump /org/gnome/desktop/ > sauvegarde.ini     # exporter en texte
dconf load /org/gnome/desktop/ < sauvegarde.ini     # réimporter
```

La comparaison est instructive, et elle rejoint 2.8. `dconf` est plus rapide
qu'un fichier `.ini`, il notifie les changements, il valide les types grâce à
un schéma. Il est techniquement meilleur. Mais il faut `dconf dump` pour
regarder ce qu'il contient, et un `diff` entre deux machines demande deux
exports. Le fichier texte de KDE est plus lent et moins sûr ; il est
inspectable avec `cat`.

Et le reste du bureau se pilote aussi :

```bash
wmctrl -l                               # lister les fenêtres (X11)
wmctrl -a "Firefox"                     # activer une fenêtre par son titre
xdotool key ctrl+alt+t                  # simuler une frappe (X11)
xdotool search --name Firefox windowsize 1200 800
xrandr --output HDMI-1 --mode 1920x1080 --right-of eDP-1   # agencer les écrans
wlr-randr --output HDMI-A-1 --mode 1920x1080               # équivalent Wayland
notify-send "Titre" "Message"           # une notification de bureau
xdg-open document.pdf                   # ouvrir avec l'application par défaut
xclip -selection clipboard < fichier    # mettre dans le presse-papiers (X11)
wl-copy < fichier                       # équivalent Wayland
wl-paste > fichier
playerctl play-pause                    # contrôler le lecteur multimédia
brightnessctl set 50%                   # la luminosité de l'écran
bluetoothctl                            # un shell interactif pour le Bluetooth
bluetoothctl devices
bluetoothctl connect AA:BB:CC:DD:EE:FF
```

`xdg-open` mérite d'être signalé : il lit les fichiers `.desktop` et la base
des types MIME pour décider quelle application ouvre quel fichier. Cette base
est, elle aussi, un ensemble de fichiers texte sous `/usr/share/applications/`
et `~/.local/share/applications/`. L'association entre un type de fichier et
une application — fonctionnalité qu'on configure dans un panneau de réglages —
est une ligne dans un fichier `.ini`.

Le point d'ensemble de cette section tient en une phrase : les bureaux ne sont
pas des systèmes fermés qui *tolèrent* une ligne de commande. Ils sont bâtis
sur des fichiers de configuration et sur un bus de messages, et la ligne de
commande accède aux deux. La section suivante décrit ce bus.
---

## 2.13 D-Bus, le bus de l'espace utilisateur

Si tout se pilote en ligne de commande, ce n'est pas par accident ni par
gentillesse des auteurs d'environnements de bureau. C'est parce qu'il existe un
mécanisme général d'appel entre programmes, que presque tous les services de
l'espace utilisateur exposent leur interface dessus, et qu'il a des clients en
ligne de commande.

Ce mécanisme s'appelle D-Bus. Il mérite une section parce qu'il est la réponse
à la question « comment est-ce possible ? ».

### Le modèle

D-Bus est un bus de messages. Il y en a deux : le **bus système**, unique sur
la machine, pour les services privilégiés — réseau, alimentation, montages — et
un **bus de session** par utilisateur connecté, pour les applications de
bureau.

Quatre notions suffisent à s'en servir.

| Notion | Ce que c'est | Exemple |
|---|---|---|
| Nom de service | qui on appelle | `org.freedesktop.NetworkManager` |
| Chemin d'objet | quel objet, chez lui | `/org/freedesktop/NetworkManager` |
| Interface | quel jeu de méthodes | `org.freedesktop.DBus.Properties` |
| Membre | quelle méthode, propriété ou signal | `GetAll`, `StateChanged` |

Un appel D-Bus se résume donc à : « sur ce bus, au service X, à l'objet Y, par
l'interface Z, appelle la méthode M avec ces arguments ». Et le bus permet
aussi la diffusion de **signaux** : un service annonce un événement, et tous
les abonnés le reçoivent.

### Explorer

Le point crucial est que D-Bus est **introspectable** : un service décrit ses
propres interfaces, et un client peut donc découvrir ce qui est appelable sans
documentation.

```bash
busctl list                           # tous les services du bus système
busctl --user list                    # ceux du bus de session
busctl tree org.freedesktop.NetworkManager        # les objets d'un service
busctl introspect org.freedesktop.NetworkManager \
       /org/freedesktop/NetworkManager            # méthodes, propriétés, signaux
busctl get-property org.freedesktop.NetworkManager \
       /org/freedesktop/NetworkManager \
       org.freedesktop.NetworkManager State
busctl monitor                        # observer tout le trafic du bus
busctl --user monitor org.kde.KWin    # observer un service précis
```

`busctl introspect` est l'équivalent, pour D-Bus, du `Get-Member` de PowerShell
cité en 2.8 : une interface qui se décrit elle-même, consultable depuis un
terminal. La différence avec un pipeline d'objets est que l'introspection porte
ici sur un **service**, pas sur une donnée en transit.

`busctl monitor` est l'outil de découverte le plus efficace qui existe pour
comprendre un bureau. On le lance, on clique sur le bouton de volume, et on lit
le message qui part. Ce message, on peut ensuite le réémettre soi-même.

### Appeler

```bash
# le bus système : redémarrer un service
busctl call org.freedesktop.systemd1 /org/freedesktop/systemd1 \
       org.freedesktop.systemd1.Manager RestartUnit ss "sshd.service" "replace"

# mettre en veille
busctl call org.freedesktop.login1 /org/freedesktop/login1 \
       org.freedesktop.login1.Manager Suspend b true

# le bus de session : une notification de bureau
gdbus call --session \
  --dest org.freedesktop.Notifications \
  --object-path /org/freedesktop/Notifications \
  --method org.freedesktop.Notifications.Notify \
  "monscript" 0 "" "Titre" "Corps du message" "[]" "{}" 5000

# demander à KWin de se reconfigurer
qdbus6 org.kde.KWin /KWin reconfigure

# la syntaxe historique
dbus-send --session --print-reply \
  --dest=org.freedesktop.DBus / org.freedesktop.DBus.ListNames
```

Les lettres après le nom de la méthode — `ss`, `b` — sont la **signature** des
arguments : `s` pour une chaîne, `b` pour un booléen, `i` pour un entier, `a`
pour un tableau, `v` pour une variante. C'est un système de types, et c'est la
seule partie de D-Bus qui demande un peu d'attention.

Quatre clients pour le même bus : `busctl` vient de systemd, `gdbus` de GLib,
`qdbus6` de Qt, `dbus-send` de l'implémentation de référence. Ils font tous la
même chose avec des syntaxes différentes — un rappel que D-Bus est un
protocole, pas un programme.

### Ce que cela permet

L'intérêt pratique est qu'un script shell devient un client de plein droit des
services du bureau. Quelques exemples qui marchent :

```bash
# empêcher la mise en veille pendant une tâche longue
systemd-inhibit --what=idle:sleep make -j8

# l'état de la batterie, par le service UPower
busctl get-property org.freedesktop.UPower \
       /org/freedesktop/UPower/devices/battery_BAT0 \
       org.freedesktop.UPower.Device Percentage

# le titre du morceau en cours, par l'interface MPRIS, quel que soit le lecteur
playerctl metadata --format '{{artist}} — {{title}}'

# verrouiller la session
loginctl lock-session

# monter un disque sans droits root, par udisks2
udisksctl mount -b /dev/sdb1
```

`playerctl` mérite une remarque, parce qu'il illustre la force du mécanisme.
MPRIS est une interface D-Bus standardisée que les lecteurs multimédias
implémentent — VLC, Spotify, Firefox, un lecteur de podcast. `playerctl` parle
à n'importe lequel d'entre eux, sans rien savoir d'aucun. Une interface commune,
une implémentation par programme, un client unique : c'est la philosophie du
chapitre, appliquée à des messages plutôt qu'à du texte.

### D-Bus et la thèse du chapitre

D-Bus n'est pas du texte. Son protocole filaire est binaire, typé, et il
utilise un socket plutôt qu'un tube. À première vue, il contredit la thèse de
ce livre.

Il la confirme en réalité sur le point essentiel. Ce qui compte n'est pas que
l'interface soit faite de caractères, mais qu'elle soit **publique,
documentée, introspectable, et accessible sans privilège particulier**. Un
service de bureau ne cache rien : il annonce ses méthodes, et quiconque sait
parler le protocole peut les appeler. Le fait qu'un client en ligne de commande
existe pour chaque implémentation du protocole en découle.

La leçon est la même que celle du chapitre 3 sur la séparation des couches du
terminal : ce qui rend un système pilotable n'est pas la pauvreté de son
interface, c'est l'absence de porte réservée.

---

## 2.14 Conteneurs : isoler sans virtualiser

Le dernier domaine est celui qui paraît le plus éloigné des outils de texte, et
qui en est le plus proche.

### Ce qu'est un conteneur

Un conteneur est un ensemble de processus que le noyau a placés dans des vues
séparées du système. Il n'y a pas de machine émulée, pas de second noyau, pas
de matériel virtuel. Les processus du conteneur tournent sur le noyau de l'hôte,
visibles dans son `ps`, ordonnancés par son ordonnanceur. Seulement, ils voient
un autre système de fichiers racine, une autre liste de processus, un autre
réseau.

Deux mécanismes du noyau produisent cet effet, et ce sont les seuls.

Les **espaces de noms** (*namespaces*) cloisonnent la vue :

| Espace de noms | Ce qu'il isole |
|---|---|
| `mount` | l'arborescence des systèmes de fichiers |
| `pid` | la liste des processus et leur numérotation |
| `net` | les interfaces, les routes, les ports |
| `uts` | le nom d'hôte |
| `ipc` | les files de messages et la mémoire partagée |
| `user` | la correspondance des identifiants d'utilisateurs |
| `cgroup` | la vue de la hiérarchie des groupes de contrôle |
| `time` | l'horloge de référence |

Les **groupes de contrôle** (*cgroups*) limitent la consommation : processeur,
mémoire, entrées-sorties, nombre de processus.

Et ces deux mécanismes s'observent — comme le reste du noyau — à travers des
fichiers :

```bash
ls -l /proc/$$/ns/                  # les espaces de noms du shell courant
cat /proc/$$/cgroup                 # son groupe de contrôle
lsns                                # tous les espaces de noms de la machine
lsns -t net                         # seulement les espaces réseau
systemd-cgls                        # la hiérarchie des cgroups, en arbre
systemd-cgtop                       # la consommation par cgroup, comme top
```

La conséquence, qui surprend souvent : on peut créer un conteneur à la main,
sans aucun logiciel de conteneurisation.

```bash
unshare --pid --fork --mount-proc bash     # un espace de processus
unshare --net bash                          # un espace réseau, sans interface
unshare --uts bash -c 'hostname essai; hostname'
unshare --user --map-root-user bash         # être root, sans l'être
```

Dans le shell ouvert par la première commande, `ps aux` ne montre que deux
processus, et `bash` y porte le numéro 1. Aucun démon, aucune image, aucun
registre : juste un appel système.

> **Note.** `unshare` fait partie de `util-linux` et est présent partout. Les
> espaces de noms non privilégiés demandent
> `kernel.unprivileged_userns_clone=1`, actif par défaut sur les distributions
> récentes.

### `podman` et `docker`

Les outils de conteneurisation ajoutent à ces deux mécanismes trois choses qui
ne sont pas dans le noyau : un format d'image en couches, un registre pour les
distribuer, et un langage pour les construire.

`docker` est le plus connu. `podman` fait la même chose avec deux différences
qui comptent : il n'a **pas de démon** — chaque conteneur est un processus fils
de la commande qui l'a lancé — et il fonctionne **sans privilèges root**,
grâce aux espaces de noms d'utilisateurs. Sa ligne de commande est compatible
avec celle de Docker, au point que `alias docker=podman` suffit généralement.

```bash
podman run -it --rm fedora:latest bash         # un conteneur jetable
podman run -d --name web -p 8080:80 nginx      # en arrière-plan, avec un port
podman run -v "$PWD:/travail:Z" -w /travail fedora make  # monter le répertoire courant
podman ps                                      # les conteneurs en cours
podman ps -a                                   # y compris ceux arrêtés
podman images                                  # les images locales
podman exec -it web bash                       # entrer dans un conteneur
podman logs -f web                             # suivre sa sortie
podman inspect web                             # tout savoir, en JSON
podman stop web && podman rm web
podman system prune -a                         # nettoyer
podman generate systemd --new --name web       # produire une unité systemd
```

L'option `:Z` du montage est propre aux systèmes à SELinux : elle réétiquette
le répertoire pour que le conteneur y accède. C'est la première chose à essayer
quand un montage échoue avec « permission denied » sur Fedora.

Et `podman inspect` donne du JSON, donc `jq` reprend la main :

```bash
podman inspect web | jq -r '.[0].NetworkSettings.IPAddress'
podman ps --format json | jq -r '.[] | "\(.Names[0]) \(.State)"'
podman ps --format '{{.Names}} {{.Status}}'     # ou le format intégré
```

Les commandes modernes ont presque toutes `--format json`, et c'est le signe
d'un écosystème qui a tiré la leçon de la section 2.8 : la sortie lisible pour
l'humain reste la sortie par défaut, et une sortie structurée est disponible
pour les programmes.

### Construire une image

Le fichier de construction s'appelle `Containerfile` — ou `Dockerfile`, les
deux noms sont reconnus. C'est une suite d'instructions, et chacune produit
une couche du système de fichiers de l'image.

```dockerfile
FROM fedora:43

RUN dnf install -y gcc make git vim-enhanced \
    && dnf clean all

COPY ./scripts/install-outils.sh /tmp/install-outils.sh
RUN chmod +x /tmp/install-outils.sh \
    && /tmp/install-outils.sh \
    && rm -f /tmp/install-outils.sh

WORKDIR /travail
ENV LANG=fr_FR.UTF-8
CMD ["bash"]
```

```bash
podman build -t mon-env:1 .
podman build -t mon-env:1 -f Containerfile.dev .
podman history mon-env:1          # les couches, avec leur taille
```

Deux points de méthode, qui sont les seuls pièges réels de cet exercice.

**Une couche est immuable.** Un fichier supprimé par une instruction `RUN`
ultérieure reste dans la couche où il a été créé, et continue d'occuper de la
place dans l'image — et d'être extractible. D'où l'enchaînement avec `&&`
ci-dessus : la copie, l'exécution et la suppression doivent tenir dans **la
même instruction** `RUN` pour que le fichier n'existe dans aucune couche
finale. C'est aussi pourquoi un secret passé par `COPY` reste dans l'image pour
toujours, même supprimé ensuite.

**L'ordre détermine le cache.** Chaque instruction est mise en cache, et la
première qui change invalide toutes les suivantes. On place donc ce qui change
rarement — l'installation des paquets — avant ce qui change souvent — la copie
du code source.

### Les environnements de développement en conteneur

C'est l'usage qui a le plus progressé ces dernières années, et il vaut d'être
décrit parce qu'il résout un vrai problème : séparer les outils de
développement de la machine qui les héberge.

Le constat de départ est banal. Un projet Python demande une version précise de
l'interpréteur ; un autre en demande une incompatible. Un projet Rust a besoin
d'une version de la chaîne de compilation ; un autre d'une plus ancienne. Les
installer tous sur la même machine finit par produire un environnement que
personne ne sait reproduire, et le classique « ça marche chez moi ».

Un conteneur de développement contient la chaîne de compilation et les
bibliothèques du projet, et rien d'autre. La machine hôte garde l'éditeur, le
terminal et la configuration personnelle. La séparation est nette : **la chaîne
de construction est propre au projet, les outils d'édition restent locaux.**

Les prérequis sont modestes — SSH suffit, et il est déjà installé partout. Le
code peut être partagé par un montage du répertoire local, ou vivre entièrement
dans le conteneur. Dans le premier cas, l'éditeur de l'hôte travaille sur les
fichiers normalement ; dans le second, on y accède par SSHFS, ou on édite à
distance avec les fonctions intégrées de l'éditeur — `netrw` et `:e scp://…`
pour Vim.

Deux manières de mettre cela en place.

**Avec `devcontainer.json`.** Microsoft a popularisé un fichier de description
que l'éditeur lit pour construire ou rejoindre l'environnement. La
spécification est publique, et documentée sur `containers.dev`. VS Code le
gère par une extension ; d'autres éditeurs par un greffon. Le fichier décrit
l'image, les montages, les ports, les variables d'environnement, et les
extensions à charger dans l'éditeur. Derrière, l'éditeur appelle `docker` ou
`podman` avec un `Containerfile`.

```json
{
  "name": "projet-rust",
  "build": { "dockerfile": "Containerfile" },
  "workspaceFolder": "/travail",
  "mounts": ["source=${localWorkspaceFolder},target=/travail,type=bind,Z"],
  "forwardPorts": [8080],
  "postCreateCommand": "cargo fetch"
}
```

**Sans `devcontainer.json`.** Rien n'oblige à passer par ce fichier. Un
`Containerfile` et une commande suffisent, et le résultat est plus
transparent :

```bash
podman build -t dev-rust .
podman run -it --rm \
    -v "$PWD:/travail:Z" -w /travail \
    -p 8080:8080 \
    dev-rust bash
```

Dans un environnement purement textuel, c'est la voie à préférer : il n'y a
rien à installer dans un éditeur, et la commande est lisible. Deux détails de
confort valent d'être prévus.

Le premier est la configuration du terminal. Si le conteneur héberge le travail
plutôt que de simplement le compiler, il faut y retrouver son `.bashrc`, son
`.vimrc` et son `.tmux.conf`. Deux solutions : les inclure dans l'image à la
construction, ou les monter depuis l'hôte, ce qui permet de les modifier sans
reconstruire.

```bash
podman run -it --rm \
    -v "$HOME/.vimrc:/root/.vimrc:ro,Z" \
    -v "$HOME/.tmux.conf:/root/.tmux.conf:ro,Z" \
    -v "$PWD:/travail:Z" -w /travail \
    dev-rust bash
```

Le second est l'outillage d'édition. Le `devcontainer.json` sert, entre autres,
à charger dans l'éditeur un serveur de langage — un programme qui fournit
complétion, navigation et diagnostics selon le protocole LSP. En console, il
faut l'installer dans le conteneur et le configurer dans son éditeur. Le site
`langserver.org` recense les serveurs disponibles par langage, et il y en a
pour tous les langages courants.

Le reste est à l'avenant. Le débogueur se connecte par SSH à la cible, la
compilation se fait dans le conteneur à la demande de l'hôte, le formatage peut
être local ou distant selon ce qui est installé où. Chaque pièce est un
programme séparé, reliée aux autres par un protocole texte ou par un socket.

> **Note.** `podman` et `docker` ne sont pas installés dans le conteneur de
> rédaction — on ne lance pas facilement un conteneur depuis l'intérieur d'un
> autre. Les commandes de cette section sont données d'après la documentation
> de Podman, qui est l'outil installé par défaut sur Fedora. Les commandes
> `unshare`, `lsns` et la lecture de `/proc/$$/ns/` fonctionnent, elles, dans
> un shell ordinaire.

### Les autres façons d'isoler

Les conteneurs ne sont pas le seul outil d'isolation, et ils ne sont pas
toujours le bon.

| Outil | Pour quoi |
|---|---|
| `podman`, `docker` | applications et environnements complets, images distribuables |
| `systemd-nspawn` | un système complet dans un répertoire, sans image |
| `bwrap` (bubblewrap) | isoler un seul programme, finement ; la base de Flatpak |
| `firejail` | isoler une application de bureau, par profils |
| `chroot` | l'ancêtre : changer la racine, sans autre isolation |
| `flatpak` | distribuer une application de bureau avec son isolation |
| `toolbox`, `distrobox` | un conteneur intégré à l'hôte, pour le développement |
| machine virtuelle (`qemu`) | quand il faut un autre noyau, ou une isolation forte |

`distrobox` mérite une mention pour l'usage quotidien : il crée un conteneur
dont le répertoire personnel est celui de l'hôte et dont les applications
graphiques s'affichent normalement. On y installe une distribution différente —
une Debian stable sur une Fedora, par exemple — et on l'utilise comme un
shell de plus.

Et la distinction avec une machine virtuelle doit rester claire. Un conteneur
partage le noyau de l'hôte : il est léger, il démarre en quelques
millisecondes, et son isolation dépend de la correction du noyau. Une machine
virtuelle émule le matériel : elle est lourde, elle démarre en quelques
secondes, et son isolation est beaucoup plus forte. Pour isoler un
environnement de développement, le conteneur suffit. Pour exécuter du code dont
on se méfie, la machine virtuelle est le bon outil.

---

## 2.15 Ce que les outils nous apprennent

Ce chapitre a parcouru deux territoires. Il faut maintenant dire ce qu'ils ont
en commun, parce que c'est le véritable sujet du livre.

### Cinq constats

**Un : l'interface pauvre est ce qui rend la composition possible.** Un flux
d'octets ne porte ni type, ni schéma, ni nom de champ. C'est un défaut, mesuré
en 2.8. C'est aussi la raison pour laquelle `jq`, écrit en 2012, s'emboîte
derrière `curl`, écrit en 1996, sans qu'aucun des deux n'ait eu à connaître
l'autre. Une interface riche demande un accord préalable ; une interface pauvre
n'en demande aucun. Le prix est payé à chaque étage, le bénéfice est perçu à
chaque outil nouveau.

**Deux : chaque outil sait formater sa sortie.** `find -printf`, `stat -c`,
`rpm --queryformat`, `nmcli -t -f`, `podman --format`, `ip -j`, `curl -w`,
`journalctl -o json`, `ffprobe -print_format json`. Ce n'est pas une
coïncidence : c'est la conséquence obligée du choix de l'interface texte. Un
outil qui écrit dans un tube doit laisser l'appelant décider de la forme, sinon
il force l'appelant à l'analyser. Les outils des années 2010 et 2020 ont
poussé l'idée jusqu'au JSON, ce qui est l'aveu que le texte brut avait une
limite — et la preuve qu'on pouvait la dépasser sans changer le tube.

**Trois : le noyau n'a pas d'interface réservée.** `/proc` et `/sys` exposent
l'état du système sous forme de fichiers textes, pas sous forme d'une
bibliothèque. Toute application graphique qui affiche une température lit le
même fichier qu'un `cat`. Il n'existe pas de porte dérobée par laquelle les
programmes graphiques auraient un accès privilégié, parce qu'il n'y a qu'une
porte.

**Quatre : les services de l'espace utilisateur annoncent leur interface.**
D-Bus est introspectable : un service décrit ses méthodes, et un client en
ligne de commande les appelle comme n'importe quel autre client. `busctl
monitor` pendant un clic sur une icône montre le message qui part — et ce
message, on peut le réémettre. Ce n'est pas du texte, et cela ne contredit pas
la thèse : ce qui compte est l'absence d'accès réservé.

**Cinq : les mécanismes sont plus petits qu'on ne croit.** Un conteneur, c'est
deux fonctionnalités du noyau, observables dans `/proc` et déclenchables par
`unshare`. La gestion de paquets, c'est une base de données locale et un
format de requête. La configuration de KDE, c'est des fichiers `.ini`. Chaque
fois qu'on descend d'un cran, on trouve quelque chose de plus simple que
l'interface qui le présente — et de pilotable.

### La conséquence pratique

Ces cinq constats produisent une méthode, et c'est elle qu'il faut retenir du
chapitre.

Quand on se demande si une chose est automatisable sous Linux, la réponse est
presque toujours oui, et le chemin pour la trouver est toujours le même :
identifier le service ou le fichier qui porte l'état, trouver le client en
ligne de commande qui lui parle, lui demander une sortie structurée, et laisser
les outils de la première moitié de ce chapitre faire le reste.

C'est ce que faisait le pipeline d'exemple de la section 2.1, et c'est ce que
faisait le `comm -13` de l'audit réseau en 2.11. Le même `awk` qui calcule un
salaire moyen compte les codes de réponse HTTP, et le même `sort` trie des noms
de paquets par taille. Les outils n'ont pas de domaine : ils ont une forme
d'entrée.

### Le lien avec le reste du livre

Le chapitre 1 a présenté `bash` comme un langage d'ordonnancement de commandes
— un chef de gare qui aiguille des flux sans savoir ce qu'ils contiennent. Ce
chapitre a montré les trains. Le chapitre 3 montrera que le terminal lui-même
est fait de couches qu'on peut remplacer sans que les autres s'en aperçoivent,
et le chapitre 4 montrera qu'un flux de texte suffit à produire un livre
composé.

Les quatre chapitres décrivent la même architecture vue de quatre endroits :
des programmes petits, une interface commune, aucune porte réservée, et une
compatibilité qui se compte en décennies. Ce n'est pas de la nostalgie pour des
outils anciens. C'est le constat qu'un choix de conception fait en 1973 — faire
circuler des octets plutôt que des structures — produit encore aujourd'hui des
possibilités que ses auteurs n'avaient pas imaginées, et que `jq`, `podman` et
`wpctl` sont la preuve que le mécanisme accepte toujours des outils neufs.

---

## Pour aller plus loin

**Les outils de texte.** *The AWK Programming Language*, d'Aho, Weinberger et
Kernighan, deuxième édition en 2024 : soixante pages pour tout `awk`, par ses
auteurs, et c'est le meilleur livre technique court jamais écrit. *sed & awk*
de Dougherty et Robbins, chez O'Reilly, pour le détail de `sed`. *Mastering
Regular Expressions* de Jeffrey Friedl pour les expressions régulières, y
compris les moteurs et leurs performances. Les manuels GNU de `grep`, `sed` et
`gawk` sont complets et bien écrits : `info gawk` en particulier.

**La ligne de commande en général.** *The Linux Command Line* de William
Shotts, libre et régulièrement mis à jour, est la meilleure introduction
d'ensemble ; une copie est dans les références de ce livre. *Classic Shell
Scripting* de Robbins et Beebe pour l'écriture de scripts portables. *The Art
of Unix Programming* d'Eric Raymond pour la philosophie, à lire avec un peu de
recul critique.

**Les formats structurés.** Le manuel de `jq` (`jqlang.github.io/jq`), celui de
Miller (`miller.readthedocs.io`), et le livre de Nushell
(`nushell.sh/book`) pour l'approche par tables typées.

**Le système.** La documentation de `systemd` sur
`freedesktop.org/software/systemd`, la spécification D-Bus sur
`dbus.freedesktop.org/doc/dbus-specification.html`, et le tutoriel D-Bus sur la
même adresse. `man 7 namespaces` et `man 7 cgroups` pour les mécanismes
d'isolation, qui sont parmi les pages de manuel les mieux écrites du système.

**Les conteneurs.** La documentation de Podman
(`docs.podman.io/en/stable/Commands.html`), celle de Docker
(`docs.docker.com/reference/cli/docker/`) qui éclaire parfois les subtilités des
commandes de Podman, la spécification des conteneurs de développement sur
`containers.dev`, et `langserver.org` pour choisir un serveur de langage.

**La gestion de versions.** *Pro Git* de Scott Chacon, libre sur
`git-scm.com/book/fr`, en français. Pour l'écosystème Pharo, le livret
*Managing your code with Iceberg* sur `books.pharo.org`.

---

## Note de production

Ce chapitre est un brouillon, et l'état de vérification de ses exemples est le
suivant.

**Exécutés et vérifiés** sur la machine de rédaction — gawk 5.3.2, GNU sed 4.9,
GNU grep 3.12, jq 1.8.1, coreutils, `rpm`, `tar` avec `zstd`, `lsblk`,
`od`, `xxd` : tous les exemples des sections 2.1 à 2.8, et ceux de 2.10 qui
utilisent `rpm`, plus les lectures de `/proc` en 2.9. Les sorties reproduites
dans le texte sont les sorties réelles.

**Donnés d'après la documentation**, non exécutés, faute d'un environnement
complet : les exemples de 2.11 (réseau), 2.12 (son, bureau), 2.13 (D-Bus) et
2.14 (`podman`). Le conteneur de rédaction n'a pas `systemd` comme PID 1, n'a
pas de bus D-Bus, et n'a ni `ip`, ni `ss`, ni `nmcli`, ni `pactl`, ni
`podman`. Ces sections doivent être relues sur une machine Fedora complète
avant publication.

**Points à vérifier** à cette relecture :

- le comportement exact de `wpctl set-volume` avec la syntaxe `5%+`, qui a
  changé entre les versions de WirePlumber ;
- la disponibilité de `kreadconfig6` et `kwriteconfig6` selon la version de
  Plasma, et le nom exact du service `org.kde.KWin` ;
- la signature de `org.freedesktop.Notifications.Notify`, stable depuis
  longtemps mais à confirmer ;
- la valeur par défaut de `kernel.unprivileged_userns_clone` sur Fedora 43 ;
- le nom du dépôt et la version de `fedora:43` dans le `Containerfile`, à
  aligner sur la version courante à la publication ;
- la collation `fr_FR.UTF-8` de la note de la section 2.2, impossible à
  vérifier ici : seules les locales `C` et `C.utf8` sont installées.

**Illustrations à produire** pour ce chapitre :

1. l'entonnoir du pipeline de la section 2.1 — produire, réduire, transformer,
   agréger, présenter — avec les débits indicatifs à chaque étage ;
2. le cycle d'exécution de `sed` de la section 2.5 : espace de travail, espace
   de réserve, et les six commandes qui les relient ;
3. le modèle d'`awk` de la section 2.6 : enregistrement, champs, règles, et les
   deux blocs `BEGIN` et `END` ;
4. les deux pipelines comparés de la section 2.8 : texte réanalysé à chaque
   étage, contre objets traversants ;
5. les couches du son de la section 2.12 : ALSA, PipeWire, applications, avec
   le client en ligne de commande de chacune ;
6. les espaces de noms d'un conteneur de la section 2.14 : ce qui est partagé
   avec l'hôte, ce qui est cloisonné.
