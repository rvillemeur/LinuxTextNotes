# Chapitre 12 — Le texte à l'épreuve de l'IA

> Brouillon de rédaction. Ce fichier est la source de travail du chapitre ;
> la conversion vers `index.mom` (groff `-mom`) viendra ensuite.

Les quatre premières parties ont défendu un point de vue. Le shell enchaîne des
commandes sans savoir ce qu'elles font ; les outils échangent des octets sans
se connaître ; le terminal est fait de couches interchangeables ; un système
de composition de 1973 produit encore des livres. Chaque fois, nous avons
invoqué la même cause : une interface minimale, publique, sans accès réservé.

Il faut maintenant confronter ce point de vue à ses contre-exemples et voir ce
qu'il en reste.

L'exercice est d'autant plus utile que la situation a changé récemment. Depuis
que des modèles de langage pilotent des machines, l'environnement texte n'est
plus une curiosité historique : il sert chaque jour d'outil de travail à des
utilisateurs qui ne l'ont pas choisi. C'est la première épreuve vraiment
nouvelle pour ces outils depuis l'arrivée des interfaces graphiques, et elle
demande plus qu'une note de bas de page.

---

## 12.1 Trois affirmations réfutables

Jusqu'ici, nous l'avons énoncé de plusieurs manières, dont aucune n'était
réfutable. Il se ramène en fait à trois affirmations.

**Affirmation 1 : la composition sans accord préalable.** Deux programmes
écrits à des époques différentes, dans des langages différents, par des gens
qui ne se connaissent pas, peuvent coopérer sans modification, pourvu que l'un
écrive sur sa sortie standard et que l'autre lise son entrée standard.

*Ce qui la réfuterait* : montrer que la coopération exige en pratique une
convention de format, et que cette convention est aussi contraignante qu'une
interface typée.

**Affirmation 2 : pas d'accès réservé.** Tout ce qu'un programme peut faire
sur une machine Linux, un autre programme peut le faire par le même chemin. Il
n'existe pas d'interface privilégiée réservée aux applications graphiques.

*Ce qui la réfuterait* : trouver une fonction du système accessible par une
interface graphique et par aucun autre moyen.

**Affirmation 3 : la durabilité.** Ces interfaces traversent les décennies
parce qu'elles n'ont pas de types publics à faire évoluer, donc rien à casser.

*Ce qui la réfuterait* : montrer que leur survie s'explique mieux par
l'inertie, c'est-à-dire par le coût d'une migration, que par leur qualité.

Ces trois affirmations n'ont pas la même solidité : la deuxième est presque
vraie, la première est vraie mais a un coût, et la troisième est la plus
fragile.

---

## 12.2 Les limites du texte

Commençons par les points faibles, que les plaidoyers en faveur d'Unix passent
d'habitude sous silence.

### Les gros volumes de données

`awk` traite un enregistrement à la fois : il lit une ligne, l'analyse, puis
l'oublie. C'est ce qui lui permet de traiter un fichier plus grand que la
mémoire, mais c'est aussi ce qui l'écarte dès que les volumes deviennent
importants.

**L'analyse est refaite à chaque lecture.** Un fichier CSV de cent gigaoctets
lu par dix pipelines différents est analysé dix fois. Un format colonnaire
typé, comme Parquet ou ORC, n'est analysé qu'une fois, à l'écriture.

**Les colonnes inutiles sont lues quand même.** Un pipeline de texte lit
chaque ligne en entier pour en extraire le troisième champ. Un format
colonnaire ne lit que la colonne demandée : sur une table de quarante colonnes
dont on n'utilise que trois, les entrées-sorties sont divisées par dix, sans
autre optimisation.

**Le traitement est scalaire.** `awk` traite une valeur à la fois et convertit
sans cesse du texte en nombre, puis le nombre en texte. Un moteur vectorisé
(DuckDB, ClickHouse, Polars) traite des blocs de quelques milliers de valeurs
déjà typées, dans des registres SIMD, sur plusieurs cœurs.

L'écart se compte en un ou deux ordres de grandeur, et il augmente avec le
volume. Pour une vraie analyse, l'agrégation par catégorie de la section
consacrée à `awk`, qui tenait en une ligne et dont nous étions assez fiers,
devient :

