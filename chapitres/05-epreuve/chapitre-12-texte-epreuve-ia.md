# Chapitre 12 — Le texte à l'épreuve de l'IA

> Brouillon de rédaction. Ce fichier est la source de travail du chapitre ;
> la conversion vers `index.mom` (groff `-mom`) viendra ensuite.

Les quatre parties précédentes ont défendu une position. Le shell ordonnance
des commandes sans savoir ce qu'elles font ; les outils communiquent par des
octets sans se connaître ; le terminal est fait de couches interchangeables ;
un système de composition de 1973 produit encore des livres. Et chaque fois,
la même cause est invoquée : une interface pauvre, publique, sans porte
réservée.

Une thèse qui n'a été défendue que par ses partisans ne vaut pas grand-chose.
Ce chapitre essaie donc de la casser, puis regarde ce qu'il en reste.

Il le fait d'autant plus volontiers que quelque chose a changé récemment.
Depuis que des modèles de langage pilotent des machines, l'environnement texte
est passé d'objet de curiosité historique à infrastructure de travail
quotidienne pour une population qui ne l'avait pas choisi. Ce n'est pas un
détail d'actualité : c'est la première épreuve réellement nouvelle que ces
outils subissent depuis l'arrivée des interfaces graphiques, et elle mérite un
chapitre plutôt qu'une note de bas de page.

---

## 12.1 La thèse, énoncée de façon attaquable

Avant de l'éprouver, il faut la formuler précisément. Jusqu'ici, elle a été
dite de plusieurs manières, et aucune n'était réfutable. Voici les trois
affirmations qu'elle contient réellement.

**Affirmation 1 — composition sans accord préalable.** Deux programmes écrits
à des époques différentes, dans des langages différents, par des gens qui ne
se connaissent pas, peuvent coopérer sans qu'aucun des deux n'ait été modifié,
pourvu que l'un écrive sur sa sortie standard et l'autre lise sur son entrée
standard.

*Ce qui la réfuterait* : montrer que la coopération exige en pratique un
accord sur le format, et que cet accord est aussi contraignant qu'une
interface typée.

**Affirmation 2 — pas de porte réservée.** Tout ce qu'un programme peut faire
sur une machine Linux, un autre programme peut le faire par le même chemin. Il
n'existe pas d'interface privilégiée accessible aux seules applications
graphiques.

*Ce qui la réfuterait* : trouver une fonction du système accessible par une
interface graphique et par aucun autre moyen.

**Affirmation 3 — durabilité.** Les interfaces en question survivent aux
décennies, parce qu'il n'y a pas de type public à faire évoluer, donc rien à
casser.

*Ce qui la réfuterait* : montrer que la survie s'explique mieux par
l'inertie — par le coût de la migration — que par la qualité de l'interface.

Les trois affirmations ne sont pas d'égale solidité. La deuxième est presque
vraie, la première est vraie avec un coût, la troisième est la plus faible des
trois. Les sections qui suivent le montrent.

---

## 12.2 Là où le texte perd

Commençons par les défaites, parce que c'est ce qui manque le plus aux
plaidoyers habituels en faveur d'Unix.

### Les données massives

`awk` traite un enregistrement à la fois. Il lit une ligne, l'analyse,
l'oublie. C'est ce qui le rend capable de traiter un fichier plus grand que la
mémoire, et c'est aussi ce qui le disqualifie dès que le volume devient
sérieux.

Trois raisons, et aucune n'est contournable.

**L'analyse est refaite à chaque passage.** Un fichier CSV de cent gigaoctets
lu dix fois par dix pipelines différents est analysé dix fois. Un format
colonnaire typé — Parquet, ORC — est analysé une fois, à l'écriture.

**Les colonnes inutiles sont lues quand même.** Un pipeline de texte lit
chaque ligne entière pour en extraire le troisième champ. Un format colonnaire
ne lit que la colonne demandée : sur une table de quarante colonnes dont on
utilise trois, c'est un facteur dix sur les entrées-sorties, sans aucune
optimisation.

**Le traitement est scalaire.** `awk` traite une valeur à la fois, en
convertissant du texte vers un nombre et retour. Un moteur vectorisé —
DuckDB, ClickHouse, Polars — traite des blocs de quelques milliers de valeurs
déjà typées, dans des registres SIMD, sur plusieurs cœurs.

L'écart n'est pas de quelques pourcents. Il est d'un ou deux ordres de
grandeur, et il s'aggrave avec le volume. Sur un travail d'analyse sérieux,
l'agrégation par catégorie de la section consacrée à `awk` — celle qui tenait
en une ligne
d'`awk` et dont nous étions si contents — devient :

```sql
SELECT ville, count(*), avg(salaire)
FROM 'employes.parquet'
GROUP BY ville;
```

