# Chapitre 12 — L'environnement texte aujourd'hui

> Brouillon de rédaction. Ce fichier est la source de travail du chapitre ;
> la conversion vers `index.mom` (groff `-mom`) viendra ensuite.

Les quatre premières parties décrivent un environnement : un shell qui
enchaîne des commandes sans savoir ce qu'elles font, des outils qui échangent
des octets sans se connaître, un terminal fait de couches interchangeables, un
système de composition de 1973 qui produit encore des livres. Cet
environnement fonctionne aujourd'hui à côté d'outils qui suivent une autre
logique, et des modèles de langage le pilotent par la ligne de commande.

---

## 12.1 Les limites des outils textuels

Certains travaux se font mal avec des filtres de texte. Les outils qui s'en
chargent ne remplacent pas pour autant le tube : la plupart s'y branchent.

### Les gros volumes de données

`awk` traite un enregistrement à la fois : il lit une ligne, l'analyse, puis
l'oublie. Il peut ainsi lire un fichier plus grand que la mémoire, mais il
ralentit quand le volume grandit.

D'abord, l'analyse est refaite à chaque lecture : un fichier CSV de cent gigaoctets
lu par dix pipelines est analysé dix fois. Un format colonnaire typé, comme
Parquet ou ORC, est analysé une fois, à l'écriture.

Ensuite, les colonnes inutiles sont lues quand même. Pour extraire le troisième
champ, un pipeline lit chaque ligne en entier. Un format colonnaire ne lit que
la colonne demandée : sur une table de quarante colonnes dont on utilise
trois, les entrées-sorties sont divisées par dix.

Enfin, `awk` traite une valeur à la fois et convertit
sans cesse du texte en nombre, puis le nombre en texte. Un moteur vectorisé
(DuckDB, ClickHouse, Polars) traite des blocs de quelques milliers de valeurs
déjà typées, sur plusieurs cœurs.

![Le coût de l'analyse répétée : trois lectures d'un CSV, une requête sur un fichier colonnaire](assets/analyse-repetee.png)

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
décider et appliquer :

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

![Le journal de `systemd` : un fichier binaire, un traducteur, les filtres habituels](assets/journal-systemd.png)

Le format de stockage a changé, pas la convention entre les programmes : le
texte sert de format d'échange, et chaque programme garde à l'intérieur la
représentation qui lui convient.

---

## 12.2 Le poids de l'existant

Les outils Unix ont cinquante ans. Ils durent d'abord parce qu'une
interface qui ne promet presque rien casse rarement, ensuite parce qu'ils
coûtent cher à remplacer. Des millions de scripts dépendent du comportement
exact de `sort` et de `grep` : on ne peut plus modifier ces outils, et un
remplaçant doit d'abord être compatible, donc reprendre les défauts qu'il
voulait corriger. Les réécritures récentes de ces outils se donnent d'ailleurs
pour premier objectif de passer la suite de tests des outils GNU, défauts
compris.

