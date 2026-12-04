# Chapitre 4 — Le texte, les filtres et les motifs

> Brouillon de rédaction. Ce fichier est la source de travail du chapitre ;
> la conversion vers `index.mom` (groff `-mom`) viendra ensuite.

Avant les outils, le contrat qu'ils respectent tous. Ce chapitre décrit ce
qu'est un filtre, passe en revue ceux que tout le monde utilise, et présente
les expressions régulières, qui sont le langage commun des chapitres
suivants.

---

## 4.1 Le texte comme interface commune

### Ce que la partie précédente a laissé en suspens

Le tube `|` de la partie précédente est un mécanisme remarquablement bête. Il
relie la sortie standard d'un processus à l'entrée standard d'un autre, et il
transporte des octets. Il ne sait rien du sens de ces octets. Il ne connaît ni
type, ni schéma, ni encodage, ni enregistrement, ni champ.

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
trois outils découpent de la même façon. Nous y reviendrons longuement au
chapitre *Fichiers, formats et objets* ; pour l'instant, retenons que c'est le
marché : on paie en analyse répétée ce qu'on gagne en liberté de composition.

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
avec un argument, `wc` affiche aussi le nom du fichier, parce qu'il le
connaît.

Quelques outils dérogent au contrat, et ce sont exactement ceux qui posent
problème dans un pipeline. `tr` ne lit que stdin et refuse les arguments de
fichier. `xargs` ne traite pas son entrée comme des données mais comme des
arguments. `find` ne lit rien du tout et produit un flux. Chaque fois qu'un
outil s'écarte du contrat, il faut le savoir — c'est la source de la moitié
des pipelines qui ne marchent pas.

### L'inventaire, en une page

Voici l'outillage texte d'une distribution Linux ordinaire. L'essentiel n'est
pas à installer : `coreutils`, `findutils`, `grep`, `sed` et `gawk` donnent le
tableau à deux exceptions près. `patch` vient de son propre paquet, présent
le plus souvent mais pas toujours, et `hunspell` demande en plus un
dictionnaire — `hunspell-fr` pour le français — qui n'est jamais installé
d'office.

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

Trente et un programmes en vingt-quatre lignes de tableau, aucun n'excédant
quelques milliers de lignes de code, et leur combinaison couvre à peu près
tout ce qu'on demande ordinairement à un tableur ou à un script Python de
cinquante lignes.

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
que la section *Le filet de sécurité : `set -euo pipefail`*
recommandait cette option, et que `${PIPESTATUS[@]}`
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

## 4.2 Les filtres, un par un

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

`cat -A` est l'outil de diagnostic du texte invisible. Il affiche `$` en fin
de ligne, `^I` pour une tabulation, `^M` pour un retour chariot. Un fichier
venu de Windows se reconnaît immédiatement : ses lignes finissent par `^M$`.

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
enregistrement, mais `wc -l` dira 1. Les deux ont raison selon leur
définition, et c'est à vous de savoir laquelle vous voulez.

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
colonne en liste séparée par des virgules, ce qui sert à construire un
argument pour une autre commande. C'est le pendant de `tr '\n' ','`, en plus
propre, parce qu'il n'ajoute pas de virgule finale.

`join` est une jointure relationnelle sur un champ commun. Elle exige que les
deux fichiers soient **triés sur la clé** :

```bash
join employes.txt salaires.txt       # jointure interne
join -a1 employes.txt salaires.txt   # jointure externe à gauche
join -1 2 -2 1 fich1 fich2           # clé en champ 2 à gauche, 1 à droite
join -t',' -o 1.1,2.3 a.csv b.csv    # CSV, colonnes de sortie choisies
```

Et comme le tri est obligatoire, la substitution de processus du chapitre
*Redirections et tubes* est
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

Nous reverrons cette tournure au chapitre consacré à `awk` ; c'est l'idiome
`awk` le plus rentable à connaître. `join` garde son usage dans un script
strictement portable, ou sur des fichiers déjà triés par nature — deux
journaux horodatés, par exemple.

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

