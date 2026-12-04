# Chapitre 5 — `grep`, `sed` et `awk`

> Brouillon de rédaction. Ce fichier est la source de travail du chapitre ;
> la conversion vers `index.mom` (groff `-mom`) viendra ensuite.

Trois outils portent l'essentiel du travail sur le texte, et ils se
répartissent la tâche proprement : `grep` décide ce qui passe, `sed` réécrit
ce qui passe, `awk` traite ce qui passe comme des champs. Chacun est un petit
langage, et chacun a une frontière qu'il ne faut pas franchir.

---

## 5.1 `grep` — garder ou jeter des lignes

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

`grep` travaille **ligne par ligne**, et c'est sa limite structurelle. Un
motif qui s'étend sur deux lignes lui échappe. Il n'a ni mémoire ni état : il
ne peut pas dire « affiche la ligne qui suit la troisième occurrence », ni «
affiche les lignes entre tel marqueur et tel autre ».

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
valent l'installation pour fouiller du code, et le conteneur de rédaction de
ce livre dispose d'ailleurs d'`ugrep`.

Ils ne remplacent pas `grep` pour autant. Dans un script destiné à durer,
`grep` est présent partout, son comportement est normalisé par POSIX, et il
n'a pas d'opinion sur les fichiers qu'il doit ignorer — ce qui est précisément
ce qu'on veut d'un outil appelé par un programme.

---

## 5.2 `sed` — éditer un flux

`sed` est un éditeur de texte sans écran. Il reçoit un flux, applique un
programme d'édition à chaque ligne, et émet le résultat. Il descend
directement de l'éditeur `ed`, et sa syntaxe est celle des commandes qu'on
tapait dans `ed` — ce qui explique sa concision et son aspect hermétique.

Son intérêt pratique est immense : c'est le seul outil qui permette de
modifier du texte dans un pipeline, sans fichier temporaire, sans charger le
fichier en mémoire, sur un flux de n'importe quelle taille.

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
pratiques, et la troisième a déjà fait perdre des données à beaucoup de
monde :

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

## 5.3 `awk` — le texte structuré

`awk` est le point culminant de ce chapitre. Ce n'est pas un filtre : c'est un
**langage de programmation complet**, spécialisé dans une forme de données —
des enregistrements découpés en champs. Il a été écrit en 1977 par Alfred Aho,
Peter Weinberger et Brian Kernighan, dont il porte les initiales, et il est
resté une référence : son manuel tient en soixante pages, et il n'a connu
qu'une seule refonte. Elle date de 1985, et c'est elle qui lui a donné les
fonctions définies par l'utilisateur, les expressions rationnelles dynamiques
et `getline` — c'est-à-dire une bonne part de ce que ce chapitre utilise.
Rien d'essentiel n'a bougé depuis.

Sa raison d'être est exactement celle qui manquait à la fin de la section
*Le texte comme interface commune*. Un flux de
texte n'a pas de structure déclarée ; `awk` lui en impose une, à peu de frais,
et donne aussitôt les moyens de calculer dessus.

### Le modèle

Trois idées, et tout le reste en découle.

**Un : l'entrée est une suite d'enregistrements.** Par défaut, un
enregistrement est une ligne. Le séparateur est la variable `RS`, qu'on peut
changer.

**Deux : chaque enregistrement est découpé en champs.** Les champs sont `$1`,
`$2`, … et `$0` est l'enregistrement entier. Le séparateur est `FS`, par
défaut « toute suite d'espaces et de tabulations ». `NF` donne le nombre de
champs, ce qui permet `$NF` pour le dernier champ et `$(NF-1)` pour
l'avant-dernier.

**Trois : un programme `awk` est une liste de règles `motif { action }`.**
Pour chaque enregistrement, `awk` évalue chaque motif, et exécute l'action de
ceux qui sont vrais. Un motif sans action veut dire « afficher » ; une action
sans motif veut dire « pour tout enregistrement ».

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
si `$3` ressemble à un nombre, et des chaînes sinon. Un champ contenant `12
ans` sera traité comme le nombre 12 dans un contexte numérique. C'est le
confort du texte non typé — et sa principale faiblesse, sur laquelle nous
reviendrons au chapitre *Fichiers, formats et objets*.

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

Cette dernière forme est remarquable : `awk` ouvre autant de fichiers de
sortie qu'il y a de valeurs distinctes, et ventile le flux. Une ligne de code
pour découper un gros fichier par catégorie.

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

Un piège mérite d'être connu, parce qu'il est contre-intuitif. Changer `OFS`
ne suffit pas à changer la sortie de `print` : `awk` ne reconstruit `$0` que
si un champ a été **modifié**. D'où l'idiome `$1=$1`, qui ne change rien mais
force la reconstruction :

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
la première rencontre d'une ligne, `vu[$0]` vaut 0, donc `!0` est vrai, donc
la ligne est affichée — et le `++` la marque. Aux rencontres suivantes,
`vu[$0]` est non nul, `!` le rend faux, la ligne est jetée. C'est un `sort -u`
qui préserve l'ordre d'origine et ne lit le fichier qu'une fois.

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

`gensub` est propre à gawk et résout un défaut réel de `sub`/`gsub` :
celles-ci modifient leur cible au lieu de rendre un résultat, ce qui empêche
de les composer.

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

`awk` peut lire et écrire ailleurs que dans son flux, ce qui le rend capable
de piloter d'autres commandes — un point qui servira dans la seconde moitié de
ce chapitre.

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
lecture du **premier** fichier, puisque `FNR` repart à 1 au fichier suivant.
On charge donc le premier fichier dans un tableau, puis on traite le second.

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
dans un langage généraliste, et qui tient en huit lignes d'`awk` déjà
installé.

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