Les failles de conception apparues avec le temps restent pour la même
raison. Le comportement de `cut` face aux séparateurs répétés en est
une : le modifier casserait des scripts. L'absence de `pipefail` par défaut en
est une autre, comme la grille du terminal, conçue pour l'alphabet latin
(voir la section *Les contraintes et ce qu'elles donnent*).

La conséquence pratique, pour qui apprend ces outils, est qu'ils ne
disparaîtront pas : un script écrit avec `sort`, `awk` et `sed` en 1995
fonctionne encore.

---

## 12.3 Au-delà de Linux

Pendant longtemps, cet environnement a semblé réservé aux Unix et à leurs
utilisateurs. Depuis une dizaine d'années, il s'est installé sur les autres
systèmes, et le mouvement est venu de leurs éditeurs eux-mêmes.

macOS est un Unix : son terminal lance un shell (zsh par défaut, bash
auparavant), et les commandes des chapitres précédents y sont présentes, dans
leurs versions BSD. Les différences d'options entre GNU et BSD, signalées pour
`sed -i` ou `date`, sont le principal obstacle à un script qui doit tourner
sur les deux.

Windows a fait un chemin plus long. En 2016, Microsoft a ajouté à Windows 10
un sous-système capable d'exécuter des programmes Linux sans les recompiler,
le *Windows Subsystem for Linux* (WSL). Sa deuxième version fait tourner un
vrai noyau Linux dans une machine virtuelle légère, intégrée au système :
on y installe une distribution, on y ouvre bash, et `grep`, `awk`, `make` ou
`groff` s'y comportent comme ailleurs, sur les fichiers de Windows comme sur
ceux de Linux. Dans le même temps, Windows a reçu `curl`, `tar` et un client
OpenSSH en ligne de commande, la pseudo-console décrite dans la section
*Windows adopte le pseudo-terminal*, et un nouveau terminal qui comprend les
séquences du VT100. Le mouvement inverse existe aussi : PowerShell est devenu
libre et tourne sous Linux et macOS.

Les conteneurs ont achevé cette diffusion. Une image de conteneur contient
presque toujours un shell et les commandes de base, si bien qu'un `Containerfile`
s'écrit de la même façon quel que soit le système qui le construit (voir la
section *Conteneurs : isoler sans virtualiser*). Les serveurs d'intégration
continue exécutent leurs étapes dans un shell, et les agents logiciels
décrits plus loin travaillent souvent dans un conteneur de ce genre.

L'environnement texte n'a donc pas reculé devant les systèmes graphiques : il
s'y est ajouté. Un développeur peut aujourd'hui retrouver les mêmes commandes,
les mêmes tubes et le même terminal sur presque toutes les machines qu'il
utilise.

---

## 12.4 Texte ou objets typés : bash et PowerShell

Les objets typés, comme ceux de PowerShell, transportent plus d'information
qu'un flux de texte, mais le texte a d'autres avantages.

### Ce que coûte le texte

Reprenons un pipeline du chapitre *Le texte, les filtres et les motifs* :

```bash
awk '{print $1}' access.log | sort | uniq -c | sort -rn | head -10
```

Combien de fois ces données sont-elles analysées ? `awk` découpe chaque ligne
en champs, puis produit du texte. `sort` relit ce texte et le découpe à
nouveau pour comparer. `uniq -c` le relit. `sort -rn` le relit et le convertit
en nombres. `head` le relit. Cinq analyses, pour des données qui n'ont pas
changé de nature.

Le temps perdu n'est pas le seul problème. Les types sont perdus à chaque
étage : `sort` ne sait pas que la troisième colonne est un nombre, il faut le
lui dire avec `-n`, et le `10` placé avant `9` de la section *Trier : `sort`*
vient de là. La structure n'est qu'une convention : « le champ 11 est
l'adresse IP » reste vrai jusqu'au jour où le format du journal change, et
rien ne vérifie cette hypothèse. Le séparateur peut apparaître dans les
données, et l'encodage n'est pas dans le flux : un fichier n'indique pas s'il
est en UTF-8 ou en Latin-1. La section *La fragilité des pipelines* décrit ces
faiblesses avec des exemples.

### Ce qu'apporte PowerShell

Windows PowerShell, sorti en 2006, a pris le problème à l'inverse : son
pipeline transporte des **objets .NET**, et non du texte.

```powershell
Get-Process | Where-Object { $_.CPU -gt 100 } | Sort-Object WorkingSet -Descending
```

Il n'y a ici aucune analyse de texte. `CPU` est un nombre, `WorkingSet` se
trie numériquement sans qu'on le demande, et le nom du champ ne dépend pas de
sa position à l'affichage. Les avantages sont concrets :

1. **pas de réanalyse** : les données traversent le pipeline sous leur forme
   native ;
2. **les types sont préservés** : un entier reste un entier, une date reste une
   date, donc le tri et la comparaison sont corrects par défaut ;
3. **les champs ont des noms** : `$_.CPU` ne se décale pas si l'affichage
   change, là où `$11` se décale ;
