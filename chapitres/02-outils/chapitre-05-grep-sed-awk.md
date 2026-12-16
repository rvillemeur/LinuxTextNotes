# Chapitre 5 — `grep`, `sed` et `awk`

> Brouillon de rédaction. Ce fichier est la source de travail du chapitre ;
> la conversion vers `index.mom` (groff `-mom`) viendra ensuite.

Trois outils font l'essentiel du travail sur le texte, et chacun a son rôle :
`grep` choisit les lignes à garder, `sed` les modifie, `awk` les découpe en
champs pour calculer dessus. Chacun est un petit langage, et chacun a des
limites qu'il vaut mieux connaître.

---

## 5.1 Garder ou jeter des lignes : `grep`

`grep` pose une seule question à chaque ligne : correspond-elle au motif ? Son
nom vient d'une commande de l'éditeur `ed` qui faisait déjà cela, `g/re/p`
(*globally search a regular expression and print*). Cinquante ans plus tard,
elle s'écrit toujours de la même façon.

### Les options utiles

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

Certaines de ces options méritent un exemple.

**`-q`, pour tester.** `grep -q` n'affiche rien et renvoie 0 s'il a trouvé.
C'est la bonne façon d'écrire un test dans un script, et il s'arrête à la
première correspondance au lieu de lire tout le fichier :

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

**`-F`, pour chercher une chaîne littérale.** Sans expression régulière à
compiler, `grep -F` est nettement plus rapide, et il n'y a pas de surprise :
un point reste un point.

```bash
grep -F '198.51.100.1' access.log   # pas d'interprétation du point
grep -Ff ips_a_bannir.txt access.log  # des milliers de motifs littéraux
```

La combinaison `-Ff` sert pour les longues listes de motifs : `grep` construit
un seul automate pour tous les motifs du fichier et ne lit l'entrée qu'une
fois. Comparer dix mille adresses à un journal d'un million de lignes prend
quelques secondes, là où une boucle shell prendrait des heures.

**`-r` avec `--include`, pour fouiller un dépôt.**

```bash
grep -rn --include='*.py' 'def traiter' .
grep -rn --exclude-dir=.git 'TODO' .
grep -rl 'ancienne_fonction' src/ | xargs sed -i 's/ancienne_fonction/nouvelle/g'
```

La dernière ligne fait un remplacement global dans un projet : `grep -rl`
donne la liste des fichiers concernés, et `xargs sed -i` les modifie. Beaucoup
d'éditeurs proposent la même chose dans un menu.

### Ce que `grep` ne fait pas

`grep` travaille **ligne par ligne**. Un motif qui s'étend sur deux lignes lui
échappe, et comme il ne garde aucun état, il ne peut pas afficher « la ligne
qui suit la troisième occurrence », ni « les lignes entre tel marqueur et tel
autre ».

Pour cela, il faut `sed` ou `awk`. On peut résumer ainsi la répartition :

| Besoin | Outil |
|---|---|
| Garder ou jeter des lignes selon un motif | `grep` |
| Modifier le contenu des lignes | `sed` |
| Travailler sur des plages entre deux marqueurs | `sed` ou `awk` |
| Travailler champ par champ | `awk` |
| Compter, agréger, calculer | `awk` |
| Mémoriser quelque chose d'une ligne à l'autre | `awk` |

### Les variantes modernes

`ripgrep` (`rg`), `ugrep` et `ag` sont des réécritures de `grep`, plus rapides
sur une arborescence parce qu'ils travaillent en parallèle et tiennent compte
de `.gitignore`. Pour chercher dans du code, ils valent la peine d'être
installés.

Dans un script destiné à durer, on garde pourtant `grep` : il est présent
partout, son comportement est normalisé par POSIX, et il n'ignore aucun
fichier de lui-même, ce qu'on attend d'un outil appelé par un programme.

---

## 5.2 Éditer un flux : `sed`

`sed` est un éditeur de texte sans écran. Il lit un flux, applique un
programme d'édition à chaque ligne et écrit le résultat. Il descend
directement de l'éditeur `ed`, dont il reprend la syntaxe des commandes, d'où
son aspect concis et un peu hermétique.