```sql
SELECT ville, count(*), avg(salaire)
FROM 'employes.parquet'
GROUP BY ville;
```

Sur un fichier que `awk` mettrait un quart d'heure à lire, cette requête
répond en quelques secondes.

Le seuil n'est cependant pas là où on le place d'habitude. En dessous de
quelques gigaoctets, `awk` reste le bon outil : il est déjà installé, il ne
demande ni schéma, ni import, ni conversion, et il a répondu avant qu'on ait
fini d'écrire le `CREATE TABLE`. Un moteur analytique a un coût d'entrée, et
on le paie en entier même pour une question posée une seule fois.

> **Note.** Les chiffres de cette sous-section sont des ordres de grandeur,
> pas des mesures. Ils dépendent trop des données, du nombre de colonnes, du
> taux de compression et du matériel pour être repris d'une autre source. Pour
> obtenir une mesure, il faut la faire soi-même, sur ses propres données, avec
> `hyperfine` ; c'est d'ailleurs un bon exercice de pipeline.

### Le travail visuel

Pour la retouche photo, le montage vidéo, la conception d'une interface ou le
dessin, la ligne de commande n'a rien à proposer, et un meilleur outillage n'y
changerait rien. Ces activités consistent à juger un résultat visuel et à
l'ajuster par petites corrections, ce qui suppose de voir immédiatement
l'effet de chaque geste.

Le partage ne passe pourtant pas entre l'image et le texte, mais entre
**décider** et **appliquer**.

```bash
# appliquer : la ligne de commande est imbattable
mogrify -resize 1200x -quality 85 -strip *.jpg
ffmpeg -i entree.mkv -ss 00:01:30 -t 45 -c copy extrait.mkv
for f in *.png; do magick "$f" -trim "recadre/$f"; done
exiftool -all= -overwrite_original *.jpg
```

Pour décider du recadrage d'une photo, il faut un écran. Pour appliquer le
même recadrage à quatre mille photos, il faut une boucle. Aucune interface
graphique n'a jamais bien fait cette seconde partie du travail, et c'est
pourquoi `ImageMagick` et `ffmpeg` sont installés chez la plupart des
professionnels de l'image.

### Les traitements avec état

Un pipeline est un graphe acyclique de flux, lancé une fois, qui réussit ou
échoue d'un bloc. Il convient à une transformation, mais pas à un traitement
qui doit conserver un état.

Un pipeline ne sait pas :

- **reprendre après un échec partiel** : si le troisième étage échoue au bout
  de deux heures, il n'existe aucun point de reprise ;
- **atteindre un état cible** : un pipeline exécute des actions sans vérifier
  que le résultat est celui qu'on voulait, et le relancer peut avoir des
  effets de bord ;
- **coordonner plusieurs flux dépendants** : un tube relie une sortie à une
  entrée, pas quatre sorties à trois entrées ;
- **réagir à un événement** : un pipeline lit son entrée jusqu'au bout, puis
  s'arrête.

C'est pour ces raisons qu'existent les unités `systemd`, Ansible, Terraform,
les ordonnanceurs de tâches et les files de messages. Ces outils ne prolongent
pas le pipeline : ils reposent sur d'autres modèles (déclaratif, idempotent,
fondé sur l'état), parce que le modèle du flux ne répondait pas au besoin.

Il faut admettre ce que montre cette migration : **l'automatisation
d'envergure a quitté le shell**. Un déploiement de 1998 était un script shell
de trois mille lignes ; un déploiement de 2026 est un fichier YAML déclaratif
ou un programme Python. Le shell n'avait ni types, ni tests, ni gestion
d'erreurs, ni idempotence, et cette migration en est la conséquence.

### La fragilité des pipelines

C'est la limite qui coûte le plus au quotidien. Nous l'avons rencontrée par
morceaux : le `-print0` de la section *Fichiers, archives et binaires*, la
variable `IFS` de la première partie, les guillemets du CSV dans la section
*Les expressions régulières*. Mises bout à bout, ces difficultés pèsent lourd.