4. **l'interface est découvrable** : `Get-Member` énumère les propriétés d'un
   objet, ce qui remplace la lecture d'une page de manuel pour savoir que
   l'adresse est en colonne 11.

Ce dernier point est sans doute le plus important, et le moins souvent cité.
Sous Unix, pour savoir quel champ contient quoi, il faut lire la documentation
de la commande, ou plus souvent regarder sa sortie et compter les colonnes. Un
objet typé se décrit lui-même.

### Ce qu'apporte le texte

Les avantages du texte sont d'une autre nature : ils se voient moins sur un
exemple que sur la durée.

Pour s'intégrer pleinement à un pipeline PowerShell, un outil doit produire
des objets .NET, donc être écrit pour cet environnement. Pour entrer dans un
pipeline Unix, il suffit d'écrire sur la sortie standard. C'est pourquoi
`jq`, écrit en 2012, se branche derrière `curl`, publié sous ce nom en 1998,
sans que l'un ou l'autre ait été modifié. N'importe quel langage convient : un
programme de dix lignes en Python, en Rust, en Go ou en bash qui lit l'entrée
standard et écrit sur la sortie standard s'insère dans un pipeline comme
n'importe quelle commande, sans SDK ni enregistrement.

La compatibilité se compte aussi en décennies. Un script `awk` de 1985
fonctionne aujourd'hui. Le format `diff` unifié de 1990 est celui de `git`.
`grep` accepte les mêmes options qu'il y a quarante ans. Comme il n'y a pas
d'interface typée à faire évoluer, il n'y a rien à casser. Un format d'objets
a des versions, et les versions ont des incompatibilités.

Le débogage, enfin, reste simple : on peut toujours insérer
`| tee /tmp/etape3 |` au milieu d'un pipeline et regarder ce qui passe avec un
éditeur de texte. Un pipeline d'objets demande un outil d'inspection.

### Les deux approches

Aucune des deux approches n'a raison contre l'autre : chacune privilégie une
propriété au détriment d'une autre.

![Pipeline de texte et pipeline d'objets](assets/texte-objets.png)

| | Pipeline de texte | Pipeline d'objets |
|---|---|---|
| Entrée d'un nouvel outil | gratuite | demande d'implémenter l'interface |
| Analyse | répétée à chaque étage | faite une fois |
| Types | perdus, à redéclarer | conservés |
| Noms de champs | positionnels, fragiles | nommés, stables |
| Découvrabilité | documentation à lire | introspection |
| Compatibilité dans le temps | des décennies | liée à une plateforme |
| Débogage | lecture directe | outil dédié |

Pendant quarante ans, chaque programme a inventé son format de sortie, et
chaque utilisateur a écrit son propre analyseur à coups d'expressions
régulières. Des options comme `--format json`, `ip -j` ou `journalctl -o
json` sont venues tard corriger ce défaut, connu depuis le début.

Le tube n'a pas changé : `jq` et Miller se sont ajoutés aux
extrémités, et des outils anciens ont reçu une option de plus. On a pu
compléter le modèle sans le remplacer. La section *Lire les formats
structurés* donne des exemples de ces outils.

---

## 12.5 Les agents logiciels en ligne de commande

Depuis 2024, des modèles de langage pilotent des machines, et ils le font
surtout par la ligne de commande.

### Lire, écrire, lancer une commande

Un agent logiciel qui travaille sur une machine dispose, dans toutes les
implémentations actuelles, des trois mêmes capacités :

1. lire un fichier ;
2. écrire un fichier ;
3. lancer une commande, et lire ce qu'elle écrit.

C'est la convention du filtre décrite dans la section *Le texte comme
interface commune*. La troisième capacité correspond littéralement à un
`fork`, un `exec` et la lecture de deux descripteurs.

Le protocole qui normalise l'accès d'un modèle à des outils extérieurs, le
Model Context Protocol, transporte du JSON sur l'entrée et la sortie standard,
ou sur une socket. Son transport local par défaut est **un processus enfant
qui communique par des tubes**, le mécanisme décrit dans la première partie.

### Pourquoi le shell plutôt qu'une API objet

Un modèle a lu les pages de manuel, quarante ans de questions-réponses et des
millions de scripts : il connaît `awk` et `sed` mieux que n'importe quelle
bibliothèque publiée en 2023. Ce que renvoie une commande est en outre
lisible, et contient à la fois le résultat et son explication. Quand `rm: cannot remove
'x': Permission denied` s'affiche, le diagnostic est dans la réponse ; un code
d'erreur numérique renvoyé par une API oblige à consulter une table.

Un agent peut aussi écrire un pipeline qu'aucun auteur d'outil n'avait prévu,
sans compiler ni redémarrer quoi que ce soit. Enfin, l'état de la machine se
lit et se restaure : les fichiers sont là, `git diff` montre ce qui a changé,
et un commit permet de revenir en arrière.

### Un utilisateur sans terminal

Un agent ne tape pas ses commandes dans un émulateur. Selon le programme qui
les exécute pour lui, elles tournent soit sans terminal du tout, avec des
tubes pour entrée et sortie standard, soit dans un pseudo-terminal ouvert pour
l'occasion. Dans les deux cas, le shell n'est pas interactif : il ne lit pas
`~/.bashrc`, et les alias qu'on y a définis n'existent pas pour l'agent (voir
la section *Interactif ou non interactif*). Les mécanismes décrits dans la
partie *Le terminal* expliquent alors la plupart des surprises.