C'est le seul outil qui permette de modifier du texte au milieu d'un pipeline,
sans fichier temporaire et sans charger le fichier en mémoire, quelle que soit
la taille du flux.

### Le modèle d'exécution

Pour comprendre `sed`, il faut connaître la boucle qu'il exécute pour chaque
ligne d'entrée :

1. lire la ligne suivante dans l'**espace de travail** (*pattern space*), sans
   son saut de ligne ;
2. appliquer, dans l'ordre, chaque commande du programme dont l'adresse
   correspond ;
3. afficher l'espace de travail, sauf si `-n` a été demandé ;
4. vider l'espace de travail ;
5. recommencer.

Ce modèle explique la plupart des comportements surprenants de `sed`.

D'abord, **toutes les commandes travaillent sur le même espace de travail.**
`sed 's/a/b/; s/b/c/'` transforme `a` en `c`, parce que la deuxième
substitution voit le résultat de la première. C'est voulu, mais on s'y laisse
prendre quand on écrit deux substitutions à la suite sans y penser.

Ensuite, **`sed` ne voit qu'une ligne à la fois**, sauf si on utilise `N`,
`n`, `H`, `G` ou `x`, décrits plus loin.

Il existe un second tampon, l'**espace de réserve** (*hold space*), jamais
affiché, qui est conservé d'une ligne à l'autre. C'est la seule mémoire de
`sed`.

![Le cycle de `sed` : espace de travail et espace de réserve](assets/cycle-sed.png)

### La substitution

La commande `s` représente l'essentiel de l'usage de `sed`.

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

GNU sed ajoute les conversions de casse, qui respectent la locale,
contrairement à `tr` :

```
$ echo "café" | sed 's/.*/\U&/'
CAFÉ
```

| Séquence | Effet |
|---|---|
| `\U`, `\L` | tout en majuscules, en minuscules, jusqu'à `\E` |
| `\u`, `\l` | le caractère suivant seulement |
| `\E` | fin de la conversion |

Le délimiteur de `s` n'est pas forcément `/`, ce qui rend lisibles les
substitutions sur des chemins :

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