**Le séparateur fait partie des données.** Un nom de fichier qui contient un
espace, un saut de ligne ou un guillemet casse tout pipeline naïf. La parade,
`find -print0 | xargs -0`, est un pis-aller, et elle ne fonctionne que si les
deux extrémités la connaissent.

**Les erreurs passent inaperçues.** Un pipeline dont le troisième étage échoue
renvoie le code de retour du cinquième. `set -euo pipefail` corrige ce défaut,
mais qu'il faille trois options pour obtenir le comportement attendu en dit
long.

```bash
# sans précaution : succès apparent, résultat tronqué
grep motif fichier.gz | awk '{s+=$2} END{print s}'
# le grep échoue sur un fichier comprimé, awk reçoit un flux vide,
# et le pipeline rend 0 : c'est le code de awk qui compte.
# Il n'affiche même pas 0, mais une ligne vide : s n'ayant jamais été
# affectée, awk l'imprime comme la chaîne vide. Il faut écrire
# END{print s+0} pour obtenir le zéro qu'on croyait lire.

# avec précaution
set -euo pipefail
zgrep motif fichier.gz | awk '{s+=$2} END{print s}'
```

**Sans types, pas de vérification.** Une faute de frappe dans un nom de
variable `awk` ne provoque aucune erreur, seulement un zéro. Un `sort` sans
`-n` trie des nombres comme des chaînes, sans le signaler.

**Il n'y a pas de trace d'exécution.** Quand un pipeline de six étages donne
un résultat faux, on n'a ni pile d'appels, ni numéro de ligne, ni valeur
intermédiaire. On a `tee`, et de la patience.

**Il n'y a pas de tests.** Un pipeline s'écrit dans l'historique du shell, pas
dans un fichier accompagné de tests. En pratique, on considère qu'un script
shell est correct parce qu'il a fonctionné une fois.

### Le pilotage du bureau

La section *L'inventaire, par domaine* affirmait que « tout ce qu'une machine
Linux sait faire est accessible depuis la ligne de commande ». C'est vrai pour
le noyau et les services système, dont les interfaces sont documentées et
stables. Pour le bureau, ce n'est vrai qu'en partie.

Le mécanisme existe : D-Bus permet l'introspection, comme l'a montré la
section *D-Bus, le bus de l'espace utilisateur*. Mais trois obstacles
pratiques s'y opposent :

- les interfaces des applications de bureau ne sont pas des contrats publics
  et changent sans préavis d'une version à l'autre ;
- elles ne sont presque jamais documentées : on les découvre avec `busctl
  monitor`, ce qui relève de la rétro-ingénierie et non de la lecture d'une
  spécification ;
- certaines fonctions ne sont pas exposées du tout, parce que personne n'a eu
  besoin de les appeler de l'extérieur.

L'affirmation 2 tient donc, avec une restriction : il n'y a pas d'accès
réservé **par conception**, mais certaines pièces n'ont pas de porte, parce
que personne n'en a encore percé. La différence compte : dans le premier cas,
le système vous exclut ; dans le second, il manque un correctif.

### Le poids de l'existant

C'est la concession la plus difficile, et elle touche l'affirmation 3.

Les outils Unix ont survécu cinquante ans, et nous en avons conclu qu'ils
étaient bien conçus. Mais leur survie a une seconde cause, sans rapport avec
leur qualité : le coût de leur remplacement. Des millions de scripts dépendent
du comportement exact de `sort` et de `grep`. Ce parc empêche de modifier ces
outils, et empêche du même coup un concurrent d'apparaître, car tout
remplaçant doit d'abord être compatible, donc reprendre les défauts qu'il
voulait corriger.

Le clavier QWERTY en est l'exemple classique : conçu pour des machines à
écrire mécaniques, il a été conservé longtemps après la disparition de la
contrainte. Un standard universel crée de l'inertie, et l'inertie peut passer
pour une réussite.

Plusieurs défauts relevés dans ce chapitre l'illustrent directement. Le
comportement de `cut` face aux séparateurs répétés est une erreur de
conception, jamais corrigée parce que la corriger casserait des scripts.
L'absence de `pipefail` par défaut en est une autre, et elle est toujours là.
Un écosystème en bonne santé aurait réglé ces deux problèmes en 1985.