Sans terminal, `isatty()` répond non, et les commandes qui suivent les
conventions de la section *Choisir la sortie d'après sa destination* passent
d'elles-mêmes en sortie brute, sans couleur ni colonnes : c'est ce qu'un
programme sait lire. En revanche, une commande qui doit demander un mot de
passe le cherche sur `/dev/tty`, comme `fzf` dans la section *Dialoguer sans
quitter le tube*, et ne le trouve pas : `sudo` répond qu'il lui faut un
terminal, `git` qu'il ne peut pas lire le nom d'utilisateur.

Avec un pseudo-terminal, c'est l'inverse : `git log` ou `systemctl status`
croient parler à une personne et lancent `less`, qui attend une touche que
personne ne tapera. D'où les options `--no-pager`, ou la variable
`PAGER=cat`, qu'on voit souvent dans les commandes d'un agent.

Comprendre pourquoi un agent reste bloqué sur `git log`, ou pourquoi une
commande se comporte autrement dans sa session que dans un terminal, demande
donc de savoir ce qu'est un terminal de contrôle et à quoi sert `isatty`.

### Un écosystème renforcé par les modèles

Les modèles sont entraînés sur ce qui existe déjà. Ils sont donc à l'aise
avec `sed`, `awk` et `make`, et moins avec un outil sorti l'an dernier. Une part
croissante du code est écrite avec leur aide et ressemble donc au code
existant, ce qui renforce l'écosystème texte. Comme le poids de l'existant,
cela assure la durée de ces outils, pas leur qualité.

Le revers est un renouvellement plus lent : `nushell` a de bonnes idées, mais
un modèle écrira du `bash` par défaut. Un outil nouveau n'a qu'un moyen de
compenser : être très bien documenté, en texte et publiquement.

### Des outils anciens redevenus abordables

Le même effet joue dans l'autre sens. Un outil ancien a derrière lui des
décennies de documentation, que les modèles ont lue, et ils peuvent s'en
servir à la place de quelqu'un qui n'a pas le temps de l'apprendre. groff est
dans ce cas : son langage de macros est austère, ses messages d'erreur
laconiques, et peu de gens prennent aujourd'hui le temps de l'étudier pour
mettre en page un document.