La plage entre deux motifs est la fonction la plus utile de `sed` au
quotidien, et peu d'outils la proposent :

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
sed '/motif/q' fichier         # q : quitter, s'arrête de lire
sed 'y/abc/xyz/' fichier       # y : translittérer, comme tr
sed -n '$=' fichier            # = : afficher le numéro de ligne
sed -n '/motif/w extrait.txt' f  # w : écrire dans un fichier
sed 's/a/b/; T; s/c/d/' f      # T : brancher si la substitution a échoué
```

`q` arrête `sed`, et donc la lecture. C'est la façon la plus rapide d'extraire
le début d'un très gros fichier jusqu'à une condition, puisque la suite n'est
pas lue :

```bash
sed '1000q' enorme.log            # équivaut à head -1000, sans lire le reste
sed -n '/^FIN_ENTETE/q;p' f.txt   # tout jusqu'au marqueur, puis stop
```

`w` répartit un flux entre plusieurs fichiers en une seule passe :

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

`-i` ne fait pas partie de POSIX. GNU sed écrit un fichier temporaire, puis le
renomme à la place de l'original, avec les conséquences suivantes :

- le fichier change d'inode, donc les liens physiques sont rompus ;
- les permissions et le propriétaire sont normalement préservés, mais pas les
  attributs étendus ni le contexte SELinux dans tous les cas ;
- **`-i` sans sauvegarde est irréversible**, et un motif mal écrit détruit le
  fichier sans avertissement.

La bonne façon de faire est d'essayer d'abord sans `-i`, de regarder le
résultat, puis seulement d'ajouter `-i`. On peut aussi écrire `-i.bak`, qui
garde une copie de l'original.

Les agents logiciels qui travaillent dans un shell emploient souvent `sed -i`
pour corriger plusieurs fichiers d'un coup. Relire leur commande avant de la
laisser tourner demande les mêmes notions : ce que le motif attrape, et sur
quels fichiers.

> **Avertissement.** `sed -i` sur un lien symbolique remplace le lien par un
> fichier régulier, sauf avec `--follow-symlinks`. Sur `/etc`, où beaucoup de
> fichiers sont des liens gérés par `alternatives` ou par `systemd`, c'est un
> vrai danger.

### Travailler sur plusieurs lignes

Les commandes du tableau suivant permettent de travailler sur plusieurs lignes. C'est la partie
difficile de `sed`, et on s'en sert rarement, mais pour certains traitements
aucun autre outil n'est aussi direct.

| Commande | Effet |
|---|---|
| `n` | affiche l'espace de travail et lit la ligne suivante dedans |
| `N` | **ajoute** la ligne suivante à l'espace de travail, séparée par `\n` |
| `D` | supprime jusqu'au premier `\n` et relance le cycle sans relire |
| `h`, `H` | copie, ajoute l'espace de travail dans l'espace de réserve |
| `g`, `G` | copie, ajoute l'espace de réserve dans l'espace de travail |
| `x` | échange les deux espaces |

D'abord, regrouper les lignes deux par deux avec `N` :

```
$ printf '1\n2\n3\n4\n' | sed -n 'N;s/\n/ /p'
1 2
3 4
```

Ensuite, un exemple classique, qui inverse l'ordre des lignes d'un fichier
comme le fait `tac`, avec l'espace de réserve pour seule mémoire :

```
$ printf '1\n2\n3\n' | sed -n '1!G;h;$p'
3
2
1
```

Le programme se lit ainsi : sauf à la première ligne (`1!`), ajouter l'espace
de réserve à l'espace de travail (`G`) ; copier le tout dans l'espace de
réserve (`h`) ; à la dernière ligne seulement (`$`), afficher (`p`). Le
fichier est accumulé à l'envers, puis affiché en une fois.

Plus utile en pratique, une boucle et une étiquette recollent les lignes de
continuation d'un fichier de configuration :

```
$ printf 'a\\\nb\nc\n' | sed -e ':a' -e '/\\$/N; s/\\\n//; ta'
ab
c
```

`:a` définit une étiquette, et `ta` y revient si la dernière substitution a
réussi : une boucle, dans un éditeur de flux de 1974.

> **Note.** Quand un programme `sed` dépasse trois lignes ou se met à utiliser
> l'espace de réserve, il vaut presque toujours mieux passer à `awk`. `sed`
> est très efficace pour les substitutions et les plages ; au-delà, sa
> concision le rend illisible, et il n'offre ni commentaires ni noms de
> variables pour aider le lecteur suivant.

### `sed` ou `awk` ?

```bash
# remplacer le troisième champ d'un CSV : pénible en sed
sed -E 's/^(([^,]*,){2})[^,]*/\1NOUVEAU/' fichier.csv