On ne peut pas départager ces deux causes, car on ne peut pas observer le
monde où un meilleur système aurait eu sa chance. Il faut donc affaiblir
l'affirmation 3, et la formulation défendable devient : *les interfaces
textuelles coûtent peu à maintenir compatibles, ce qui a rendu possible une
longévité que l'inertie a ensuite rendue inévitable.*

### Deux lectures de l'arrivée de JSON

La dernière concession porte sur le chapitre *Fichiers, formats et objets*.

Nous y avons présenté `jq`, Miller, `--format json` et `ip -j` comme la preuve
que le mécanisme accepte des outils nouveaux : le tube n'a pas changé, et le
typage est arrivé par les extrémités. C'est exact.

Une autre lecture l'est tout autant. Pendant quarante ans, chaque programme a
inventé son format de sortie, chaque consommateur a écrit son propre analyseur
à coups d'expressions régulières, et une bonne part du travail de script a
consisté à réparer les conséquences. L'apparition de `--format json` corrige,
tardivement, un défaut connu depuis le début.

Les deux lectures sont vraies à la fois. Le modèle était insuffisant, mais
assez ouvert pour être complété sans être remplacé, ce que peu de modèles
techniques peuvent revendiquer.

---

## 12.3 La composition n'est pas en cause

Après sept concessions, on pourrait croire ce point de vue abandonné. Il
ne l'est pas.

Aucune des limites précédentes ne concerne la composition. Elles portent
toutes sur la **puissance de calcul**, sur la **gestion d'état** ou sur la
**sûreté** d'un étage pris isolément. Or ce point de vue n'affirme pas que `awk` est
un bon moteur analytique, ni que le shell est un bon langage de déploiement.
Il affirme que l'interface entre les étages est bonne.

On le vérifie facilement : les outils qui se sont imposés dans ces domaines **se
branchent dans le pipeline**.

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

Le moteur colonnaire, l'outil déclaratif et l'analyseur multimédia répondent
chacun à une faiblesse du modèle texte, et tous trois acceptent du texte en
entrée et en sortie. Ils n'ont pas remplacé le tube, ils s'y branchent, ce qui
est exactement l'affirmation 1.

Une fois correctement délimité, ce point de vue devient : **le texte est le
meilleur format d'échange connu entre programmes, et un mauvais format de
travail interne.** Les outils du chapitre *Fichiers, formats et objets* le
montraient déjà, avec une interface minimale entre les étages et un véritable
analyseur à l'intérieur de chacun. Les limites relevées plus haut confirment
la seconde moitié de cette phrase au lieu de la contredire.

---

## 12.4 Les agents logiciels en ligne de commande

Depuis 2024, des modèles de langage pilotent des machines, et ils le font
surtout par la ligne de commande. Personne ne l'avait prévu, et ce choix est
instructif, car la nostalgie n'y joue aucun rôle.

### Trois opérations de base

Dans toutes les implémentations actuelles, un agent logiciel qui travaille sur
une machine dispose des trois mêmes capacités :

1. lire un fichier ;
2. écrire un fichier ;
3. lancer une commande, et lire ce qu'elle écrit.

C'est exactement le contrat du filtre décrit dans la section *Le texte comme
interface commune*. La troisième capacité correspond même littéralement à un
`fork`, un `exec` et la lecture de deux descripteurs.

Le protocole qui normalise l'accès d'un modèle à des outils extérieurs, le
Model Context Protocol, transporte du JSON sur l'entrée et la sortie standard,
ou sur une socket. Son transport local par défaut est **un processus enfant
qui communique par des tubes**. Le mécanisme décrit dans la première partie se
retrouve ainsi au cœur du protocole le plus récent de cet écosystème.

### Pourquoi le shell plutôt qu'une API objet

**La documentation existe, et elle fait partie des données d'entraînement.**
Un modèle a lu les pages de manuel, quarante ans de questions-réponses et des
millions de scripts. Il connaît `awk` et `sed` mieux que n'importe quelle
bibliothèque publiée en 2023. Lui fournir une API objet toute neuve revient à
lui demander de travailler dans une langue qu'il n'a jamais apprise ; lui
donner un shell, c'est le laisser parler sa langue maternelle.