La composition de ce livre en est un exemple. Le texte est écrit en Markdown,
avec vim, dans un terminal. Une suite de programmes le transforme ensuite en
PDF : un script Perl d'environ mille lignes, `md2mom.pl`, traduit le Markdown en
macros `-mom`, `pic` dessine les figures, `tbl` compose les tableaux et groff
met en page (voir la section *Tout piloter depuis la ligne de commande*).
Les choix typographiques ont été faits à l'œil, en regardant les pages
composées : paragraphes sans retrait séparés d'une demi-ligne, titres de
chapitre soulignés, code en DejaVu Sans Mono de 8 points, tableaux courts qui
ne se coupent pas d'une page à l'autre. Un modèle de langage a écrit les
macros et le script qui les appliquent, et a trouvé les pièges en lisant le
journal de groff : `tbl` qui rétablit les réglages de césure sans unité, `-mom`
qui ignore un espacement demandé en haut de page. Chaque réglage a pris
quelques minutes, là où quelqu'un qui découvre `-mom` aurait passé des heures
dans sa documentation.

On retrouve le partage décrit dans la section *Le travail visuel* : l'humain
décide en regardant le résultat, le programme applique. Ici, le programme
lui-même est écrit par le modèle.

Le résultat ne demande que groff, présent sur la plupart des systèmes, et
Perl. Il n'a fallu ni installer TeX Live et ses quelque sept gigaoctets (voir
la section *groff et TeX*), ni apprendre le langage d'un outil récent comme
Typst. Le serveur d'intégration continue qui compose le PDF à chaque
modification installe groff, fontforge, deux paquets de polices et quelques
utilitaires en ligne de commande, comme `pdftotext`.

Le modèle ne dispense pas de connaître l'outil. Pour comprendre pourquoi un
titre reste seul en bas de page, et juger la correction proposée, il faut
savoir ce que sont une trappe et une diversion (voir l'annexe *Les
mécanismes internes de groff*).

---

## 12.6 Vérifier plutôt que mémoriser

### Ce qui a perdu de sa valeur

En 2022, savoir par cœur que `sed -n '1!G;h;$p'` inverse les lignes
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
chapitres sur le traitement du texte. Elles servent désormais surtout à
décider si l'on lance la commande.

### Ce que le modèle ne peut pas savoir

Certaines erreurs tiennent à l'état d'une machine particulière, pas à la
connaissance générale. Sauf si on le lui fait vérifier, un modèle ne sait
pas :

- quelle implémentation est installée (GNU, BSD ou busybox) : `sed -i` n'a pas
  la même syntaxe sur macOS ;
- quelles locales existent : `LC_ALL=fr_FR.UTF-8` échoue sans message si la
  locale n'est pas générée, et le tri redevient celui de `C` ;
- quelle version de l'outil répond : `gensub` n'existe pas dans `mawk`, et
  `grep -P` peut manquer ;
- si le `grep` du `PATH` est bien GNU grep : sur certaines machines, c'est
  `ugrep` qui porte ce nom, avec des options et des messages différents ;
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

## 12.7 La traçabilité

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

En **cliquant** dans une interface graphique, un agent ne laisserait
qu'une suite de coordonnées et de captures d'écran. Par **appels d'API**, il
laisserait des requêtes dont on ne vérifie l'effet que par d'autres requêtes,
sur un service dont on ne maîtrise pas l'état. Par **commandes et fichiers**,
il laisse un résultat qu'on peut lire et comparer, sur un support dont on
possède une copie.

![Ce que laissent trois façons d'agir d'un agent](assets/tracabilite-agents.png)

Quand on confie une tâche à un agent, on se donne les moyens de relire son
travail :

- partir d'un dépôt propre, pour que `git diff` montre tout ce qui a changé ;
- préférer les commandes idempotentes, qu'on peut relancer sans dégât ;
- demander une simulation quand l'outil le permet : `--dry-run`, `-n`, ou la
  commande sans `-i` ;
- refuser `sed -i` sans `.bak`, et toute opération irréversible non
  confirmée ;
- lire le diff avant de valider ;
- confirmer soi-même les actions destructrices : un agent peut proposer un
  `rm -rf`, c'est l'humain qui décide.

Ce sont les règles qu'on applique déjà à un script qui tourne sans
surveillance.

---

## 12.8 Une expertise qui se déplace