Et cette requête, sur un fichier que `awk` mettrait un quart d'heure à lire,
répond en quelques secondes.

Il faut dire aussi où est la frontière, parce qu'elle n'est pas là où on la
place d'habitude. En dessous de quelques gigaoctets, `awk` est le bon outil :
il est déjà installé, il ne demande ni schéma, ni import, ni conversion, et il
répond avant qu'on ait fini d'écrire la commande `CREATE TABLE`. Le coût
d'entrée d'un moteur analytique n'est pas nul, et il se paie en entier même
pour une question posée une seule fois.

> **Note.** Les chiffres de cette sous-section sont des ordres de grandeur,
> pas des mesures. Ils dépendent trop du jeu de données, du nombre de
> colonnes, du taux de compression et du matériel pour être cités de seconde
> main. Le lecteur qui veut une mesure doit la faire lui-même, sur ses
> données, avec `hyperfine` — et cette mesure est elle-même un bon exercice de
> pipeline.

### Le travail visuel

La retouche photographique, le montage vidéo, la conception d'une interface,
le dessin : la ligne de commande n'a rien à proposer. Ce n'est pas une
limitation de l'outillage, c'est une limitation de principe. Ces activités
consistent à juger un résultat visuel et à l'ajuster par petites corrections,
et ce cycle demande de voir immédiatement l'effet d'un geste.

La frontière est pourtant plus intéressante qu'il n'y paraît, et elle ne passe
pas entre « image » et « texte ». Elle passe entre **décider** et
**appliquer**.

```bash
# appliquer : la ligne de commande est imbattable
mogrify -resize 1200x -quality 85 -strip *.jpg
ffmpeg -i entree.mkv -ss 00:01:30 -t 45 -c copy extrait.mkv
for f in *.png; do magick "$f" -trim "recadre/$f"; done
exiftool -all= -overwrite_original *.jpg
```

Décider du recadrage d'une photo demande un écran. Appliquer le même
recadrage à quatre mille photos demande une boucle. Aucune interface
graphique n'a jamais bien fait la seconde moitié de ce travail, et c'est
pourquoi `ImageMagick` et `ffmpeg` sont installés sur les postes des gens qui
font du visuel pour vivre.

### L'interactif et le concurrent

Un pipeline est un graphe acyclique de flux, lancé une fois, qui réussit ou
échoue en bloc. Cela convient à une transformation. Cela ne convient pas à ce
qui demande de l'état.

Quatre choses qu'un pipeline ne sait pas faire :

- **reprendre après un échec partiel** : si l'étage trois casse au bout de
  deux heures, il n'y a pas de point de reprise ;
- **converger vers un état désiré** : un pipeline exécute des actions, il ne
  vérifie pas que le résultat est celui voulu, et le relancer n'est pas
  toujours sans effet ;
- **coordonner plusieurs flux dépendants** : un tube relie une sortie à une
  entrée, pas quatre à trois ;
- **réagir à un événement** : un pipeline lit jusqu'à la fin de son entrée,
  puis s'arrête.

C'est pour ces quatre raisons qu'existent les unités `systemd`, Ansible,
Terraform, les ordonnanceurs de tâches et les files de messages. Aucun de ces
outils n'est un pipeline plus long : ce sont des modèles différents —
déclaratif, idempotent, orienté état — parce que le modèle du flux ne couvrait
pas le besoin.

Et il faut reconnaître la migration pour ce qu'elle est : **l'automatisation
sérieuse a quitté le shell**. Un déploiement de 1998 était un script shell de
trois mille lignes. Un déploiement de 2026 est du YAML déclaratif ou un
programme Python. Ce n'est pas une mode : c'est l'aveu que le shell n'avait
ni types, ni tests, ni gestion d'erreurs, ni idempotence.

### La fragilité, en détail

C'est la limite la plus coûteuse au quotidien, et le livre l'a abordée par
petits morceaux — le `-print0` de la section *Fichiers, archives et
binaires*, le `IFS` de la première partie, les guillemets du CSV de la section
*Les expressions régulières*. Rassemblée, elle est lourde.

**Le séparateur fait partie des données.** Un nom de fichier contenant un
espace, un saut de ligne ou un guillemet casse tout pipeline naïf. La solution
— `find -print0 | xargs -0` — est une rustine, et elle ne fonctionne que
lorsque les deux extrémités la connaissent.

**Les erreurs sont silencieuses.** Un pipeline dont l'étage trois échoue rend
le code de retour de l'étage cinq. `set -euo pipefail` corrige ce défaut, et
le fait qu'il faille une incantation de trois options pour obtenir le
comportement attendu dit tout.