Trois de ces options méritent une démonstration, parce qu'elles règlent
chacune un problème qui autrement se termine en script.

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
> point a été vérifié : la locale `fr_FR.UTF-8` a été installée dans le
> conteneur de rédaction, et `sort` y place bien `Avion` avant `banane`, et
> `École` et `évier` à leur place alphabétique au lieu de les rejeter après
> `zèbre` comme le fait la locale `C`.

### Dédoublonner et compter : `uniq`

`uniq` ne compare que des lignes **voisines**. Ce n'est pas une limitation
arbitraire : c'est ce qui lui permet de traiter un flux infini sans mémoire.
Le corollaire est qu'il faut trier avant.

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
Mais `uniq -c` n'a pas d'équivalent dans `sort`, et c'est précisément `uniq
-c` qu'on utilise le plus : le comptage par valeur, c'est-à-dire un `GROUP
BY`.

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
processus du chapitre *Redirections et tubes* permet de brancher un pipeline
complet en dérivation, sans arrêter le principal.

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

**`-0` avec `find -print0`.** Par défaut, `xargs` découpe sur les espaces,
donc un fichier nommé `mon rapport.txt` devient deux arguments et `rm` détruit
deux fichiers qui n'existent pas — ou, pire, deux qui existent. Le séparateur
NUL est le seul octet qui ne peut pas apparaître dans un nom de fichier, et
c'est pour cela qu'il est le bon séparateur.

**`-P` pour la parallélisation.** C'est la fonction qui n'a pas d'équivalent
simple ailleurs. `xargs -P$(nproc)` sature les cœurs disponibles sur un
travail découpé par fichier, et le gain est réel sur une conversion d'images
ou une compression en masse.

Faut-il `xargs` ou une boucle `for` ? La boucle est plus lisible et gère
naturellement les noms avec espaces si les variables sont entre guillemets.
`xargs` gagne sur deux terrains : le parallélisme, et le nombre d'arguments
— une boucle `for f in *.txt` échoue avec « liste d'arguments trop longue »
au-delà de quelques dizaines de milliers de fichiers, là où le découpage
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
pipelines. Il lit un flux en colonnes et les aligne sur la plus longue
valeur :

```
$ awk '{print $1","$2","$3}' emp.txt | column -t -s,
Alice  30  45000
Bob    25  52000
Carol  35  38000
```

C'est l'étage « présenter » de l'entonnoir de la section
*Le texte comme interface commune*, et il coûte une seule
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

Deux formes sont à retenir. `//TRANSLIT` translittère au lieu d'échouer, ce
qui sert à fabriquer des noms de fichiers sans accents. Et `iconv -f utf-8 -t
utf-8` ne convertit rien mais **valide** : si le fichier contient une séquence
UTF-8 invalide, `iconv` échoue en donnant la position de l'octet fautif. C'est
le détecteur de fichier corrompu le plus simple qui existe.

Pour deviner l'encodage d'un fichier inconnu, `file` donne une réponse
heuristique et `uchardet` une réponse plus fiable. Aucun des deux n'est sûr :
l'encodage n'est pas dans le fichier, c'est une convention extérieure, et
c'est exactement le genre d'information qu'un flux d'octets ne porte pas.
Retenons-le pour la section *Texte contre objets : la comparaison honnête*,
au chapitre *Fichiers, formats et objets*.

---

## 4.3 Les expressions régulières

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

Les **classes POSIX** sont la partie à retenir en priorité, parce qu'elles
sont les seules à être correctes en dehors de l'anglais :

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
> intervalle dans l'ordre de collation de la locale courante, et cet ordre
> décide seul de son contenu. Mesuré avec GNU grep 3.12 : en `fr_FR.UTF-8`,
> `[a-z]` retient `é`, `è`, `ç` et `ü`, que la collation française classe avec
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
> l'affichage, elle décide de ce qui compte comme une lettre.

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
# <b>
# </b>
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
d'implémentation, mais par nature mathématique. Un motif qui semble marcher
sur vos trois exemples échouera sur l'imbrication que vous n'avez pas essayée.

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