Un modèle se trompe avec assurance. Il invente une option, écrit une
expression régulière presque juste, confond la syntaxe de GNU sed et celle de
BSD, et ses erreurs ressemblent aux bonnes réponses. Dit ainsi, c'est une
mise en garde générale. La fabrication de ce livre en donne trois exemples
précis, tirés de l'historique de son dépôt. Dans chacun, le modèle a écrit
vite et presque juste, et c'est une relecture humaine qui a trouvé le défaut.

### Un accent grave qui disparaît

À la relecture du PDF du chapitre *Le shell et la session*, une phrase
étrange apparaît dans la section sur la substitution de commande : « La
forme `commande` est l'ancienne syntaxe ». Il manque les deux accents graves
qui entourent le mot, et qui sont justement le sujet de la phrase.

Le défaut ne se voit que sur la page composée. La source Markdown est juste :
pour écrire un accent grave dans du code, on l'entoure de deux accents
graves, ``` `` `commande` `` ```. groff ne signale rien, et le journal reste
vide. Il fallait lire la page et savoir ce qu'elle devait dire.

Une fois le symptôme décrit, le modèle a trouvé la cause en deux minutes.
`md2mom.pl` reconnaissait le code en ligne avec une expression régulière qui
s'arrêtait au premier accent grave rencontré. Le code `` `commande` `` était
donc coupé en morceaux, et les accents graves avalés au passage. La
correction suit la règle de CommonMark : un code se ferme sur le même nombre
d'accents graves qu'à son ouverture. Elle a réparé du même coup deux autres
passages touchés sans que personne l'ait remarqué : le tableau des guillemets
du même chapitre et les marques de `vi` au chapitre *Codes de contrôle et
interfaces texte*.

Le partage du travail est net. Repérer le défaut demandait de savoir lire une
page ; le corriger demandait de connaître le programme, et le modèle l'avait
écrit.

### `TERM` et `xterm-256color`

La section *L'écran, puis le VT100* du chapitre *Du télétype au
pseudo-terminal* disait, dans sa première version, que la variable `TERM`
vaut souvent `xterm-256color`, « un descendant revendiqué du VT100 ». La
phrase est courte, sonne bien, et rapproche deux noms que le lecteur
connaît.

À la relecture, le lien n'avait rien d'évident. Pourquoi un émulateur de terminal récent,
qui tourne sous Wayland, se présenterait-il sous le nom d'un programme de
X Window ? Et en quoi `xterm` descendrait-il du VT100 ? La phrase
supposait ce qu'elle devait expliquer.

Pour répondre à la question, il fallait savoir comment fonctionne terminfo,
décrit au chapitre suivant : `TERM` ne désigne pas le programme qui tourne,
mais la fiche qui décrit les séquences qu'il comprend. `xterm` a imité le
VT100, sa fiche est devenue la référence, et les émulateurs qui parlent la
même langue la reprennent pour que les programmes les reconnaissent. La
phrase actuelle dit cela : le nom de l'émulateur de X Window est resté celui
de la langue que parlent les terminaux.

Le modèle n'avait pas écrit une erreur, mais un raccourci. Seul quelqu'un qui
savait ce qu'il y avait derrière pouvait voir qu'il manquait une étape.

### Le service des brevets

La première version de la section *Généalogie : de RUNOFF à groff 1.23*
racontait les débuts d'Unix ainsi : l'équipe travaillait sur son temps libre,
sur une machine récupérée, et le service des brevets, qui se servait du
système pour rédiger ses dossiers, lui avait donné sa légitimité aux Bell
Labs. L'histoire est connue, plausible, et presque juste.

Il a suffi de demander d'où elle venait pour que
le modèle revienne aux sources, l'article de Dennis Ritchie sur l'évolution
d'Unix et les mémoires de Brian Kernighan, et constate qu'il avait mêlé deux
machines et deux époques. La machine récupérée est le PDP-7 de 1969. Le
service des brevets n'arrive qu'en 1971, sur un PDP-11 que l'équipe a obtenu
en 1970 en proposant un système d'édition et de mise en forme de texte. Le
texte du chapitre suit maintenant cette chronologie, et les deux sources
figurent dans la bibliographie.