```bash
# sans précaution : succès apparent, résultat tronqué
grep motif fichier.gz | awk '{s+=$2} END{print s}'
# le grep échoue sur un fichier comprimé, awk reçoit un flux vide,
# et le pipeline rend 0 : c'est le code de awk qui compte.
# Il n'affiche même pas 0, mais une ligne vide — s n'ayant jamais été
# affectée, awk l'imprime comme la chaîne vide. Il faut écrire
# END{print s+0} pour obtenir le zéro qu'on croyait lire.

# avec précaution
set -euo pipefail
zgrep motif fichier.gz | awk '{s+=$2} END{print s}'
```

**Il n'y a pas de types, donc pas de vérification.** Une faute de frappe dans
un nom de variable `awk` ne produit aucune erreur : juste un zéro. Un `sort`
sans `-n` trie des nombres comme des chaînes et ne proteste pas.

**Il n'y a pas de trace d'exécution.** Quand un pipeline de six étages rend un
résultat faux, il n'y a ni pile d'appels, ni numéro de ligne, ni valeur
intermédiaire. Il y a `tee`, et de la patience.

**Il n'y a pas de tests.** Un pipeline est écrit dans l'historique du shell,
pas dans un fichier avec une suite de tests. La correction d'un script shell
est, dans la pratique, établie par le fait qu'il a marché une fois.

### Le pilotage du bureau

La section *L'inventaire, par domaine* affirmait que « tout ce qu'une machine
Linux sait faire est
accessible depuis la ligne de commande ». C'est vrai côté noyau et côté
services système, où les interfaces sont documentées et stables. C'est partiel
côté bureau, et il faut le dire franchement.

Le mécanisme existe — D-Bus est introspectable, la section
*D-Bus, le bus de l'espace utilisateur* l'a montré.
Mais trois obstacles pratiques s'y opposent :

- les interfaces des applications de bureau ne sont pas des contrats publics ;
  elles changent sans préavis entre deux versions ;
- elles ne sont presque jamais documentées : on les découvre avec
  `busctl monitor`, ce qui est de la rétro-ingénierie, pas de la lecture d'une
  spécification ;
- certaines fonctions ne sont pas exposées du tout, parce que personne n'a eu
  besoin de les appeler depuis l'extérieur.

L'affirmation 2 énoncée plus haut survit donc avec une restriction : il n'y a
pas de porte réservée **par conception**, mais il y a des pièces sans porte,
faute que quelqu'un en ait percé une. La différence compte : dans le premier
cas, le système vous exclut ; dans le second, il attend un correctif.

### La dépendance au chemin

Voici la concession la plus difficile, et c'est celle qui touche l'affirmation
3.

Les outils Unix ont survécu cinquante ans. Le livre en déduit qu'ils sont bien
conçus. Mais la survie a une seconde cause, indépendante de la qualité : le
coût du remplacement. Des millions de scripts dépendent du comportement exact
de `sort` et de `grep`. Ce parc interdit de les changer, et interdit du même
coup à un concurrent d'exister : tout remplaçant doit d'abord être compatible,
donc hériter des défauts qu'il voulait corriger.

C'est le même phénomène que la disposition QWERTY du clavier, conçue pour des
machines à écrire mécaniques et conservée longtemps après la disparition de la
contrainte. L'universalité produit l'inertie, et l'inertie ressemble à la
réussite.

Une partie des défauts recensés dans ce chapitre en est la preuve directe. Le
comportement de `cut` sur les séparateurs répétés est une erreur de
conception ; il n'a jamais été corrigé, parce que le corriger casserait des
scripts. L'absence de `pipefail` par défaut est une erreur de conception ;
elle est toujours là. Un écosystème sain aurait réparé ces deux choses en
1985.

Honnêtement : on ne peut pas départager les deux causes, parce qu'on ne peut
pas observer le monde où un meilleur système aurait eu sa chance.
L'affirmation 3 doit donc être affaiblie. La formulation défendable est : *les
interfaces textuelles sont peu coûteuses à maintenir compatibles, ce qui a
rendu possible une longévité que l'inertie a ensuite rendue inévitable.*

### La vague JSON, lue dans les deux sens

Dernière concession, et elle porte sur le chapitre
*Fichiers, formats et objets*.

Ce livre présente `jq`, Miller, `--format json` et `ip -j` comme la preuve que
le mécanisme accepte des outils neufs : le tube n'a pas changé, et le typage
est arrivé par les extrémités. C'est exact.

L'autre lecture est tout aussi exacte. Pendant quarante ans, chaque programme
a inventé son format de sortie ; chaque consommateur a écrit son analyseur à
coups d'expressions régulières ; et une proportion considérable du travail de
scriptage a consisté à réparer les conséquences. L'arrivée de `--format json`
n'est pas seulement une extension élégante : c'est une correction tardive d'un
défaut connu depuis le début.