**Le résultat est lisible.** Une commande renvoie du texte, et ce texte
contient à la fois le résultat et son explication. Quand `rm: cannot remove
'x': Permission denied` s'affiche, le diagnostic est dans la réponse. Une API
qui renvoie un code d'erreur numérique oblige à consulter une table de
correspondance, alors qu'un message d'erreur en anglais s'interprète
directement.

**La composition se fait à l'exécution.** Un agent peut écrire un pipeline
qu'aucun auteur d'outil n'avait prévu, sans compiler, sans lier, sans
redémarrer. C'est exactement la propriété énoncée par l'affirmation 1 :
combiner des programmes qui n'ont pas été conçus pour l'être.

**L'état peut être inspecté et restauré.** Les fichiers sont là, `git diff`
montre ce qui a changé, et un commit permet de revenir en arrière. Un agent
qui agirait par des appels d'API sur un service distant ne laisserait aucune
trace comparable.

### Un écosystème renforcé par les modèles

Les modèles sont entraînés sur ce qui existe déjà. Ils sont donc excellents
avec `sed`, `awk` et `make`, et médiocres avec un outil sorti l'an dernier.
Comme une part croissante du code est désormais écrite avec leur aide, le code
produit ressemble au code existant, et l'usage de l'IA **renforce l'écosystème
texte**, indépendamment de ses mérites.

Cet argument plaide pour la pérennité des outils de ce livre, pas pour leur
qualité. Les confondre reviendrait à refaire, sous une forme nouvelle et plus
puissante, l'erreur de raisonnement relevée à propos du poids de l'existant.

Le risque est la sclérose. Si les outils nouveaux sont toujours désavantagés
parce qu'ils sont absents des données d'entraînement, le renouvellement
ralentit : `nushell` a de bonnes idées, mais un modèle écrira du `bash` par
défaut. Le seul remède est de documenter très bien les outils nouveaux, en
texte et publiquement.

---

## 12.5 Vérifier plutôt que mémoriser

Ce point concerne directement le lecteur de ce livre.

### Ce qui a perdu de sa valeur

Il y a trois ans, savoir par cœur que `sed -n '1!G;h;$p'` inverse les lignes
d'un fichier représentait un atout professionnel. Cet atout a perdu
l'essentiel de sa valeur : n'importe quel modèle écrit cette commande à la
demande, tout comme l'option de `find` qu'on cherchait dans la page de manuel,
ou le `--queryformat` de `rpm` qu'on ne connaissait pas.

Un livre sur la ligne de commande qui passerait ce fait sous silence vendrait
une compétence qui n'a plus cours.

### Ce qui a pris de la valeur

En revanche, savoir juger qu'une commande est **juste** a pris beaucoup de
valeur, ce qui donne un nouvel intérêt aux chapitres consacrés au traitement
du texte. Le modèle écrit la commande en deux secondes, mais c'est le lecteur
qui la lance sur ses données.

Les connaissances utiles aujourd'hui sont celles qui permettent de repérer une
erreur à la lecture, et elles tiennent en une page.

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

Ces quinze lignes n'ont rien de nouveau, on les trouve toutes dans les
chapitres sur le traitement du texte. Seul leur usage a changé : elles ne
servent plus à écrire la commande, mais à décider si on la lance.

### Ce que le modèle ne peut pas savoir

Certaines erreurs ne disparaîtront pas, quels que soient les progrès des
modèles, parce qu'elles ne relèvent pas de la connaissance générale mais de
l'état d'une machine particulière.

Sauf si on le lui fait vérifier, un modèle ne sait pas :

- quelle implémentation est installée (GNU, BSD ou busybox) : les options
  diffèrent, et `sed -i` n'a pas la même syntaxe sur macOS ;
- quelles locales existent : `LC_ALL=fr_FR.UTF-8` échoue sans message si la
  locale n'est pas générée, et le tri redevient celui de `C` ;
