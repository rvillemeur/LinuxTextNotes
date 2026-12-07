# Chapitre 13 — L'environnement texte aujourd'hui

> Brouillon de rédaction. Ce fichier est la source de travail du chapitre ;
> la conversion vers `index.mom` (groff `-mom`) viendra ensuite.

Les quatre premières parties ont décrit un environnement : un shell qui
enchaîne des commandes sans savoir ce qu'elles font, des outils qui échangent
des octets sans se connaître, un terminal fait de couches interchangeables, un
système de composition de 1973 qui produit encore des livres. Ce chapitre
regarde comment cet environnement vit avec des outils qui suivent une autre
logique, pourquoi il dure, comment il change encore, et ce qu'il devient
depuis que des modèles de langage pilotent des machines par la ligne de
commande.

---

## 13.1 D'autres logiques à côté du texte

Certains travaux se font mal avec des filtres de texte. Les outils qui s'en
chargent ne remplacent pas pour autant le tube : la plupart s'y branchent.

### Les gros volumes de données

`awk` traite un enregistrement à la fois : il lit une ligne, l'analyse, puis
l'oublie. Il peut ainsi lire un fichier plus grand que la mémoire, mais trois
choses le ralentissent quand le volume grandit.

**L'analyse est refaite à chaque lecture.** Un fichier CSV de cent gigaoctets
lu par dix pipelines est analysé dix fois. Un format colonnaire typé, comme
Parquet ou ORC, est analysé une fois, à l'écriture.

**Les colonnes inutiles sont lues quand même.** Pour extraire le troisième
champ, un pipeline lit chaque ligne en entier. Un format colonnaire ne lit que
la colonne demandée : sur une table de quarante colonnes dont on utilise
trois, les entrées-sorties sont divisées par dix.

**Le traitement est scalaire.** `awk` traite une valeur à la fois et convertit
sans cesse du texte en nombre, puis le nombre en texte. Un moteur vectorisé
(DuckDB, ClickHouse, Polars) traite des blocs de quelques milliers de valeurs
déjà typées, sur plusieurs cœurs.

L'écart se compte en un ou deux ordres de grandeur. L'agrégation par
catégorie de la section consacrée à `awk` devient alors :

```sql
SELECT ville, count(*), avg(salaire)
FROM 'employes.parquet'
GROUP BY ville;
```

Sur un fichier que `awk` mettrait un quart d'heure à lire, cette requête
répond en quelques secondes. En dessous de quelques gigaoctets, en revanche,
`awk` reste le bon outil : il est déjà installé, il ne demande ni schéma ni
import, et il a répondu avant qu'on ait fini d'écrire le `CREATE TABLE`.

> **Note.** Ces chiffres sont des ordres de grandeur, pas des mesures. Ils
> dépendent des données, du nombre de colonnes, de la compression et du
> matériel. Pour une mesure, il faut la faire sur ses propres données, avec
> `hyperfine`.

### Le travail visuel

Pour la retouche photo, le montage vidéo ou le dessin, la ligne de commande
n'a rien à proposer. Ces travaux consistent à juger un résultat à l'œil et à
l'ajuster par petites corrections, ce qui suppose de voir l'effet de chaque
geste.

Le partage passe pourtant moins entre l'image et le texte qu'entre
**décider** et **appliquer** :

```bash
mogrify -resize 1200x -quality 85 -strip *.jpg
ffmpeg -i entree.mkv -ss 00:01:30 -t 45 -c copy extrait.mkv
for f in *.png; do magick "$f" -trim "recadre/$f"; done
exiftool -all= -overwrite_original *.jpg
```

Pour décider du recadrage d'une photo, il faut un écran. Pour appliquer le
même recadrage à quatre mille photos, il faut une boucle. C'est pourquoi
ImageMagick et `ffmpeg` sont installés chez la plupart des professionnels de
l'image, à côté de leurs logiciels graphiques.

### Les traitements avec état

Un pipeline est lancé une fois, lit son entrée jusqu'au bout et s'arrête. Il
convient à une transformation, pas à un traitement qui doit garder un état. Un
pipeline ne sait pas :