Les deux lectures sont vraies ensemble, et c'est la position honnête. Le
modèle était insuffisant, et il était assez ouvert pour être complété sans
être remplacé. Peu de modèles techniques peuvent en dire autant — mais il faut
dire les deux moitiés.

---

## 12.3 Ce que ces défaites ne prouvent pas

Sept concessions d'affilée, cela peut donner l'impression que la thèse est
morte. Elle ne l'est pas, et il faut voir pourquoi.

Aucune des défaites ci-dessus ne porte sur la composition. Elles portent
toutes sur la **puissance de calcul**, sur la **gestion d'état** ou sur la
**sûreté** d'un étage pris isolément. Or la thèse ne dit pas que `awk` est un
bon moteur analytique, ni que le shell est un bon langage de déploiement. Elle
dit que l'interface entre les étages est bonne.

Et cette distinction se vérifie : les outils qui ont gagné sur les terrains
ci-dessus **se branchent dans le pipeline**.

```bash
# DuckDB lit un CSV depuis stdin et écrit du CSV sur stdout
duckdb -c "COPY (SELECT ville, avg(salaire) FROM read_csv('/dev/stdin')
           GROUP BY ville) TO '/dev/stdout' (FORMAT csv)" < employes.csv \
  | column -t -s,

# Ansible rend du JSON, donc jq et awk reprennent la main
ansible-playbook deploy.yml --list-tasks -v 2>/dev/null | grep TAGS

# ffprobe donne du JSON, et la durée totale d'une bibliothèque tient
# en un pipeline
find . -name '*.mp3' -print0 \
  | xargs -0 -P8 -I{} ffprobe -v quiet -print_format json -show_format {} \
  | jq -s 'map(.format.duration|tonumber) | add / 3600'
```

Le moteur colonnaire, l'outil déclaratif et l'analyseur multimédia sont tous
des réponses à une faiblesse du modèle texte, et tous les trois acceptent de
parler texte à leurs extrémités. Ils n'ont pas remplacé le tube : ils s'y sont
branchés. C'est précisément l'affirmation 1.

La thèse correctement bornée s'énonce donc ainsi : **le texte est le meilleur
format de liaison connu, et un mauvais format de travail interne.** Les outils
du chapitre *Fichiers, formats et objets* le disaient déjà — une interface
pauvre entre les étages, un analyseur réel à l'intérieur de chaque étage. Les
défaites recensées plus haut
confirment la seconde moitié de cette phrase au lieu de la contredire.

---

## 12.4 L'IA comme épreuve

Arrive alors une épreuve que personne n'avait prévue. Depuis 2024, une
population nouvelle utilise massivement l'environnement texte : des modèles de
langage qui pilotent des machines. Ce que cette population a choisi mérite
d'être regardé, parce que ce choix n'était pas contraint par la nostalgie.

### Les trois primitives

Un agent logiciel qui travaille sur une machine dispose, dans toutes les
implémentations actuelles, des mêmes trois capacités fondamentales :

1. lire un fichier ;
2. écrire un fichier ;
3. lancer une commande, et lire ce qu'elle écrit.

C'est le contrat du filtre de la section *Le texte comme interface commune*, à
l'identique. La troisième
capacité est même littéralement un `fork`, un `exec`, et la lecture de deux
descripteurs.

Le protocole qui normalise l'accès d'un modèle à des outils extérieurs — le
Model Context Protocol — transporte du JSON sur stdin et stdout, ou sur un
socket. Son transport local par défaut est **un processus enfant, parlant par
tubes**. Le mécanisme de la première partie est au cœur du protocole le plus
récent de
cet écosystème.

Ce n'est pas un choix sentimental. Il s'explique.

### Pourquoi le shell, et pas une API d'objets

Quatre raisons, dans l'ordre de leur importance réelle.

**La documentation existe, et elle est dans le corpus.** Un modèle a lu les
pages de manuel, quarante ans de questions-réponses, des millions de scripts.
Il connaît `awk` et `sed` mieux que n'importe quelle bibliothèque publiée en
2023. Fournir à un modèle une API d'objets toute neuve, c'est lui demander de
travailler dans un langage qu'il n'a jamais vu ; lui donner un shell, c'est
l'installer dans sa langue maternelle.

**Le résultat est observable.** Une commande rend du texte, et ce texte est à
la fois le résultat et sa propre explication. Quand `rm: cannot remove 'x':
Permission denied` revient, le diagnostic est dans la réponse. Une API qui
rend un code d'erreur numérique demande un tableau de correspondance ; un
message d'erreur en anglais est directement interprétable.

**La composition se fait à l'exécution.** Un agent peut écrire un pipeline
qu'aucun auteur d'outil n'avait prévu, sans compiler, sans lier, sans
redémarrer. L'affirmation 1 énoncée plus haut est exactement la propriété dont
il a besoin : combiner des choses qui n'ont pas été conçues pour l'être.