- quelle version de l'outil répond : `gensub` n'existe pas dans `mawk`, et
  `grep -P` peut manquer ;
- si le `grep` trouvé dans le `PATH` est bien GNU grep : sur la machine où ce
  livre a été rédigé, c'est `ugrep` qui porte ce nom, ce qui a faussé une
  première série de vérifications ;
- ce que contiennent réellement les données, et si le fichier est en UTF-8, en
  Latin-1 ou un mélange des deux.

D'où la règle de travail la plus utile de ce chapitre : **faire vérifier
l'environnement avant de faire écrire la commande.**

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

## 12.6 La traçabilité

C'est l'argument le plus fort en faveur de l'environnement texte, et il
n'existait pas avant 2024.

Quand une machine agit à notre place, on ne se demande plus seulement si cela
fonctionne, mais ce qui s'est passé exactement. Sur ce point, l'environnement
texte n'a pas d'équivalent.

Un agent qui travaille avec des commandes et des fichiers laisse derrière lui
l'historique exact de ce qu'il a lancé, la sortie de chaque commande, le
contenu de chaque fichier avant et après modification, et un `git diff`
complet. Aucun outil spécialisé n'est nécessaire pour les consulter : `less`,
`diff` et `git log` suffisent.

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
laisserait qu'une suite de coordonnées et de captures d'écran, sans rien à
relire, à comparer ou à rejouer.

Un agent qui agirait par **appels d'API** laisserait une suite de requêtes
dont on ne peut vérifier l'effet que par d'autres requêtes, sur un service
dont on ne maîtrise pas l'état. Rien ne garantirait non plus qu'on puisse
revenir en arrière.

Un agent qui agit par **commandes et fichiers** laisse un résultat qu'on peut
lire, dans un format qu'on peut comparer, sur un support dont on possède une
copie. En 1975, la lisibilité du texte facilitait le débogage ; en 2026, c'est
elle qui permet de savoir qui a fait quoi et d'en rendre compte.

Il en résulte une façon de travailler, celle des sections *Vérifier plutôt
que mémoriser* et *Ce que les agents attendent des outils*, mais rendue
obligatoire :

- **partir d'un dépôt propre**, pour que `git diff` montre bien tout ce qui a
  changé ;
- **préférer les commandes idempotentes**, qu'on peut relancer sans dégât ;
- **exiger une simulation** quand l'outil le permet : `--dry-run`, `-n`, ou la
  commande sans `-i` ;
- **interdire `sed -i` sans `.bak`**, et plus généralement toute opération
  irréversible non confirmée ;
- **lire le diff avant de valider**, et non après ;
- **confirmer soi-même les actions destructrices** : un agent peut proposer un
  `rm -rf`, mais c'est l'humain qui décide.

Cette façon de faire n'a pas été inventée pour l'IA. C'était déjà la bonne
manière de travailler, même si beaucoup s'en dispensaient. C'est désormais la
condition pour déléguer sans perdre le contrôle.

---

## 12.7 Ce que les agents attendent des outils

Les outils évoluent déjà en conséquence. Ceux qu'un agent utilise bien ont
cinq propriétés en commun :

1. **une sortie structurée disponible** (`--format json`, `-j`, `-o json`),
   parce qu'un tableau aligné pour l'œil se lit mal par programme et se décale
   facilement ;
2. **des codes de retour fiables**, puisque l'agent choisit l'étape suivante
   en fonction d'eux ;
3. **des messages d'erreur explicites**, qui indiquent quoi faire et pas
   seulement ce qui a échoué ;
4. **un mode simulation**, qui permet de proposer une action avant de
   l'exécuter ;
5. **l'idempotence**, qui permet de reprendre après une interruption.

Ce sont les propriétés qui rendaient déjà un outil agréable à utiliser dans un
script. La demande est plus forte, mais elle va dans le même sens : le constat
nº 2 de la section *Ce que les outils nous apprennent*, selon lequel chaque
outil sait formater sa sortie, est en train de devenir une obligation.