# naturel en awk
awk -F',' 'BEGIN{OFS=","} {$3="NOUVEAU"; print}' fichier.csv
```

La différence tient en une phrase : `sed` voit du **texte**, `awk` voit des
**enregistrements découpés en champs**. Dès que la position d'une donnée
compte, `awk` l'exprime directement, alors que `sed` doit la reconstruire avec
des groupes de capture.

---

## 5.3 Traiter des champs : `awk`

`awk` n'est pas seulement un filtre : c'est un **langage de programmation
complet**, spécialisé dans un type de données, les enregistrements découpés en
champs. Alfred Aho, Peter Weinberger et Brian Kernighan l'ont écrit en 1977,
et son nom vient de leurs initiales. Une refonte en 1985 lui a apporté les
fonctions définies par l'utilisateur, les expressions régulières dynamiques et
`getline`, que ce chapitre présente plus loin. La dernière évolution notable
date de 2023 : l'awk de Kernighan prend en charge UTF-8, que `gawk` gérait
déjà, et lit le CSV avec l'option `--csv`, adoptée aussi par `gawk`.

Il répond au problème soulevé dans la section *Le tube ne transporte que des
octets* : un flux de texte n'a pas de structure déclarée. `awk` lui en donne
une, à peu de frais, et permet aussitôt de calculer dessus.

### Le modèle

Pour `awk`, l'entrée est une suite d'enregistrements. Par défaut, un
enregistrement est une ligne. Le séparateur est la variable `RS`, qu'on peut changer.

Chaque enregistrement est découpé en champs : les champs sont `$1`, `$2`,
etc., et `$0` est l'enregistrement entier. Le séparateur est `FS`, par défaut
« toute suite d'espaces et de tabulations ». `NF` donne le nombre de champs :
`$NF` désigne le dernier champ et `$(NF-1)` l'avant-dernier.

Un programme `awk` est une liste de règles `motif { action }`. Pour chaque
enregistrement, `awk` évalue chaque motif et exécute l'action de ceux qui sont
vrais. Un motif sans action signifie « afficher » ; une action sans motif
s'applique à tous les enregistrements.

```bash
awk 'motif { action }' fichier
awk '{ action }' fichier            # pour chaque ligne
awk 'motif' fichier                 # afficher les lignes qui correspondent
awk 'BEGIN { action }' fichier      # avant toute lecture
awk 'END { action }' fichier        # après la dernière ligne
```

`BEGIN` et `END` sont deux motifs spéciaux qui servent à agréger : on
initialise dans `BEGIN`, on accumule dans les règles, on affiche le résultat
dans `END`.

![Le modèle d'`awk` : enregistrements, champs, règles, `BEGIN` et `END`](assets/modele-awk.png)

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

`NR` et `FNR` sont les deux premières variables à retenir : leur différence
permet l'idiome à deux fichiers présenté en fin de section.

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

En `awk`, le type d'une comparaison dépend des valeurs, ce qui est pratique
mais demande de l'attention. `$3 > 40000` compare des nombres si `$3`
ressemble à un nombre, et des chaînes sinon. Un champ contenant `12 ans`
vaudra 12 dans un contexte numérique. C'est le revers d'un texte sans types,
sur lequel revient la section *Texte ou objets typés : bash et PowerShell*.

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

La dernière forme ouvre autant de fichiers de sortie qu'il y a de valeurs
distinctes et y répartit le flux : une ligne suffit pour découper un gros
fichier par catégorie.

`printf` reprend la syntaxe du C et sert dès qu'il faut aligner :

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

Le séparateur peut être une expression régulière complète, de plusieurs
caractères si besoin, ce qui règle le cas de beaucoup de formats mal conçus :

```
$ echo "aXXbXXc" | awk -F'XX' '{print $2}'
b
```

Un piège à connaître : changer `OFS` ne suffit pas à changer la sortie de
`print`, car `awk` ne reconstruit `$0` que si un champ a été **modifié**. D'où
l'idiome `$1=$1`, qui ne change rien mais force la reconstruction :

```
$ echo "a:b:c" | awk -F: -v OFS=- '{print}'
a:b:c
$ echo "a:b:c" | awk -F: -v OFS=- '{$1=$1; print}'
a-b-c
```

Enfin, `RS` change la notion d'enregistrement. Le cas le plus utile est
`RS=""`, qui active le **mode paragraphe** : un enregistrement est alors un
bloc séparé par des lignes vides, et le saut de ligne devient un séparateur de
champs en plus de `FS`.

```
$ printf 'a1\na2\n\nb1\nb2\n' | awk -v RS= '{print NR": "$1"/"$2}'
1: a1/a2
2: b1/b2
```

Ce mode convient à tous les formats où l'unité est un bloc et non une ligne :
un fichier `.ini`, un courriel, un en-tête HTTP ou la sortie de `lspci -v`.

### Calculer et agréger

Parmi les filtres, `awk` est le seul à savoir calculer.

```bash
awk '{s += $3} END {print "Total :", s}' emp.txt
awk '{s += $3} END {print "Moyenne :", s/NR}' emp.txt
awk 'NR==1 || $3>max {max=$3; qui=$1} END {print qui, max}' emp.txt
awk '{s += $3; s2 += $3*$3} END {print sqrt(s2/NR - (s/NR)^2)}' emp.txt
awk '{if (min=="" || $3<min) min=$3} END {print min}' emp.txt
```

Les variables n'ont pas besoin d'être déclarées : une variable non initialisée
vaut 0 dans un contexte numérique et la chaîne vide dans un contexte de
chaîne. C'est ce qui permet d'écrire `s += $3` sans préambule, mais aussi ce
qui fait qu'une faute de frappe dans un nom de variable ne produit aucune
erreur, juste un zéro. `gawk --lint` signale ces cas.

Les fonctions mathématiques disponibles sont `sqrt`, `exp`, `log`, `sin`,
`cos`, `atan2`, `int`, `rand` et `srand`.

### Les tableaux associatifs

En `awk`, tous les tableaux sont associatifs : les indices sont des chaînes.
Ce sont eux qui permettent d'analyser des données, et pas seulement de les
filtrer.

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

L'idiome `awk '!vu[$0]++'` se rencontre partout. À la première apparition
d'une ligne, `vu[$0]` vaut 0, `!0` est vrai et la ligne est affichée, puis
`++` la marque. Aux apparitions suivantes, `vu[$0]` n'est plus nul, `!` le
rend faux et la ligne est ignorée. On obtient un `sort -u` qui garde l'ordre
d'origine et ne lit le fichier qu'une fois.

Un rapport par catégorie tient en une commande :

```
$ awk -F';' '{s[$4]+=$3; n[$4]++}
             END {for (v in s) printf "%-8s %2d %8.0f\n", v, n[v], s[v]/n[v]}' p.csv \
  | sort