**L'état est inspectable et réversible.** Les fichiers sont là, `git diff`
montre ce qui a changé, et un commit permet de revenir en arrière. Un agent
qui agirait par appels d'API sur un service distant ne laisserait aucune trace
comparable.

### La boucle de rétroaction, et son risque

Il y a une conséquence à laquelle il faut faire attention, parce qu'elle est à
double tranchant.

Les modèles sont entraînés sur ce qui existe. Ils sont donc excellents sur
`sed`, `awk` et `make`, et médiocres sur un outil sorti l'an dernier. Comme
une part croissante du code est maintenant écrite avec leur aide, le code
produit ressemble au code existant. L'écosystème texte se trouve ainsi
**renforcé par l'usage de l'IA**, indépendamment de ses mérites.

C'est un argument pour la pérennité des outils de ce livre, et il est solide.
Ce n'est pas un argument pour leur qualité, et il faut se garder de confondre
les deux — c'est exactement l'erreur de raisonnement dénoncée plus haut à
propos de la dépendance au chemin, sous une forme nouvelle et plus puissante.

Le risque est l'ossification. Si les outils nouveaux sont systématiquement
désavantagés parce qu'ils sont absents des corpus d'entraînement, le
renouvellement ralentit. `nushell` a de bonnes idées ; un modèle écrira du
`bash` par défaut. Cela mérite d'être surveillé, et cela se combat d'une seule
façon : en documentant très bien les outils neufs, en texte, publiquement.

---

## 12.5 Le déplacement de la valeur : de la mémorisation vers la vérification

Voici le point qui concerne le plus directement le lecteur de ce livre, et il
faut le dire sans ménagement.

### Ce qui a été dévalué

Savoir par cœur que `sed -n '1!G;h;$p'` inverse les lignes d'un fichier était,
il y a trois ans, un capital professionnel. Ce capital a perdu l'essentiel de
sa valeur. N'importe quel modèle écrit cette commande à la demande, et il
écrit aussi l'option de `find` qu'on cherchait dans la page de manuel, et le
`--queryformat` de `rpm` qu'on ne connaissait pas.

Il serait malhonnête de prétendre le contraire, et un livre sur la ligne de
commande qui ne le dirait pas vendrait quelque chose qui n'existe plus.

### Ce qui a pris de la valeur

En revanche — et c'est la bonne nouvelle pour les chapitres consacrés au
traitement du texte — la capacité à juger qu'une commande est **juste** est
devenue beaucoup plus précieuse. Le modèle produit une commande en deux
secondes ; c'est le lecteur qui la lance sur ses données.

Les connaissances qui comptent maintenant sont celles qui permettent de
repérer une erreur en lisant. Elles tiennent en une page.

| Piège | Le signe à repérer | La vérification |
|---|---|---|
| Tri numérique | `sort` sans `-n` sur des nombres | `printf '9\n10\n' \| sort` |
| Tri sur une clé | `-k2` au lieu de `-k2,2` | essayer sur trois lignes |
| Collation | tri censé être stable sans `LC_ALL=C` | `locale` puis réessayer |
| Séparateurs | `cut -d' '` sur une sortie alignée | `cat -A` sur l'entrée |
| Casse accentuée | `tr a-z A-Z` sur du français | `echo café \| tr a-z A-Z` |
| Comptage | `wc -c` quand on voulait `-m` | `printf 'café' \| wc -c -m` |
| Dernière ligne | `wc -l` sur un fichier sans `\n` final | `printf 'a\nb' \| wc -l` |
| Doublons | `uniq` sans `sort` avant | vérifier l'ordre d'entrée |
| Échecs masqués | pipeline sans `set -o pipefail` | `false \| true; echo $?` |
| Écrasement | `cmd f > f` | utiliser `-o` ou un fichier temporaire |
| Édition en place | `sed -i` sans `.bak` | essayer sans `-i` d'abord |
| Noms de fichiers | `for f in $(ls)` | tester avec un nom à espace |
| Formats structurés | `grep` ou `cut` sur du JSON ou du CSV | utiliser `jq` ou `mlr` |
| Gourmandise | `.*` là où il faut `[^>]*` | tester sur deux balises |
| Dialecte | `\d` ou `\w` passés à `grep` sans `-P` | `grep -P` ou classe POSIX |

Aucune de ces quinze lignes n'est nouvelle : toutes sont dans les chapitres
consacrés au traitement du texte. Ce qui est nouveau, c'est leur usage. Elles
ne servent plus à écrire la commande : elles servent à décider si on la lance.

### Ce que le modèle ne peut pas savoir