Un outil conçu pour être piloté par une machine risque toutefois de devenir
inutilisable par un humain : sortie uniquement en JSON, messages d'erreur
destinés à un analyseur, absence de valeurs par défaut. Ce serait un mauvais
compromis. Les bons outils récents offrent les deux : un affichage lisible par
défaut et une sortie structurée sur demande. C'est le cas d'`ip`, de `podman`,
de `systemctl` et de `ffprobe`, et c'est le modèle à suivre.

---

## 12.8 Ce que l'IA n'apporte pas

**Un modèle se trompe avec assurance.** Il invente des options qui n'existent
pas, produit une expression régulière presque juste, confond la syntaxe de GNU
sed et celle de BSD. La forme de la réponse ne dit rien de sa justesse : avec
cet outil, les erreurs ressemblent exactement aux bonnes réponses.

**La responsabilité ne se délègue pas.** Un `rm -rf` lancé sur une suggestion
reste un `rm -rf` lancé par la personne qui a appuyé sur Entrée. Ce qui compte
n'est pas de savoir qui a écrit la commande, mais qui a décidé de l'exécuter.

**Disposer d'un outil ne dispense pas de comprendre.** Un pipeline obtenu sans
comprendre ce qu'il fait est une dette : le jour où il donne un résultat faux,
sans aucun message d'erreur, personne ne saura où chercher. Les limites
relevées plus haut existent toujours, et un modèle ne les connaît pas mieux
que la documentation, qui n'en parle pas.

**Ce chapitre est lui-même concerné.** Il a été rédigé avec l'aide d'un modèle
de langage, à partir de notes et de discussions. Les exemples des quatre
premières parties marqués comme vérifiés ont été exécutés ; les autres sont
signalés comme documentés et non testés dans la note de production de chaque
chapitre. Cette distinction est la seule garantie que ce livre peut offrir, et
elle applique ce que nous venons de défendre : écrire ce qui a été vérifié,
dire ce qui ne l'a pas été, et laisser le lecteur contrôler.

---

## 12.9 Ce qui reste de ce point de vue

**L'affirmation 1 tient.** La composition sans accord préalable est réelle, et
elle a un coût mesurable : l'analyse répétée, la perte des types, la fragilité
des séparateurs. C'est le prix d'une propriété qu'aucune interface typée n'a
jamais offerte, à savoir l'arrivée sans frais d'un outil que personne n'avait
prévu. Les moteurs analytiques, les outils déclaratifs et les agents logiciels
apparus ces dernières années sont tous passés par là.

**L'affirmation 2 tient, avec une restriction.** Il n'y a pas d'accès réservé
par conception, mais il y a, côté bureau, des pièces sans porte, faute que
quelqu'un en ait percé une. C'est un défaut d'implémentation et non
d'architecture, et il peut être corrigé.

**L'affirmation 3 doit être affaiblie.** La longévité s'explique à la fois par
le faible coût de la compatibilité et par l'inertie d'un parc immense. Les
deux causes sont réelles, et on ne peut pas les départager. Les défauts jamais
corrigés, comme le comportement de `cut` face aux séparateurs répétés ou
l'absence de `pipefail` par défaut, sont la marque de la seconde.

Nous arrivons donc à la formulation suivante :

> L'environnement texte sous Linux est un mauvais moteur de calcul mais un
> excellent liant. Il est faible pour le calcul massif, le travail visuel, la
> gestion d'état et la sûreté d'un étage isolé. Il est fort sur quatre points
> qui, ensemble, expliquent cinquante ans de survie et son regain d'intérêt :
> n'importe quel programme peut s'y brancher sans autorisation, tout état peut
> y être inspecté sans outil spécialisé, toute action peut y être tracée et
> annulée, et n'importe qui peut relire ce qu'une machine y a fait.

Chacune des quatre premières parties décrit un aspect de ce rôle de liant. La
première montre le mécanisme de raccordement, un shell qui enchaîne des
commandes sans savoir ce qu'elles font. La deuxième montre ce qui circule, et
jusqu'où va le pilotage du système. La troisième montre que les couches sont
interchangeables, ce que confirme le remplacement en cours des consoles Linux
par `kmscon`. La quatrième montre qu'un flux de texte suffit à produire un
livre composé, avec une chaîne qui fonctionne encore cinquante ans plus tard.