Lille     1    61000
Lyon      1    52000
Paris     2    41500
```

On obtient la ville, l'effectif et le salaire moyen. En SQL, ce serait `SELECT
ville, COUNT(*), AVG(salaire) FROM … GROUP BY ville` ; dans un tableur, un
tableau croisé dynamique.

> **Note.** L'ordre de parcours de `for (k in tableau)` n'est **pas défini**.
> Il ne faut pas en dépendre : on envoie la sortie dans `sort`, comme
> ci-dessus, ou on utilise `PROCINFO["sorted_in"]` de gawk. Un script qui
> semble trier correctement par hasard ne le fera plus sur une autre version
> d'`awk`.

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

`awk` concatène les indices avec `SUBSEP`, et `split` les sépare au retour :
on obtient un tableau croisé à deux dimensions en trois lignes.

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

`gensub` n'existe que dans gawk. Il corrige un défaut de `sub` et `gsub`, qui
modifient leur cible au lieu de renvoyer un résultat, ce qui empêche de les
composer.

```
$ echo "a-b-c" | awk '{print gensub(/-/, "+", "g")}'
a+b+c
```

### Les fonctions définies par l'utilisateur

`awk` accepte des fonctions avec paramètres, ce qui en fait un vrai langage.

```
$ awk -F';' 'function impot(s) { return s > 50000 ? s*0.3 : s*0.2 }
             {printf "%s %.0f\n", $1, impot($3)}' p.csv
Alice 9000
Bob 15600
Carol 7600
Dan 18300
```

Particularité à connaître : il n'y a pas de variables locales. Par convention,
on déclare les variables de travail comme des paramètres supplémentaires, que
l'appelant ne fournit pas :

```awk
function joindre(tab, n, sep,    i, r) {    # i et r sont locaux par convention
    r = tab[1]
    for (i = 2; i <= n; i++) r = r sep tab[i]
    return r
}
```

Les espaces avant `i, r` n'ont aucun effet ; elles signalent au lecteur que ces
deux paramètres servent de variables locales. C'est une convention, pas une
règle du langage.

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

`next` rend les programmes `awk` plus lisibles : au lieu d'imbriquer des
conditions, on passe à l'enregistrement suivant dès que possible.

```awk
/^#/   { next }           # ignorer les commentaires
NF == 0 { next }          # ignorer les lignes vides
         { traiter() }    # tout le reste