Il y a une classe d'erreurs qu'aucune amélioration des modèles ne supprimera,
parce qu'elle ne relève pas de la connaissance générale mais de l'état d'une
machine particulière.

Un modèle ne sait pas, sauf si on le lui fait vérifier :

- quelle implémentation est installée — GNU, BSD ou busybox ; les options
  diffèrent, et `sed -i` n'a pas la même syntaxe sur macOS ;
- quelles locales existent : `LC_ALL=fr_FR.UTF-8` échoue silencieusement si la
  locale n'est pas générée, et le tri redevient celui de `C` ;
- quelle version de l'outil répond : `gensub` n'existe pas dans `mawk`, et
  `grep -P` peut être absent ;
- si `grep` dans le `PATH` est bien GNU grep — la machine sur laquelle ce
  livre est rédigé a `ugrep` sous ce nom, ce qui a faussé une première série
  de vérifications ;
- ce que contiennent réellement les données, et si le fichier est en UTF-8, en
  Latin-1, ou mélangé.

D'où une règle de travail simple, et c'est la plus utile de ce chapitre :
**faire vérifier l'environnement avant de faire écrire la commande.**

```bash
# ce qu'il faut savoir avant de croire une commande
sed --version | head -1
awk --version 2>/dev/null | head -1 || awk -W version 2>&1 | head -1
grep --version | head -1
command -v grep
locale -a | grep -i 'fr_FR' || echo 'pas de locale fr_FR'
file -i donnees.csv
```

---

## 12.6 L'auditabilité, propriété de gouvernance

C'est l'argument le plus fort en faveur de l'environnement texte, et c'est
celui qui n'existait pas avant 2024.

Quand une machine agit à notre place, la question n'est plus « cela
fonctionne-t-il ? » mais « que s'est-il passé exactement ? ». Et sur ce
terrain, l'environnement texte n'a pas de concurrent.

Un agent qui travaille par commandes et par fichiers laisse derrière lui :
l'historique exact de ce qu'il a lancé, la sortie de chaque commande, le
contenu avant et après de chaque fichier, et un `git diff` qui dit tout. Rien
de cela ne demande un outil spécialisé : `less`, `diff` et `git log`
suffisent.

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

Comparons avec les deux autres modèles.

Un agent qui agirait en **cliquant** dans une interface graphique ne
laisserait qu'une suite de coordonnées et de captures d'écran. Il n'y aurait
rien à relire, rien à comparer, rien à rejouer.

Un agent qui agirait par **appels d'API** laisserait une suite de requêtes
dont l'effet n'est inspectable que par d'autres requêtes, sur un service dont
on ne possède pas l'état. Et rien ne garantirait qu'on puisse revenir en
arrière.

Un agent qui agit par **commandes et fichiers** laisse un objet qu'un humain
peut lire, dans un format qu'un humain peut comparer, sur un support dont il a
une copie. La transparence du texte était une commodité de débogage en 1975 ;
elle devient une condition de la responsabilité en 2026.

D'où une discipline de travail, qui n'est rien d'autre que celle des sections
*Le déplacement de la valeur : de la mémorisation vers la vérification* et
*Ce que l'IA demande en retour aux outils* rendue obligatoire :

- **partir d'un dépôt propre**, pour que `git diff` dise la vérité ;
- **préférer les commandes idempotentes**, qu'on peut relancer sans dégât ;
- **exiger un essai à blanc** quand il existe : `--dry-run`, `-n`, ou la
  commande sans `-i` ;
- **interdire `sed -i` sans `.bak`**, et plus généralement toute opération
  irréversible non confirmée ;
- **lire le diff avant de valider**, pas après ;
- **confirmer soi-même les actions destructrices** : un agent peut proposer un
  `rm -rf`, l'humain décide.

Cette discipline n'a pas été inventée pour l'IA. Elle était déjà la bonne
façon de travailler, et beaucoup de gens s'en passaient. Elle est maintenant
la condition pour déléguer sans perdre le contrôle.

---

## 12.7 Ce que l'IA demande en retour aux outils

L'épreuve a un effet en retour, et il est en train de se produire. Les outils
qu'un agent utilise bien partagent cinq propriétés :

1. **une sortie structurée disponible** — `--format json`, `-j`, `-o json` —
   parce qu'un format tabulaire aligné pour l'œil se lit mal et se décale ;
2. **des codes de retour fiables**, parce qu'un agent décide de l'étape
   suivante dessus ;
3. **des messages d'erreur explicites**, qui disent quoi faire et pas
   seulement ce qui a échoué ;
4. **un mode d'essai à blanc**, qui rend l'action proposable avant d'être
   faite ;
5. **l'idempotence**, qui rend la reprise possible après une interruption.