- reprendre après un échec partiel : si le troisième étage échoue au bout de
  deux heures, il n'y a pas de point de reprise ;
- atteindre un état cible : il exécute des actions sans vérifier que le
  résultat est celui qu'on voulait, et le relancer peut avoir des effets de
  bord ;
- coordonner plusieurs flux dépendants : un tube relie une sortie à une
  entrée, pas quatre sorties à trois entrées ;
- réagir à un événement.

Les unités `systemd`, Ansible, Terraform, les ordonnanceurs et les files de
messages répondent à ces besoins avec d'autres modèles : déclaratif,
idempotent, fondé sur l'état. Un déploiement de 1998 était souvent un script
shell de trois mille lignes ; en 2026, c'est un fichier YAML ou un programme
Python.

Ces modèles cohabitent avec le shell plutôt qu'ils ne le remplacent. Une
unité `systemd` lance très souvent un script ; une tâche Ansible exécute des
commandes et renvoie leur sortie ; `systemctl` et `journalctl` s'utilisent
dans un pipeline comme n'importe quel filtre.

### Brancher ces outils sur le tube

Les outils qui se sont imposés dans ces domaines acceptent du texte en entrée
et en écrivent en sortie, ce qui suffit pour qu'ils se combinent avec le
reste :

```bash
# DuckDB lit un CSV sur stdin et écrit du CSV sur stdout
duckdb -c "COPY (SELECT ville, avg(salaire) FROM read_csv('/dev/stdin')
           GROUP BY ville) TO '/dev/stdout' (FORMAT csv)" < employes.csv \
  | column -t -s,

# ffprobe écrit du JSON : la durée totale d'une bibliothèque en heures
find . -name '*.mp3' -print0 \
  | xargs -0 -P8 -I{} ffprobe -v quiet -print_format json -show_format {} \
  | jq -s 'map(.format.duration|tonumber) | add / 3600'
```

Le journal de `systemd` va plus loin dans la même direction. Il n'est plus
stocké en texte : c'est un fichier binaire, qui commence par la signature
`LPKSHHRH` et dont les champs volumineux sont comprimés. `less` n'en tire
rien d'utile. Il suffit pourtant d'un programme, `journalctl`, pour le
retraduire en texte, et les outils habituels reprennent la main :

```bash
# les adresses qui échouent le plus souvent à se connecter par ssh
journalctl -u sshd --since today \
  | grep 'Failed password' \
  | awk '{print $(NF-3)}' | sort | uniq -c | sort -rn | head

# la même source en JSON, une entrée par ligne, pour jq
journalctl -u sshd --since today -o json \
  | jq -r 'select(.MESSAGE | test("^Failed password"))
           | [._PID, .MESSAGE] | @tsv'
```

Le format de stockage a changé ; la convention entre les programmes est
restée la même. C'est ce qui a permis à un moteur colonnaire, à un analyseur
multimédia et à un journal binaire d'arriver sans que rien d'autre change :
le texte sert de format d'échange entre les programmes, chacun gardant à
l'intérieur la représentation qui lui convient.

---

## 13.2 Le poids de l'existant

Les outils Unix ont cinquante ans, et leur longévité tient à deux causes.

La première est leur conception : une interface qui ne promet presque rien
casse rarement. La seconde est le coût de leur remplacement. Des millions de
scripts dépendent du comportement exact de `sort` et de `grep`. Ce parc
empêche de modifier ces outils, et oblige tout remplaçant à être d'abord
compatible, donc à reprendre les défauts qu'il voulait corriger. Le clavier
QWERTY en est l'exemple classique : conçu pour des machines à écrire
mécaniques, il a survécu à la contrainte qui l'avait fait naître.