```

### Entrées et sorties extérieures

`awk` peut aussi lire et écrire ailleurs que dans son flux, et donc piloter
d'autres commandes :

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

Quand on ouvre beaucoup de flux, il faut les fermer avec `close()` : le nombre
de descripteurs ouverts en même temps est limité, et un script qui écrit dans
mille fichiers atteindra cette limite.

### L'idiome à deux fichiers

C'est sans doute l'idiome le plus utile. `NR == FNR` n'est vrai que pendant la
lecture du **premier** fichier, puisque `FNR` repart à 1 au fichier suivant.
On charge donc le premier fichier dans un tableau, puis on traite le second.

```
$ awk 'NR==FNR { sal[$1]=$2; next } $1 in sal { print $2, sal[$1] }' \
      sal.txt e2.txt
Alice 45000
Carol 52000
```

On obtient une jointure sans tri préalable, en une ligne, avec un contrôle
complet de la sortie. Les variantes viennent facilement :

```bash
# lignes de b.txt absentes de a.txt
awk 'NR==FNR {vu[$0]; next} !($0 in vu)' a.txt b.txt

# filtrer un journal avec une liste d'adresses
awk 'NR==FNR {bloque[$1]; next} $1 in bloque' liste.txt access.log

# enrichir un fichier avec un dictionnaire
awk -F';' 'NR==FNR {lib[$1]=$2; next} {print $0 ";" lib[$1]}' codes.csv data.csv
```

### Exemples complets

**Analyser un journal web.** Compter les requêtes par code de réponse, avec le
volume transféré, en une seule lecture du fichier :

```bash
awk '{codes[$9]++; octets[$9] += $10}
     END {printf "%-6s %8s %12s\n", "CODE", "NOMBRE", "OCTETS"
          for (c in codes) printf "%-6s %8d %12d\n", c, codes[c], octets[c]}' \
    access.log | sort -k1,1
```

Avec `grep`, `sort` et `uniq`, il faudrait une passe par code de réponse.
`awk` fait tout en une passe, parce qu'il garde des valeurs en mémoire.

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

Sélection par des règles, extraction par position, nettoyage avec `gsub`,
sortie formatée : dans un langage généraliste, on installerait une
bibliothèque pour ce genre de tâche, alors qu'il suffit ici de sept lignes
d'`awk`, déjà présent sur le système.

### Les variantes d'`awk`

| Implémentation | Statut |
|---|---|
| `gawk` | GNU awk, le plus riche ; par défaut sur la plupart des distributions |
| `mawk` | très rapide, POSIX strict, souvent `awk` sur Debian |
| `busybox awk` | minimal, pour l'embarqué |
| `onetrue awk`, `bwk` | l'awk original de Kernighan, maintenu, support UTF-8 depuis 2023 |

Sur beaucoup de distributions, `awk` est `gawk`. Certaines fonctions qu'on utilise sans y penser n'existent que dans
gawk : `gensub`, `PROCINFO["sorted_in"]`, `nextfile`, `--lint`, les vrais
tableaux à plusieurs dimensions et les grands nombres avec `-M`. Un script
destiné à plusieurs systèmes se vérifie avec `gawk --posix` ou avec `mawk`.

### Quand passer à un autre langage

Comme `awk` est un langage complet, on peut être tenté d'y écrire n'importe
quoi. Il vaut mieux changer d'outil dans les cas suivants :

- le programme dépasse une cinquantaine de lignes et gagnerait à être découpé
  en plusieurs fichiers ;
- il faut des structures de données plus riches qu'un tableau associatif plat
  ;
- il faut lire un format comme JSON, XML ou YAML, qui demande un analyseur et
  non un simple découpage. Le CSV avec guillemets fait exception depuis que
  `gawk --csv` sait le lire.

Dans ces cas, Python ou Perl sont plus lisibles et plus faciles à
maintenir. Mais le seuil est plus haut qu'on ne le croit : bien des scripts
Python d'une centaine de lignes pourraient s'écrire en dix lignes d'`awk`.

`grep`, `sed` et `awk` datent tous trois des années soixante-dix, et ils
évoluent encore : `sed -E` est entré dans POSIX en 2024, `awk` lit le CSV et
l'UTF-8 depuis 2023, et `ripgrep` a repris l'idée de `grep` pour les
arborescences de code. Le chapitre suivant quitte les lignes de texte pour les
fichiers eux-mêmes, et pour les formats qui demandent un vrai analyseur.

---