Ce sont les mêmes propriétés qui rendaient un outil agréable à scripter. La
pression nouvelle ne change pas la direction, elle augmente la force : le
constat nº 2 de la section *Ce que les outils nous apprennent* — chaque outil
sait formater sa sortie — est
en train de devenir une obligation plutôt qu'une courtoisie.

Il faut y ajouter un avertissement. Un outil conçu pour être piloté par une
machine peut cesser d'être utilisable par un humain : sortie uniquement en
JSON, messages d'erreur destinés à un analyseur, absence de valeurs par
défaut. Ce serait un mauvais échange. Les bons outils de cette génération
gardent les deux faces : un affichage lisible par défaut, une sortie
structurée à la demande. C'est ce que font `ip`, `podman`, `systemctl` et
`ffprobe`, et c'est le modèle à suivre.

---

## 12.8 Ce que l'IA n'apporte pas

Pour finir sur les limites, et pour ne pas remplacer une croyance par une
autre.

**Un modèle se trompe avec aplomb.** Il invente des options qui n'existent
pas, il produit une expression régulière presque juste, il confond la syntaxe
de GNU sed et celle de BSD. La forme de la réponse ne dit rien de sa
correction, et c'est le propre de cet outil : les erreurs ressemblent
exactement aux réponses justes.

**La responsabilité ne se transfère pas.** Un `rm -rf` lancé sur une
suggestion reste un `rm -rf` lancé par la personne qui a appuyé sur Entrée. La
question n'est pas de savoir qui a écrit la commande, mais qui a décidé de
l'exécuter.

**L'outillage n'est pas une compréhension.** Un pipeline obtenu sans
comprendre ce qu'il fait est une dette : le jour où il donne un résultat
faux — pas une erreur, un résultat faux — personne ne saura où regarder. Les
limites recensées plus haut sont toujours là, et un modèle ne les connaît pas
mieux que la documentation dont elles sont absentes.

**Et ce chapitre est lui-même concerné.** Il a été rédigé avec l'aide d'un
modèle de langage, à partir de notes et de discussions. Les exemples des
quatre premières parties marqués comme vérifiés ont été exécutés ; les autres
sont signalés comme documentés et non testés, chapitre par chapitre, dans
leurs notes de production respectives. Cette distinction est la seule garantie
que ce livre peut offrir, et elle est elle-même une application de ce que le
chapitre vient de défendre : écrire ce qui a été vérifié, dire ce qui ne l'a
pas été, et laisser le lecteur contrôler.

---

## 12.9 La thèse, reformulée

Après l'épreuve, voici ce qui reste — et c'est plus solide que ce qui est
entré.

**L'affirmation 1 tient.** La composition sans accord préalable est réelle, et
elle a un coût mesurable : l'analyse répétée, la perte des types, la
fragilité des séparateurs. Ce coût est le prix d'une propriété qu'aucune
interface typée n'a jamais offerte — l'entrée gratuite d'un outil qui n'était
pas prévu. Les moteurs analytiques, les outils déclaratifs et les agents
logiciels des dernières années sont tous entrés par cette porte.

**L'affirmation 2 tient avec une restriction.** Il n'y a pas de porte réservée
par conception. Il y a des pièces sans porte, côté bureau, faute que quelqu'un
en ait percé une. C'est un défaut d'implémentation, pas d'architecture, et il
se corrige.

**L'affirmation 3 doit être affaiblie.** La longévité s'explique à la fois par
le faible coût de la compatibilité et par l'inertie d'un parc immense. Les
deux causes sont réelles, et on ne peut pas les départager. Les défauts jamais
corrigés — `cut` sur les séparateurs répétés, l'absence de `pipefail` par
défaut — sont la trace de la seconde.

Ce qui donne la formulation finale, qui est celle que ce livre défend :

> L'environnement texte sous Linux est un mauvais moteur et une excellente
> liaison. Il perd sur le calcul massif, sur le visuel, sur l'état et sur la
> sûreté d'un étage isolé. Il gagne sur quatre choses qui, mises ensemble,
> expliquent cinquante ans de survie et un regain d'actualité : n'importe quel
> programme peut y entrer sans permission, n'importe quel état y est
> inspectable sans outil spécialisé, n'importe quelle action y est traçable et
> réversible, et n'importe quel humain peut relire ce qu'une machine y a fait.

Les quatre premières parties décrivent chacune une face de cette liaison. La
première montre le mécanisme qui raccorde — un shell qui ordonnance sans
savoir. La deuxième montre ce qui circule, et jusqu'où le pilotage va. La
troisième montre que les couches sont interchangeables, et le passage des
consoles Linux à `kmscon` en est la démonstration en cours. La quatrième
montre qu'un flux de texte suffit à produire un livre composé, et que cette
chaîne fonctionne encore cinquante ans après.