Ce chapitre ajoute un cinquième aspect, qui n'existait pas quand les autres
ont été écrits : c'est aussi l'environnement dans lequel une machine peut
travailler pour nous **sans que nous perdions la trace de ce qu'elle a fait**.
Ce n'était pas un objectif en 1973 ; c'est aujourd'hui la meilleure raison de
le conserver.

---

## Pour aller plus loin

**Sur les limites du modèle texte.** *The Unix-Haters Handbook*, de Garfinkel,
Weise et Strassmann (1994), disponible librement en PDF : une critique
sérieuse sous des dehors humoristiques, et le meilleur antidote aux plaidoyers
habituels. Les archives des listes de diffusion POSIX, pour le détail des
défauts jamais corrigés et des raisons de ne pas les corriger.

**Sur les moteurs analytiques.** La documentation de DuckDB
(`duckdb.org/docs`), qui explique le modèle colonnaire mieux que la plupart
des livres ; la spécification Parquet pour le format ; et `hyperfine` pour
mesurer soi-même plutôt que de citer des chiffres.

**Sur l'automatisation déclarative.** La documentation d'Ansible et celle des
unités `systemd`, pour voir ce que le modèle du flux ne couvrait pas et
pourquoi l'idempotence a dû être inventée ailleurs.

**Sur les agents et les outils.** La spécification du Model Context Protocol,
sur `modelcontextprotocol.io`, pour le détail du transport par tubes et du
format des messages. Les journaux de session d'un agent de développement, qui
montrent mieux que toute autre lecture ce que l'environnement texte permet
réellement, et qui sont eux aussi du texte.

**Sur le verrouillage technologique.** Les travaux de Paul David et de Brian
Arthur sur les standards et les rendements croissants d'adoption, pour le
cadre théorique ; la disposition QWERTY pour l'exemple classique.

---

## Note de production

Ce chapitre est un brouillon, et il diffère des précédents : il argumente au
lieu de décrire, et contient donc moins d'exemples exécutables et plus
d'affirmations à défendre.

**Exécutés et vérifiés** sur la machine de rédaction : les commandes de
vérification d'environnement de la section *Vérifier plutôt que mémoriser*,
les exemples de pipeline de la section *La composition n'est pas en cause*
qui n'utilisent que `find`, `xargs`, `jq` et `column`, et les commandes `git`
de la section *La traçabilité*.

**Donnés d'après la documentation**, non exécutés : les exemples DuckDB et
Ansible de la section *La composition n'est pas en cause*, et les commandes
`ImageMagick`, `ffmpeg` et `exiftool` de la section *Les limites du texte* ;
aucun de ces outils n'est installé dans le conteneur de rédaction.

**Points à vérifier** avant publication :

- l'état et le numéro de version de la spécification du Model Context
  Protocol, et la formulation exacte de son transport local ; le modèle qui a
  aidé à la rédaction a des connaissances arrêtées à mai 2026, et ce
  point évolue vite ;
- la syntaxe `read_csv('/dev/stdin')` de DuckDB, et le comportement de
  `COPY … TO '/dev/stdout'` dans la version courante ;
- l'exactitude de l'affirmation selon laquelle le transport local du protocole
  est un processus enfant parlant par tubes ;
- la disponibilité du *Unix-Haters Handbook* en PDF libre, et l'URL ;
- les références aux travaux de Paul David et Brian Arthur, à citer
  correctement ou à retirer.

**Décisions de rédaction à confirmer avec l'auteur :**

- la section *Les limites du texte* contredit explicitement l'affirmation
  absolue de la section *L'inventaire, par domaine*. Il faut soit corriger
  cette dernière, soit y ajouter un renvoi au présent chapitre. La seconde solution est préférable : elle garde la
  force de l'affirmation là où elle est vraie, et annonce la nuance.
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
2. les trois modèles d'agent comparés sur la traçabilité : clics, appels
   d'API, commandes et fichiers ; ce que chacun laisse derrière lui ;
3. le déplacement de la valeur : un axe « écrire la commande » qui s'effondre,
   un axe « juger la commande » qui monte.