Ici, la bonne réponse n'était pas connue d'avance. Il suffisait de savoir
qu'une anecdote doit avoir une source, et de la demander.

### Ce que ces épisodes ont en commun

Dans les trois cas, le modèle a fait gagner du temps. Il a écrit le
convertisseur, trouvé la cause du défaut, reformulé la phrase, retrouvé les
sources. Sans lui, groff et `-mom` auraient demandé des semaines
d'apprentissage avant de produire ce livre (voir la section *Des outils
anciens redevenus abordables*).

Dans les trois cas aussi, l'erreur ne se voyait pas de l'intérieur. Le
journal de groff était vide, la phrase sur `TERM` était lisible, l'anecdote
des brevets était cohérente. Il a fallu quelqu'un pour lire la page
composée, pour savoir ce que recouvre `TERM`, ou pour demander une source.

On attendait d'un utilisateur expérimenté de la ligne de commande qu'il
connaisse les options par cœur. Un modèle les connaît maintenant mieux que
lui. On attend désormais de cet utilisateur qu'il sache lire une commande
qu'il n'a pas écrite, qu'il connaisse la machine sur laquelle elle va
tourner, et qu'il relise ce qui a changé. Ces savoirs sont ceux des chapitres
précédents : ce que le shell fait d'une ligne avant de l'exécuter, pourquoi
`sort` trie `10` avant `9`, ce que vaut le code de retour d'un pipeline,
comment un terminal interprète les octets qu'on lui envoie. Ils servent moins
à taper la commande qu'à décider si on la lance.

Les outils changent aussi. Ceux qu'un agent utilise bien sont ceux qu'on
utilisait déjà bien dans un script : sortie structurée sur demande, codes de
retour fiables, messages d'erreur explicites, mode simulation. Ces conventions
sont rassemblées, pour qui écrit des commandes, dans le chapitre *Concevoir de
nouvelles commandes*.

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

---

## Note de production

Ce chapitre est un brouillon. Il a été restructuré le 5 décembre 2026 :
l'ancien cadre des « trois affirmations réfutables » a été retiré ; la
fragilité des pipelines est passée dans le chapitre *Redirections et tubes*
(section *La fragilité des pipelines*) ; la limite du pilotage du bureau dans
le chapitre *Piloter le système* (section *Ce que le bureau n'expose pas*) ;
la liste des propriétés attendues des outils dans le chapitre *Concevoir de
nouvelles commandes*. L'exemple `journalctl` est nouveau. Le
7 décembre 2026, la section *Des outils anciens redevenus abordables* a été
ajoutée, sur une idée de l'auteur, et le chapitre entier relu avec la
consigne de style v5 (coupes, fin des maximes et des sujets inanimés).

**Exécutés et vérifiés** : les commandes de vérification d'environnement de la
section *Vérifier plutôt que mémoriser*, l'exemple `find`, `xargs`, `jq` de la
section *Brancher ces outils sur le tube*, et les commandes `git` de la
section *La traçabilité*.

**Donnés d'après la documentation**, non exécutés : l'exemple DuckDB,
l'exemple `journalctl`, et les commandes ImageMagick, `ffmpeg` et `exiftool`.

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
- dans la section *Des outils anciens redevenus abordables*, la longueur de
  `md2mom.pl` (1 026 lignes au 11 décembre 2026) et la liste des paquets
  installés par `.github/workflows/livre.yml` ;
- la disponibilité du *Unix-Haters Handbook* en PDF libre, et l'URL ;

**Décision prise (7/12/2026) :** l'usage d'un modèle de langage est indiqué
dans l'avant-propos (*Un livre composé avec groff*), plus dans ce chapitre.

**Illustrations.** Les trois figures du chapitre sont dessinées en `pic` dans
`chapitres/05-evolution/assets/` : `analyse-repetee.pic`, `journal-systemd.pic`
et `tracabilite-agents.pic`, avec un aperçu `.png` pour le brouillon Markdown.