Ce chapitre ajoute la cinquième face, qui n'existait pas quand les quatre
autres ont été écrits : c'est aussi l'environnement dans lequel une machine
peut travailler pour nous **sans que nous perdions la trace de ce qu'elle a
fait**. Ce n'était pas un objectif de conception en 1973. C'est aujourd'hui la
raison la plus sérieuse de ne pas s'en passer.

---

## Pour aller plus loin

**Sur les limites du modèle texte.** *The Unix-Haters Handbook*, de Garfinkel,
Weise et Strassmann (1994), libre en PDF : une critique sérieuse sous
l'humour, et le meilleur contrepoison au plaidoyer habituel. Et les archives
des listes POSIX, pour le détail des défauts jamais corrigés et des raisons
de ne pas les corriger.

**Sur les moteurs analytiques.** La documentation de DuckDB
(`duckdb.org/docs`), qui explique le modèle colonnaire mieux que la plupart
des livres ; la spécification Parquet pour le format ; et `hyperfine` pour
mesurer soi-même au lieu de citer des chiffres.

**Sur l'automatisation déclarative.** La documentation d'Ansible et celle des
unités `systemd`, pour voir ce que le modèle du flux ne couvrait pas et
pourquoi l'idempotence a dû être inventée ailleurs.

**Sur les agents et les outils.** La spécification du Model Context Protocol,
sur `modelcontextprotocol.io`, pour le détail du transport par tubes et du
format des messages. Les journaux de session d'un agent de développement, qui
sont la meilleure lecture disponible sur ce que l'environnement texte permet
réellement — et qui sont, eux aussi, du texte.

**Sur la dépendance au chemin.** Les travaux de Paul David et de Brian Arthur
sur les standards et les rendements croissants d'adoption, pour le cadre
théorique ; la disposition QWERTY pour l'exemple canonique.

---

## Note de production

Ce chapitre est un brouillon, et il est de nature différente des quatre
autres : il argumente au lieu de décrire, et il contient donc moins
d'exemples exécutables et plus d'affirmations à défendre.

**Exécutés et vérifiés** sur la machine de rédaction : les commandes de
vérification d'environnement de la section *Le déplacement de la valeur : de
la mémorisation vers la vérification*, les exemples de pipeline de la section
*Ce que ces défaites ne prouvent pas* qui n'utilisent que `find`, `xargs`,
`jq` et `column`, et les commandes `git` de la section *L'auditabilité,
propriété de gouvernance*.

**Donnés d'après la documentation**, non exécutés : les exemples DuckDB et
Ansible de la section *Ce que ces défaites ne prouvent pas*, et les commandes
`ImageMagick`, `ffmpeg` et `exiftool` de la section *Là où le texte perd* —
aucun de ces outils n'est installé dans le conteneur de rédaction.

**Points à vérifier** avant publication :

- l'état et le numéro de version de la spécification du Model Context
  Protocol, et la formulation exacte de son transport local ; le modèle qui a
  aidé à la rédaction a une date de connaissance arrêtée à mai 2026, et ce
  point évolue vite ;
- la syntaxe `read_csv('/dev/stdin')` de DuckDB, et le comportement de
  `COPY … TO '/dev/stdout'` dans la version courante ;
- l'exactitude de l'affirmation selon laquelle le transport local du protocole
  est un processus enfant parlant par tubes ;
- la disponibilité du *Unix-Haters Handbook* en PDF libre, et l'URL ;
- les références aux travaux de Paul David et Brian Arthur, à citer
  correctement ou à retirer.

**Décisions de rédaction à confirmer avec l'auteur :**

- la section *Là où le texte perd* contredit explicitement l'affirmation
  absolue de la section *L'inventaire, par domaine*. Il faut soit corriger
  cette dernière, soit y ajouter un renvoi au présent chapitre. La seconde solution est préférable : elle garde la force de
  l'affirmation là où elle est vraie, et annonce la nuance.
- la phrase « ce n'est pas de la nostalgie » de la section
  *Ce que les outils nous apprennent* est maintenant
  démontrée ici. Elle peut rester, avec un renvoi.
- ce chapitre révèle l'usage d'un modèle de langage dans la rédaction du livre
  (section *Ce que l'IA n'apporte pas*). C'est cohérent avec son propos, mais c'est une décision
  éditoriale qui appartient à l'auteur.

**Illustrations à produire :**

1. le coût de l'analyse répétée : le même jeu de données traversant un
   pipeline de texte et un moteur colonnaire, avec les volumes lus à chaque
   étage ;
2. les trois modèles d'agent comparés sur l'auditabilité : clics, appels
   d'API, commandes et fichiers — ce que chacun laisse derrière lui ;
3. le déplacement de la valeur : un axe « écrire la commande » qui s'effondre,
   un axe « juger la commande » qui monte.