Ce poids laisse des cicatrices visibles. Le comportement de `cut` face aux
séparateurs répétés est une erreur de conception jamais corrigée, parce que
la corriger casserait des scripts. L'absence de `pipefail` par défaut en est
une autre. La grille du terminal aussi : conçue pour l'alphabet latin, elle
n'affiche toujours pas correctement le devanagari ou l'arabe, et la changer
romprait la compatibilité avec des décennies de programmes (voir la section
*Les contraintes et ce qu'elles donnent*).

Il a aussi une conséquence pratique pour qui apprend ces outils : ils ne
disparaîtront pas. Un script écrit avec `sort`, `awk` et `sed` en 1995
fonctionne encore, et celui qu'on écrit aujourd'hui fonctionnera dans vingt
ans. Peu de compétences techniques gardent leur valeur aussi longtemps.

---

## 13.3 L'arrivée de JSON

Pendant quarante ans, chaque programme a inventé son format de sortie, et
chaque utilisateur a écrit son propre analyseur à coups d'expressions
régulières. L'apparition de `--format json`, d'`ip -j` ou de `journalctl -o
json` corrige tardivement un défaut connu depuis le début.

Elle montre aussi que l'environnement peut encore évoluer. Le tube n'a pas
changé ; `jq`, écrit en 2012, et Miller se sont ajoutés aux extrémités, et des
outils anciens ont reçu une option de plus. Le modèle était insuffisant, mais
assez ouvert pour être complété sans être remplacé.

---

## 13.4 Les agents logiciels en ligne de commande

Depuis 2024, des modèles de langage pilotent des machines, et ils le font
surtout par la ligne de commande. Personne ne l'avait prévu, et la nostalgie
n'y joue aucun rôle.

### Trois opérations de base

Dans toutes les implémentations actuelles, un agent logiciel qui travaille sur
une machine dispose des trois mêmes capacités :

1. lire un fichier ;
2. écrire un fichier ;
3. lancer une commande, et lire ce qu'elle écrit.

C'est le contrat du filtre décrit dans la section *Le texte comme interface
commune*. La troisième capacité correspond littéralement à un `fork`, un
`exec` et la lecture de deux descripteurs.

Le protocole qui normalise l'accès d'un modèle à des outils extérieurs, le
Model Context Protocol, transporte du JSON sur l'entrée et la sortie standard,
ou sur une socket. Son transport local par défaut est **un processus enfant
qui communique par des tubes** : le mécanisme décrit dans la première partie.

### Pourquoi le shell plutôt qu'une API objet

**La documentation existe, et elle fait partie des données d'entraînement.**
Un modèle a lu les pages de manuel, quarante ans de questions-réponses et des
millions de scripts. Il connaît `awk` et `sed` mieux que n'importe quelle
bibliothèque publiée en 2023.

**Le résultat est lisible.** Une commande renvoie du texte, et ce texte
contient à la fois le résultat et son explication. Quand `rm: cannot remove
'x': Permission denied` s'affiche, le diagnostic est dans la réponse ; un code
d'erreur numérique renvoyé par une API oblige à consulter une table.

**La composition se fait à l'exécution.** Un agent peut écrire un pipeline
qu'aucun auteur d'outil n'avait prévu, sans compiler ni redémarrer quoi que ce
soit.

**L'état peut être inspecté et restauré.** Les fichiers sont là, `git diff`
montre ce qui a changé, et un commit permet de revenir en arrière.

### Un écosystème renforcé par les modèles

Les modèles sont entraînés sur ce qui existe déjà. Ils sont donc à l'aise
avec `sed`, `awk` et `make`, et moins avec un outil sorti l'an dernier. Comme
une part croissante du code est écrite avec leur aide, le code produit
ressemble au code existant, et l'usage de l'IA renforce l'écosystème texte.
Comme pour le poids de l'existant, cela plaide pour la pérennité de ces
outils, pas pour leur qualité.

Le revers est un renouvellement plus lent : `nushell` a de bonnes idées, mais
un modèle écrira du `bash` par défaut. Un outil nouveau n'a qu'un moyen de
compenser : être très bien documenté, en texte et publiquement.

---

## 13.5 Vérifier plutôt que mémoriser

### Ce qui a perdu de sa valeur

Il y a trois ans, savoir par cœur que `sed -n '1!G;h;$p'` inverse les lignes
d'un fichier était un atout professionnel. N'importe quel modèle écrit
aujourd'hui cette commande à la demande, comme l'option de `find` qu'on
cherchait dans la page de manuel ou le `--queryformat` de `rpm`.

### Ce qui a pris de la valeur

Savoir juger qu'une commande est **juste** a pris beaucoup de valeur. Le
modèle écrit la commande en deux secondes, mais c'est l'utilisateur qui la
lance sur ses données. Les connaissances utiles sont celles qui permettent de
repérer une erreur à la lecture, et elles tiennent en une page.

| Piège | Le signe à repérer | La vérification |
|---|---|---|
| Tri numérique | `sort` sans `-n` sur des nombres | `printf '9\n10\n' \| sort` |
| Tri sur une clé | `-k2` au lieu de `-k2,2` | essayer sur trois lignes |
| Ordre de tri | tri censé être stable sans `LC_ALL=C` | `locale` puis réessayer |
| Séparateurs | `cut -d' '` sur une sortie alignée | `cat -A` sur l'entrée |
| Majuscules accentuées | `tr a-z A-Z` sur du français | `echo café \| tr a-z A-Z` |
| Comptage | `wc -c` quand on voulait `-m` | `printf 'café' \| wc -c -m` |
| Dernière ligne | `wc -l` sur un fichier sans `\n` final | `printf 'a\nb' \| wc -l` |
| Doublons | `uniq` sans `sort` avant | vérifier l'ordre d'entrée |
| Échecs masqués | pipeline sans `set -o pipefail` | `false \| true; echo $?` |
| Écrasement | `cmd f > f` | utiliser `-o` ou un fichier temporaire |
| Édition en place | `sed -i` sans `.bak` | essayer sans `-i` d'abord |
| Noms de fichiers | `for f in $(ls)` | tester avec un nom à espace |
| Formats structurés | `grep` ou `cut` sur du JSON ou du CSV | utiliser `jq` ou `mlr` |
| Quantificateur gourmand | `.*` là où il faut `[^>]*` | tester sur deux balises |
| Dialecte | `\d` ou `\w` passés à `grep` sans `-P` | `grep -P` ou classe POSIX |

Aucune de ces quinze lignes n'est nouvelle : on les trouve toutes dans les
chapitres sur le traitement du texte. Elles ne servent plus à écrire la
commande, mais à décider si on la lance.

### Ce que le modèle ne peut pas savoir

Certaines erreurs tiennent à l'état d'une machine particulière, pas à la
connaissance générale. Sauf si on le lui fait vérifier, un modèle ne sait
pas :

- quelle implémentation est installée (GNU, BSD ou busybox) : `sed -i` n'a
  pas la même syntaxe sur macOS ;
- quelles locales existent : `LC_ALL=fr_FR.UTF-8` échoue sans message si la
  locale n'est pas générée, et le tri redevient celui de `C` ;
- quelle version de l'outil répond : `gensub` n'existe pas dans `mawk`, et
  `grep -P` peut manquer ;
- si le `grep` du `PATH` est bien GNU grep : sur la machine où ce livre a été
  rédigé, c'est `ugrep` qui porte ce nom, ce qui a faussé une première série
  de vérifications ;
- ce que contiennent réellement les données, et si le fichier est en UTF-8, en
  Latin-1 ou un mélange des deux.

D'où une règle de travail : **faire vérifier l'environnement avant de faire
écrire la commande.**

```bash
sed --version | head -1
awk --version 2>/dev/null | head -1 || awk -W version 2>&1 | head -1
grep --version | head -1
command -v grep
locale -a | grep -i 'fr_FR' || echo 'pas de locale fr_FR'
file -i donnees.csv
```

---

## 13.6 La traçabilité

Quand une machine agit à notre place, il faut pouvoir dire ensuite ce qu'elle
a fait. Un agent qui travaille avec des commandes et des fichiers laisse
l'historique de ce qu'il a lancé, la sortie de chaque commande, le contenu de
chaque fichier avant et après, et un `git diff` complet. `less`, `diff` et
`git log` suffisent pour les relire.

```bash
# avant de laisser un agent travailler
git status --short              # partir d'un état propre
git stash list                  # savoir ce qui dort

# pendant
tee -a /tmp/trace.log           # garder la trace d'un étage douteux

# après
git diff --stat                 # l'ampleur
git diff                        # le détail, ligne par ligne
git diff --word-diff            # pour un texte rédigé
```

Un agent qui agirait en **cliquant** dans une interface graphique ne
laisserait qu'une suite de coordonnées et de captures d'écran. Un agent qui
agirait par **appels d'API** laisserait des requêtes dont on ne vérifie
l'effet que par d'autres requêtes, sur un service dont on ne maîtrise pas
l'état. Un agent qui agit par **commandes et fichiers** laisse un résultat
qu'on peut lire et comparer, sur un support dont on possède une copie.

Il en découle une façon de travailler :

- partir d'un dépôt propre, pour que `git diff` montre tout ce qui a changé ;
- préférer les commandes idempotentes, qu'on peut relancer sans dégât ;
- demander une simulation quand l'outil le permet : `--dry-run`, `-n`, ou la
  commande sans `-i` ;
- refuser `sed -i` sans `.bak`, et toute opération irréversible non
  confirmée ;
- lire le diff avant de valider ;
- confirmer soi-même les actions destructrices : un agent peut proposer un
  `rm -rf`, c'est l'humain qui décide.

Rien de cela n'a été inventé pour l'IA : c'était déjà la bonne manière de
travailler. C'est maintenant la condition pour déléguer sans perdre le fil.

---

## 13.7 Ce que l'IA n'apporte pas

**Un modèle se trompe avec assurance.** Il invente des options, produit une
expression régulière presque juste, confond la syntaxe de GNU sed et celle de
BSD. Ses erreurs ont exactement la forme des bonnes réponses.

**La responsabilité ne se délègue pas.** Un `rm -rf` lancé sur une suggestion
reste un `rm -rf` lancé par la personne qui a appuyé sur Entrée.

**Disposer d'un outil ne dispense pas de comprendre.** Un pipeline obtenu sans
comprendre ce qu'il fait devient un problème le jour où il donne un résultat
faux sans message d'erreur : personne ne saura où chercher.

**Ce livre est concerné.** Il a été rédigé avec l'aide d'un modèle de
langage, à partir de notes et de discussions. Les exemples marqués comme
vérifiés ont été exécutés ; les autres sont signalés comme documentés et non
testés dans la note de production de chaque chapitre.

---

## 13.8 Une expertise qui se déplace

On attendait d'un utilisateur expérimenté de la ligne de commande qu'il
connaisse les options par cœur. On attend aujourd'hui de lui qu'il sache lire
une commande qu'il n'a pas écrite, qu'il connaisse la machine sur laquelle
elle va tourner, et qu'il relise ce qui a changé après coup.

Ces trois savoirs sont ceux des chapitres précédents : ce que le shell fait
d'une ligne avant de l'exécuter, pourquoi `sort` trie `10` avant `9`, ce que
vaut le code de retour d'un pipeline, comment un terminal interprète les
octets qu'on lui envoie. Les agents ne les ont pas rendus inutiles. Ils ont
changé le moment où l'on s'en sert : avant d'appuyer sur Entrée, plutôt qu'en
tapant la commande.

Les outils changent aussi. Ceux qu'un agent utilise bien sont ceux qu'on
utilisait déjà bien dans un script : sortie structurée sur demande, codes de
retour fiables, messages d'erreur explicites, mode simulation. Le chapitre
*Concevoir des outils pour l'environnement texte* rassemble ces conventions
pour qui en écrit.

---

## Pour aller plus loin

**Sur les limites du modèle texte.** *The Unix-Haters Handbook*, de Garfinkel,
Weise et Strassmann (1994), disponible librement en PDF : une critique
argumentée sous des dehors humoristiques. Les archives des listes de diffusion
POSIX, pour le détail des défauts jamais corrigés et des raisons de les
garder.

**Sur les moteurs analytiques.** La documentation de DuckDB
(`duckdb.org/docs`), qui explique bien le modèle colonnaire ; la
spécification Parquet pour le format ; et `hyperfine` pour mesurer soi-même.

**Sur l'automatisation déclarative.** La documentation d'Ansible et celle des
unités `systemd`, pour voir ce que le modèle du flux ne couvrait pas.

**Sur le journal de `systemd`.** La page `journalctl(1)`, pour les formats de
sortie (`-o short`, `-o json`, `-o cat`), et la description du format de
fichier dans la documentation de `systemd` (*Journal File Format*).

**Sur les agents et les outils.** La spécification du Model Context Protocol,
sur `modelcontextprotocol.io`, pour le transport par tubes et le format des
messages. Les journaux de session d'un agent de développement, qui montrent
ce que l'environnement texte permet réellement, et qui sont eux aussi du
texte.

**Sur le verrouillage technologique.** Les travaux de Paul David et de Brian
Arthur sur les standards et les rendements croissants d'adoption ; la
disposition QWERTY pour l'exemple classique.

---

## Note de production

Ce chapitre est un brouillon. Il a été restructuré le 5 décembre 2026 :
l'ancien cadre des « trois affirmations réfutables » a été retiré ; la
fragilité des pipelines est passée dans le chapitre *Redirections et tubes*
(section *La fragilité des pipelines*) ; la limite du pilotage du bureau dans
le chapitre *Piloter le système* (section *Ce que le bureau n'expose pas*) ;
la liste des propriétés attendues des outils dans le chapitre *Concevoir des
outils pour l'environnement texte*. L'exemple `journalctl` est nouveau.

**Exécutés et vérifiés** sur la machine de rédaction : les commandes de
vérification d'environnement de la section *Vérifier plutôt que mémoriser*,
l'exemple `find`, `xargs`, `jq` de la section *Brancher ces outils sur le
tube*, et les commandes `git` de la section *La traçabilité*.

**Donnés d'après la documentation**, non exécutés : l'exemple DuckDB,
l'exemple `journalctl` (le conteneur de rédaction n'a ni `systemd` ni
`sshd`), et les commandes ImageMagick, `ffmpeg` et `exiftool` ; aucun de ces
outils n'est installé dans le conteneur de rédaction.

**Points à vérifier** avant publication :

- l'exemple `journalctl` sur une machine réelle : le nom de l'unité (`sshd`
  sous Fedora, `ssh` sous Debian), la position de l'adresse dans le message
  (`$(NF-3)`), et la signature `LPKSHHRH` en tête du fichier
  (`head -c 8 /var/log/journal/*/system.journal`, avec les droits du groupe
  `systemd-journal`) ;
- l'état et le numéro de version de la spécification du Model Context
  Protocol, et la formulation exacte de son transport local ; le modèle qui a
  aidé à la rédaction a des connaissances arrêtées à mai 2026 ;
- la syntaxe `read_csv('/dev/stdin')` de DuckDB, et le comportement de
  `COPY … TO '/dev/stdout'` dans la version courante ;
- la disponibilité du *Unix-Haters Handbook* en PDF libre, et l'URL ;
- les références aux travaux de Paul David et Brian Arthur, à citer
  correctement ou à retirer.

**Décision de rédaction à confirmer avec l'auteur :** la section *Ce que l'IA
n'apporte pas* révèle l'usage d'un modèle de langage dans la rédaction du
livre. C'est cohérent avec le propos du chapitre, mais c'est une décision
éditoriale qui lui appartient.

**Illustrations à produire :**

1. le coût de l'analyse répétée : le même jeu de données traversant un
   pipeline de texte et un moteur colonnaire, avec les volumes lus à chaque
   étage ;
2. le journal de `systemd` : fichier binaire, `journalctl`, puis les filtres
   habituels ;
3. les trois façons d'agir d'un agent comparées sur la traçabilité : clics,
   appels d'API, commandes et fichiers ; ce que chacune laisse derrière elle.
