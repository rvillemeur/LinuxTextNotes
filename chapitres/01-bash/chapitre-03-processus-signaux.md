# Chapitre 3 — Processus, orchestration et signaux

> Brouillon de rédaction. Ce fichier est la source de travail du chapitre ;
> la conversion vers `index.mom` (groff `-mom`) viendra ensuite.

Une fois la commande lancée, il reste trois étapes : la surveiller,
l'enchaîner avec d'autres, et nettoyer derrière elle. Le chapitre se termine
sur les limites de bash.

---

## 3.1 Étape 6 : les processus et le contrôle des tâches

Devant un clavier, on gère souvent plusieurs travaux à la fois : lancer une
compilation, la mettre de côté, ouvrir un éditeur, revenir à la compilation.
Cette section ne sert presque pas dans un script, où le contrôle des tâches
est désactivé par défaut.

### Lancer en arrière-plan

```bash
commande_longue &            # lance et rend la main immédiatement
echo "$!"                    # PID du dernier processus lancé en arrière-plan
jobs                         # lister les tâches de ce shell
jobs -l                      # avec les PID
```

Une **tâche** (*job*) est une notion du shell, distincte du processus : un
pipeline entier est une seule tâche, même s'il compte quatre processus. On la
désigne par `%n` :

```bash
fg %1          # ramener la tâche 1 au premier plan
bg %1          # la relancer en arrière-plan
kill %1        # la terminer
fg             # la plus récente (celle marquée « + » par jobs)
```

### Suspendre et reprendre

| Touche | Signal | Effet |
|---|---|---|
| <kbd>Ctrl-C</kbd> | `SIGINT` | demande d'interruption |
| <kbd>Ctrl-Z</kbd> | `SIGTSTP` | suspension |
| <kbd>Ctrl-\\</kbd> | `SIGQUIT` | arrêt avec image mémoire |
| <kbd>Ctrl-D</kbd> | *aucun* | fin de fichier sur l'entrée standard |

<kbd>Ctrl-D</kbd> n'est pas un signal : c'est le caractère de fin de fichier.
Il explique un comportement souvent mal compris. Lançons `cat` sans argument :

```bash
$ cat
test ?
test ?
```

`cat` lit son entrée standard, qui est le terminal. `test ?` apparaît deux
fois parce que le terminal est en **mode canonique** : il affiche lui-même
chaque caractère tapé, et ne transmet la ligne à l'application qu'à l'appui
sur <kbd>Entrée</kbd>. Le premier `test ?` est l'écho du terminal, le second
est écrit par `cat` sur sa sortie standard, c'est-à-dire sur le même écran.
<kbd>Ctrl-D</kbd> indique la fin de fichier : `cat` cesse de lire et se
termine, et bash reprend la main. Le chapitre *Du télétype au pseudo-terminal*
détaille ces modes.

Une session ordinaire ressemble à ceci :

```bash
$ vim rapport.txt
  <Ctrl-Z>
[1]+  Stopped    vim rapport.txt
$ grep -c ERREUR journal.log
42
$ fg
  (retour dans vim)
```

### Terminer un processus

```bash
kill PID                 # envoie SIGTERM : demande polie de s'arrêter
kill -TERM PID           # identique, explicite
kill -INT PID            # équivalent de Ctrl-C
kill -HUP PID            # souvent : « relis ta configuration »
kill -KILL PID           # SIGKILL : non interceptable, dernier recours
kill -9 PID              # idem, par numéro
kill -l                  # lister les signaux
kill -0 PID              # ne tue rien : teste seulement si le PID existe
```

Les **noms** de signaux sont plus sûrs que les numéros, qui dépendent de
l'architecture. On envoie d'abord `SIGTERM`, pour laisser au programme
l'occasion de fermer ses fichiers et de nettoyer, puis `SIGKILL` seulement
s'il ne répond pas : ce dernier ne peut pas être intercepté et ne laisse rien
nettoyer.

```bash
pkill -f 'python mon_script'      # par motif de ligne de commande
pgrep -a nginx                    # lister avant de tuer
```

### Attendre

```bash
tache1 & tache2 & tache3 &
wait                     # attendre que toutes finissent
wait "$pid"              # attendre une en particulier, et récupérer son code
wait -n                  # attendre la première qui finit (bash 4.3+)
```

C'est le mécanisme du parallélisme simple en shell :

```bash
# Traiter en parallèle, avec un plafond
max=4
for fichier in *.log; do
    traiter "$fichier" &
    while (( $(jobs -rp | wc -l) >= max )); do wait -n; done
done
wait
```

### Après la fermeture du terminal

Quand un terminal se ferme, le noyau envoie `SIGHUP` (*hang up*, un héritage
direct des modems) au shell qui dirige la session et au groupe de premier
plan. Le shell relaie ensuite le signal à chacune de ses tâches, et les
tâches en arrière-plan meurent avec lui. Trois commandes permettent d'y échapper :

```bash
nohup commande_longue &          # ignore SIGHUP, journalise dans nohup.out
commande_longue & disown         # retire la tâche de la table du shell
disown -h %1                     # la garde listée mais la protège de SIGHUP

setsid commande_longue           # nouvelle session, détachée du terminal
systemd-run --user commande      # confiée à systemd
```

Pour un travail qu'on veut retrouver, `tmux` ou `screen` sont de meilleures
réponses : ils conservent la session entière, interactive, et permettent de
s'y rebrancher. Le chapitre *Du télétype au pseudo-terminal* y revient.

### `coproc`

Une **co-routine** est un processus lancé en arrière-plan dont bash conserve
les deux extrémités du tube, ce qui permet un dialogue dans les deux sens.

```bash
coproc BC { bc -l; }
echo "4 * a(1)" >&"${BC[1]}"
read -r pi <&"${BC[0]}"
echo "$pi"                     # 3.14159265358979323844
```

C'est rarement nécessaire, mais c'est le seul moyen, en bash pur, de maintenir
une conversation avec un processus persistant.

---

## 3.2 Étape 7 : l'orchestration

Dans un script, personne n'est devant l'écran : bash décide seul de la suite,
d'après le résultat de chaque commande.

### Décider : le code de retour comme booléen

Il n'y a pas de type booléen dans le shell. La condition d'un `if` est **une
commande dont on regarde le code de retour**, et zéro vaut vrai.

```bash
if grep -q "motif" fichier; then
    echo "trouvé"
fi
```

Il n'y a ni crochets ni parenthèses dans cette écriture : `grep` *est* la
condition. `[` et `[[` ne font pas partie de la syntaxe de `if` : ce sont des
commandes de test, que `if` traite comme n'importe quelle autre.

```bash
commande1 && commande2       # commande2 seulement si commande1 réussit
commande1 || commande2       # commande2 seulement si commande1 échoue
! commande                   # inverse le code de retour
```

Quelques idiomes courants :

```bash
[[ -f config.ini ]] || { echo "config absente" >&2; exit 1; }
mkdir -p "$rep" && cd "$rep"
grep -q motif fichier || echo "absent"
```

`&&` et `||` ont la même priorité et s'évaluent de gauche à droite :
`a && b || c` n'est pas un « si-alors-sinon », et `c` s'exécute aussi si `b` échoue.
Pour un vrai choix, il faut un `if`.

### `test`, `[` et `[[`

Trois formes coexistent, pour des raisons historiques.

`test` et `[` sont des **commandes** (internes à bash, mais calquées sur les
programmes `/bin/test` et `/bin/[`). `[[ ]]` est une **construction
syntaxique** propre à bash, reprise de `ksh`, et elle apporte plusieurs
améliorations qui en font le meilleur choix dans un script bash.

Comme `[[` est traité par l'analyseur syntaxique, il échappe au découpage en
mots : les chaînes vides et celles qui contiennent des espaces y sont traitées
correctement sans guillemets. Avec `[`, il faut écrire `if [ -f "$fichier"
]` ; avec `[[`, `if [[ -f $fichier ]]` suffit.

Pour la même raison, `[[` accepte `&&` et `||` pour combiner des tests, et `<`
et `>` pour comparer des chaînes. `[` ne le peut pas : c'est une commande
ordinaire, et le shell intercepte `&&`, `||`, `<` et `>` avant de lui
transmettre ses arguments.

`[[` dispose enfin de l'opérateur `=~` pour les expressions régulières. Là où `[`
imposait `if [ "$reponse" = y -o "$reponse" = yes ]`, on écrit :

```bash
if [[ $reponse =~ ^y(es)?$ ]]; then … fi
```

Les groupes capturés sont en outre disponibles dans `BASH_REMATCH` :
`${BASH_REMATCH[1]}` vaudrait `es` si l'utilisateur avait tapé `yes` en
entier.

`[[` accepte aussi les motifs du *globbing*, par exemple pour reconnaître
plusieurs façons de taper « oui » :

```bash
if [[ $reponse = y* ]]; then … fi
```

Ces constructions sont propres à bash : un script qui les utilise doit
commencer par `#!/usr/bin/env bash`.

**Comparaison de chaînes** :

```bash
[[ a > b ]] || echo "a ne vient pas après b"
[[ az < za ]] && echo "az vient avant za"
[[ a = a ]]  && echo "a égale a"
[[ a != b ]] && echo "a est différent de b"
[[ -z $s ]]  && echo "chaîne vide"
[[ -n $s ]]  && echo "chaîne non vide"
```

Attention : dans `[[ ]]`, `=` compare la partie gauche à un **motif**, et non
à un texte littéral. `[[ $f = *.txt ]]` teste un motif ; `[[ $f = "*.txt" ]]`
compare au texte exact.

**Comparaison d'entiers** :

```bash
[[ 5 -gt 10 ]] || echo "5 n'est pas supérieur à 10"
[[ 8 -lt 9 ]]  && echo "8 est inférieur à 9"
[[ 3 -ge 3 ]]  && echo "supérieur ou égal"
[[ 3 -le 8 ]]  && echo "inférieur ou égal"
[[ 5 -eq 05 ]] && echo "5 égale 05"
[[ 6 -ne 20 ]] && echo "6 est différent de 20"

# Ou, plus lisible pour des nombres, la commande arithmétique
(( 5 > 3 )) && echo "oui"
```

**Tests sur les fichiers** :

| Test | Vrai si |
|---|---|
| `-e` | le fichier existe |
| `-f` | c'est un fichier ordinaire (ni répertoire, ni périphérique) |
| `-d` | c'est un répertoire |
| `-s` | le fichier n'est pas vide |
| `-r`, `-w`, `-x` | lisible, inscriptible, exécutable (pour l'utilisateur courant) |
| `-h`, `-L` | c'est un lien symbolique |
| `-p` | c'est un tube nommé |
| `-S` | c'est une socket |
| `-b`, `-c` | périphérique bloc, périphérique caractère |
| `-t` | le descripteur est associé à un terminal |
| `-O`, `-G` | l'utilisateur courant est propriétaire ; le groupe est le sien |
| `-u`, `-g`, `-k` | bits setuid, setgid, sticky |
| `-N` | modifié depuis sa dernière lecture |
| `f1 -nt f2` | `f1` est plus récent que `f2` |
| `f1 -ot f2` | `f1` est plus ancien que `f2` |
| `f1 -ef f2` | les deux sont des liens physiques vers le même fichier |
| `!` | inverse le test |

`[[ -t 1 ]]` teste si la sortie standard est un terminal. C'est ainsi qu'un
programme décide d'activer ou non la couleur, et c'est pourquoi `ls | cat`
n'affiche pas de couleurs.

**Groupement et combinaisons** :

```bash
[[ -n $var && -f $var ]] && echo "$var est un fichier"
[[ -b $var || -c $var ]] && echo "$var est un périphérique"
[[ $var = img* && ($var = *.png || $var = *.jpg) ]] && echo "image img*"
[[ $(LC_ALL=C date +'%a %d') = "Fri 13" ]] && echo "vendredi 13 !"
```

La dernière ligne contient un piège qui reviendra plusieurs fois : comparer
une date à du texte oblige à fixer la locale. Sans `LC_ALL=C`, `date` écrit
`ven. 13 nov. 2026` sur une machine française et `Fri 13 Nov 2026` sur une
machine anglaise, et le test ne fonctionne que sur la machine où il a été
écrit. On fixe donc le format avec `LC_ALL=C`, et on compare à `Fri`, la seule
valeur sur laquelle on puisse compter. Le message, lui, reste en français.

### Les structures de contrôle

**Conditionnelle.**

```bash
if [[ -f $fichier ]]; then
    traiter "$fichier"
elif [[ -d $fichier ]]; then
    echo "c'est un répertoire" >&2
else
    echo "introuvable" >&2
fi
```

**Sélection sur motif**, souvent plus lisible qu'une cascade de `if` :

```bash
case "$1" in
    start|démarrer)  demarrer ;;
    stop)            arreter ;;
    re*)             redemarrer ;;        # motif glob
    '')              usage; exit 2 ;;
    *)               echo "inconnu : $1" >&2; exit 2 ;;
esac
```

**Boucles.**

```bash
for f in *.txt; do          # sur une liste de mots
    echo "$f"
done

for i in {1..10}; do …; done
for (( i = 0; i < 10; i++ )); do …; done    # forme C

for arg in "$@"; do …; done          # sur les arguments, guillemets obligatoires

while read -r ligne; do …; done < fichier      # lecture ligne à ligne
until ping -c1 -W1 serveur &>/dev/null; do sleep 1; done   # attendre
```

**Menu interactif.**

```bash
select choix in pomme poire quitter; do
    [[ $choix = quitter ]] && break
    echo "choisi : $choix"
done
```

**Sortir d'une boucle.**

```bash
break      # sortir de la boucle
continue   # passer à l'itération suivante
break 2    # sortir de deux niveaux de boucles
```

Dans la forme correcte de la lecture ligne à ligne, chaque élément évite un
piège :

```bash
while IFS= read -r ligne; do
    printf '%s\n' "$ligne"
done < fichier
```

`IFS=` empêche le rognage des espaces en début et fin de ligne. `-r` empêche
l'interprétation des contre-obliques. Et la redirection, plutôt qu'un
`cat fichier |`, évite le sous-shell.

Dernier détail : si la dernière ligne du fichier n'est pas terminée par un
retour à la ligne, `read` renvoie un code non nul tout en ayant rempli la
variable, et la boucle perd cette ligne. Pour la garder :

```bash
while IFS= read -r ligne || [[ -n $ligne ]]; do …; done < fichier
```

### Les fonctions

```bash
mon_outil() {
    local source="$1"          # local : indispensable
    local -i compteur=0
    local resultat

    [[ -f $source ]] || { echo "Erreur : $source introuvable" >&2; return 1; }

    resultat=$(traitement "$source")
    printf '%s\n' "$resultat"      # les données sortent par stdout
    return 0                       # l'état sort par le code de retour
}

if valeur=$(mon_outil fichier.txt); then
    echo "ok : $valeur"
fi
```

**La portée est globale par défaut.** Une variable affectée dans une fonction
modifie la variable globale. Seul `local` limite la variable à la fonction.

```bash
f() {
    x=10          # modifie la variable globale !
    local y=20    # locale à la fonction
}
```

La portée de bash est en outre *dynamique* et non lexicale : une variable
`local` est visible dans les fonctions appelées depuis celle qui l'a déclarée.
C'est pratique, et parfois déroutant.

**`return` renvoie un code, pas une valeur.** Un code de retour est un entier
entre 0 et 255. Pour renvoyer des données, la fonction les écrit sur sa sortie
standard, et l'appelant les capture.

```bash
# Mauvais : passer par une variable globale
calculer() { resultat=$((2 + 2)); }

# Bien : stdout pour les données, return pour l'état
calculer() { echo $((2 + 2)); }
valeur=$(calculer)
```

**Les arguments sont ceux de la fonction.** Dans une fonction, `$1`, `$@`,
`$#` désignent les arguments de la fonction, non ceux du script. `$0` reste le
nom du script.

### Les arguments du script

Pour beaucoup de scripts, la principale entrée, voire la seule, est l'ensemble
des arguments reçus sur la ligne de commande. Ils sont placés dans les
**paramètres positionnels** : un tableau de chaînes indexé numériquement (en
shell POSIX, c'est même le seul tableau disponible). Le premier s'appelle
`$1`, le deuxième `$2`, et ainsi de suite. Au-delà du neuvième, les accolades
sont obligatoires : `${10}`, `${11}`. On en a rarement besoin, parce qu'il
existe de meilleures façons de les traiter en bloc.

```bash
echo "$0"       # nom du script
echo "$#"       # nombre d'arguments
echo "$1"       # premier argument
echo "$@"       # tous, comme mots distincts — toujours entre guillemets
echo "$*"       # tous, fusionnés en une chaîne
```

`shift` supprime le premier paramètre : `$2` devient `$1`, `$3` devient `$2`,
et ainsi de suite. Cela permet d'écrire une boucle qui traite indéfiniment
`$1`.

```bash
# Traitement manuel des options
while [[ $# -gt 0 ]]; do
    case "$1" in
        -v|--verbose)  verbeux=1; shift ;;
        -o|--output)   sortie="$2"; shift 2 ;;
        --)            shift; break ;;
        -*)            echo "option inconnue : $1" >&2; exit 2 ;;
        *)             break ;;
    esac
done
# Ce qui reste dans "$@" est présumé être des noms de fichiers
```

En pratique, on combine ces techniques. Une boucle traite `$1` tant qu'il
commence par `-`, ce qui règle les options ; une fois les options consommées,
tout ce qui reste dans `"$@"` est considéré comme un nom de fichier à traiter.

`getopts` fait le même travail pour les options courtes, de façon plus
compacte, mais ne gère pas les options longues :

```bash
while getopts ":vo:" opt; do
    case "$opt" in
        v)  verbeux=1 ;;
        o)  sortie="$OPTARG" ;;
        \?) echo "option inconnue : -$OPTARG" >&2; exit 2 ;;
        :)  echo "-$OPTARG attend un argument" >&2; exit 2 ;;
    esac
done
shift $((OPTIND - 1))
```

> **Note.** Quand nous concevons nous-mêmes le flux de données d'un script, la
> forme des entrées dépend de ce qu'elles contiennent. Pour transmettre des
> noms de fichiers, les arguments conviennent bien : chacun arrive comme un
> mot séparé, espaces comprises.

### Lire des données

```bash
read -r ligne                       # une ligne depuis stdin
read -rp "Votre nom : " nom         # avec invite
read -rs -p "Mot de passe : " mdp   # sans écho
read -rt 5 reponse                  # avec délai d'attente
read -rn 1 touche                   # un seul caractère

read -ra champs <<< "a:b:c"         # dans un tableau (IFS s'applique)
IFS=: read -r user _ uid _ <<< "$ligne_passwd"   # découpage ciblé

mapfile -t lignes < fichier         # tout le fichier dans un tableau
readarray -t lignes < fichier       # synonyme
```

Sans `-r`, `read` interprète les contre-obliques et altère les données : on
l'ajoute donc presque toujours.

### Le filet de sécurité : `set -euo pipefail`

```bash
#!/usr/bin/env bash
set -euo pipefail
```

- `#!/usr/bin/env bash` cherche `bash` dans `PATH` au lieu de supposer
  `/bin/bash`, ce qui sert sur les BSD, où bash n'est pas dans `/bin`, et sur
  macOS, où le bash du système est ancien.
- `set -e` arrête le script à la première commande qui échoue.
- `set -u` provoque une erreur si une variable non définie est utilisée, ce
  qui attrape les fautes de frappe.
- `set -o pipefail` fait échouer un tube si n'importe laquelle de ses étapes
  échoue ; sans cela, seul le code de la dernière compte.

Ces trois options sont le minimum pour un script qui doit tourner sans
surveillance. `set -e`, en particulier, a des comportements qu'il faut
connaître.

#### Pourquoi `set -e` ne suffit pas

`set -e` devait apporter au shell une « détection automatique des erreurs » :
arrêter le script dès qu'une erreur survient, pour éviter d'écrire `|| exit 1`
après chaque commande importante. En pratique, cela fonctionne mal.

Dans un shell, l'essentiel du travail est fait par des programmes externes. Le
shell ne peut pas savoir si l'un d'eux a rencontré ce qu'il considère comme
une erreur, ni, s'il le savait, si cette erreur justifie d'interrompre tout le
script.

La seule information qu'un programme externe transmet au shell est un code de
sortie : par convention, 0 pour le succès, autre chose pour « une erreur
quelconque ». Le shell Bourne a donc reçu une option qui vérifie le code de
sortie de chaque commande et arrête le script dès que l'un d'eux est non nul :
c'est `set -e`.

Mais beaucoup de commandes renvoient un code non nul alors qu'il n'y a pas
d'erreur. Par exemple :

```bash
if [ -d /foo ]; then …; else …; fi
```

Si le répertoire n'existe pas, `[` renvoie un code non nul, et le script ne
doit évidemment pas s'arrêter : la branche `else` est là pour ça. Les
implémenteurs ont donc ajouté des règles spéciales : les commandes qui font
partie d'un test `if` sont exemptées, de même que les commandes d'un tube,
sauf la dernière.

Ces règles sont compliquées, et elles laissent passer des cas très simples.
Elles changent aussi d'une version de bash à l'autre, bash cherchant à suivre
une définition POSIX elle-même peu claire. Dans un sous-shell, le comportement
dépend en plus du mode POSIX.

`set -e` reste utile, mais il ne remplace pas une vérification explicite là où
une erreur compte. Les cas à connaître :

```bash
# grep qui ne trouve rien est un échec : le script s'arrête
grep -q "motif" fichier

# Formes correctes
if grep -q "motif" fichier; then echo "trouvé"; fi
grep -q "motif" fichier || true

# Une affectation depuis une substitution masque l'échec avec local/declare
local v=$(commande_qui_echoue)     # le code de retour est celui de « local » !
local v
v=$(commande_qui_echoue)           # correct : l'échec est vu

# (( )) renvoie 1 quand le résultat est 0
(( compteur = 0 ))                 # « échec » → arrêt du script
(( compteur = 0 )) || true
```

`trap … ERR` indique où l'erreur s'est produite :

```bash
set -Eeuo pipefail      # -E : les fonctions héritent du trap ERR
trap 'echo "Échec ligne $LINENO : $BASH_COMMAND" >&2' ERR
```

---

## 3.3 Étape 8 : les signaux et le nettoyage

Reste à prévoir ce qui se passe quand un script est interrompu : un
<kbd>Ctrl-C</kbd>, un `kill`, une erreur au milieu du travail, alors qu'un
fichier temporaire ou un verrou est encore en place.

### Les signaux

Un **signal** est une notification asynchrone envoyée à un processus par le
noyau ou par un autre processus. C'est le mécanisme de communication le plus
simple d'Unix, et le plus ancien.

| Signal | Numéro usuel | Origine typique | Interceptable |
|---|---|---|---|
| `SIGHUP` | 1 | terminal fermé ; « relis ta configuration » | oui |
| `SIGINT` | 2 | <kbd>Ctrl-C</kbd> | oui |
| `SIGQUIT` | 3 | <kbd>Ctrl-\\</kbd> | oui |
| `SIGKILL` | 9 | `kill -9` | **non** |
| `SIGTERM` | 15 | `kill` sans option ; arrêt du système | oui |
| `SIGSTOP` | 19 | suspension forcée | **non** |
| `SIGTSTP` | 20 | <kbd>Ctrl-Z</kbd> | oui |
| `SIGCONT` | 18 | `fg`, `bg` | oui |
| `SIGPIPE` | 13 | écriture dans un tube dont le lecteur est parti | oui |
| `SIGUSR1`, `SIGUSR2` | 10, 12 | à l'usage de l'application | oui |

Les numéros dépendent de l'architecture, d'où l'usage des noms.

`SIGKILL` et `SIGSTOP` ne peuvent être ni interceptés, ni ignorés : le noyau
garantit ainsi qu'un processus peut toujours être arrêté. En contrepartie, un
processus tué par `SIGKILL` ne nettoie rien : ses fichiers temporaires
restent, ses verrous aussi.

`SIGPIPE` explique un comportement courant : `yes | head -3` se termine
proprement parce que `yes`, à la première écriture après la mort de `head`,
reçoit `SIGPIPE` et meurt. Ce comportement est voulu : il permet aux pipelines
de s'arrêter sans que l'amont tourne indéfiniment.

### `trap`

`trap` installe un gestionnaire : une commande exécutée à la réception d'un
signal.

```bash
trap 'commande' SIGNAL…
trap -p               # lister les trappes installées
trap - SIGNAL         # réinitialiser au comportement par défaut
trap '' SIGNAL        # ignorer le signal
```

Bash ajoute quatre pseudo-signaux, qui ne viennent pas du noyau :

| Pseudo-signal | Déclenchement |
|---|---|
| `EXIT` | toute sortie du script, quelle qu'en soit la cause |
| `ERR` | une commande renvoie un code non nul (selon les règles de `set -e`) |
| `DEBUG` | avant chaque commande simple |
| `RETURN` | au retour d'une fonction ou d'un `source` |

`EXIT` est de loin le plus utile des quatre.

### Nettoyer avant de sortir

```bash
tmpfile=$(mktemp)
trap 'rm -f "$tmpfile"' EXIT

# Le fichier temporaire est supprimé même en cas d'erreur ou de Ctrl-C
```

`EXIT` se déclenche à toute sortie du script : normale, sur erreur ou sur
signal intercepté. C'est ce qu'il faut pour supprimer les fichiers temporaires
et libérer les verrous ou toute autre ressource.

La forme complète, pour un script qui crée plusieurs ressources :

```bash
#!/usr/bin/env bash
set -euo pipefail

tmpdir=$(mktemp -d)
verrou="/var/lock/monapp.lock"

nettoyer() {
    local code=$?                  # capturer AVANT toute autre commande
    rm -rf "$tmpdir"
    rm -f "$verrou"
    (( code != 0 )) && echo "Interrompu (code $code)" >&2
    return "$code"
}
trap nettoyer EXIT
trap 'echo "Interruption demandée" >&2; exit 130' INT TERM

# … corps du script …
```

Quelques précautions évitent des erreurs fréquentes :

**Capturer `$?` en première ligne du gestionnaire.** La moindre commande
l'écrase, `echo` compris.

**Rendre le nettoyage idempotent.** Il peut être appelé plus d'une fois, par
exemple une fois pour `INT` et une fois pour `EXIT`. `rm -f` et `rm -rf` ne
protestent pas sur un fichier absent ; une suppression plus élaborée doit
vérifier.

**Ne pas supposer que les variables sont définies.** Une interruption précoce
peut déclencher `EXIT` avant que `tmpdir` n'ait une valeur. Avec `set -u`, le
gestionnaire échoue alors lui-même. On écrit donc `rm -rf "${tmpdir:-}"`, ou
on installe le `trap` après l'affectation.

**Terminer avec le bon code.** Un processus tué par le signal N doit sortir
avec 128 + N (130 pour `SIGINT`). Les outils qui appellent le script comptent
sur cette convention pour distinguer une interruption d'un échec.

Enfin, un `trap` ne s'exécute pas au milieu d'une commande externe bloquante :
bash attend la fin de la commande en cours avant de traiter le signal. Un
script en plein `sleep 300` ne réagit pas immédiatement à un `kill` qui lui
est adressé.
Quand la réactivité compte, on lance la commande longue en arrière-plan et on
l'attend avec `wait`, qui est, lui, interrompu par un signal.

---

## 3.4 Récapitulatif des bonnes pratiques

Cette section réunit les recommandations des trois chapitres consacrés à bash.

### En-tête

```bash
#!/usr/bin/env bash
set -euo pipefail
IFS=$'\n\t'          # optionnel : IFS restreint, pour un découpage plus sûr
export LC_ALL=C.UTF-8
```

### Variables

Protéger les expansions par des guillemets :

```bash
# Mal
rm $fichier
cp $src $dst

# Bien
rm "$fichier"
cp "$src" "$dst"
```

Conventions de nommage :

| Portée | Convention | Exemple |
|---|---|---|
| variables d'environnement | MAJUSCULES | `DATABASE_URL` |
| variables du script | minuscules | `nb_lignes` |
| variables de fonction | `local` + minuscules | `local resultat` |

Les majuscules sont à éviter pour les variables internes : elles risquent
d'écraser `PATH`, `HOME` ou `IFS`.

### Fichiers et chemins

```bash
# Toujours mktemp, jamais un nom fixe
tmpfile=$(mktemp)
tmpdir=$(mktemp -d)
trap 'rm -rf "$tmpfile" "$tmpdir"' EXIT
```

Un nom fixe comme `/tmp/monscript.tmp` ouvre une vulnérabilité par lien
symbolique et casse dès que deux instances tournent en parallèle.

```bash
# Répertoire du script lui-même
SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
config="$SCRIPT_DIR/config.ini"

# Fichiers dont le nom commence par un tiret
rm *               # un fichier nommé « -rf » devient une option
rm -- *            # « -- » marque la fin des options
```

### Sécurité

```bash
# Ne jamais eval des données externes
eval "commande=$entree"      # si entree contient $(rm -rf ~), c'est exécuté

# Alternative : un tableau pour les arguments dynamiques
args=()
args+=(--port "$port")
args+=(--host "$hote")
commande "${args[@]}"

# Valider avant d'utiliser
[[ $nom_fichier =~ ^[a-zA-Z0-9._-]+$ ]] || exit 1
```

### Débogage

```bash
bash -n script.sh        # vérifier la syntaxe sans exécuter
bash -x script.sh        # tracer l'exécution
shellcheck script.sh     # analyse statique

set -x                   # activer la trace dans le script
commande_suspecte
set +x

# Une trace lisible
export PS4='+ ${BASH_SOURCE##*/}:${LINENO}: ${FUNCNAME[0]:-main}: '
```

### La liste de contrôle

- [ ] shebang `#!/usr/bin/env bash`
- [ ] `set -euo pipefail` en tête
- [ ] toutes les expansions protégées par des guillemets
- [ ] fichiers temporaires par `mktemp`, avec `trap … EXIT`
- [ ] messages d'erreur sur `stderr` (`>&2`)
- [ ] codes de sortie significatifs (0, 1, 2, 128+N)
- [ ] `shellcheck` ne remonte aucun avertissement
- [ ] testé avec des noms de fichiers contenant des espaces et des accents
- [ ] testé avec `LANG=C` si le script manipule du texte non ASCII

---

## 3.5 Les limites de bash

Comme le rappelle le chapitre *Le shell et la session*, bash est un langage
d'**ordonnancement de commandes**, et non un langage généraliste comme Java ou
Python. C'est ainsi qu'il faut évaluer ses forces et ses faiblesses : on ne
lui demande pas de calculer, mais de faire travailler d'autres programmes.

### Ce que bash fait mieux

Bash sert d'abord à assembler des programmes spécialisés. Un enchaînement
comme :

```bash
grep ERREUR journal | cut -d' ' -f4 | sort | uniq -c | sort -rn
```

tient en une ligne, là où Python demanderait une vingtaine de lignes. Bash n'y
fait aucun calcul : il relie des outils qui font le travail.

Il a aussi d'autres avantages :

- **L'interactivité.** Le shell sert lui-même de boucle d'évaluation
  interactive (REPL). On construit le pipeline commande par commande, on voit
  le résultat de chaque étape, puis la ligne devient un script sans traduction
  ni cycle éditer-compiler-exécuter.
- **La disponibilité.** Bash est présent presque partout, sans environnement
  d'exécution ni bibliothèque à installer. Pour l'amorçage d'un système,
  l'administration, les conteneurs ou l'intégration continue, cela compte
  beaucoup.
- **L'accès direct au système.** Processus, redirections, descripteurs de
  fichiers, signaux, codes de retour, contrôle des tâches : bash manipule
  directement ces notions, là où un langage généraliste passe par des
  bibliothèques.

### Ses limites

Elles apparaissent toutes dès qu'on lui demande de faire le travail lui-même
au lieu de l'ordonnancer.

- **Des types et des structures de données minimaux.** Tout est chaîne. Les
  tableaux existent, et les tableaux associatifs depuis bash 4, mais ils ne
  s'imbriquent pas : impossible de représenter directement des données
  structurées. Pour du JSON, il faut `jq`.
- **Une arithmétique limitée.** `$(( ))` ne connaît que les entiers ; pour les
  nombres à virgule, il faut `bc` ou `awk`.
- **Les guillemets et le découpage en mots.** C'est la première source de bugs :
  entre `rm $fichier` et `rm "$fichier"`, il suffit d'une espace dans un nom
  ou d'un motif mal protégé pour que le comportement change sans
  avertissement.
- **Une gestion d'erreurs sommaire.** Codes de retour, `set -e` et ses
  exceptions, `trap` : ni exceptions au sens des langages généralistes, ni
  pile d'appels, et un débogage laborieux.
- **Un mauvais passage à l'échelle.** Au-delà de cent à deux cents lignes, un
  script devient difficile à lire, à tester et à maintenir : pas de modules,
  pas de véritables espaces de noms, des fonctions qui ne « retournent » que
  par la sortie standard ou un code, peu d'outils de test.
- **La lenteur du calcul.** Chaque appel de commande coûte un `fork()`. Une
  boucle qui lance un sous-processus à chaque itération est plus lente de
  plusieurs ordres de grandeur qu'un langage compilé, et même que Python.
- **Une portabilité en trompe-l'œil.** bash, POSIX `sh` et `dash` ne se
  comportent pas de la même façon, pas plus que les versions GNU et BSD de
  `sed`, `date` ou `readlink`. Un script qui fonctionne sur une machine doit
  être essayé sur les autres.

### Quand changer d'outil

En pratique, quand un script dépasse la centaine de lignes, ou qu'il lui faut
des tableaux d'enregistrements, de l'arithmétique sérieuse ou une vraie
gestion d'erreurs, il vaut mieux le réécrire dans un langage généraliste. Bash
convient tant que la tâche consiste à *ordonnancer des programmes existants*
autour de flux de texte ; on passe à `awk`, Perl ou Python dès qu'il faut de
la *logique* et des *données structurées*.

### Bash ou `sh` ?

Avec `#!/bin/sh` en première ligne, les extensions de bash sont interdites.
Sur Debian et Ubuntu, `/bin/sh` est `dash`, qui n'en accepte aucune.

| Fonctionnalité | Spécifique à bash |
|---|---|
| tableaux `()` | oui |
| `[[ ]]` | oui |
| `$'…'` | oui |
| substitution de processus `<()` | oui |
| arithmétique `(( ))` | oui |
| chaîne en place `<<<` | oui |
| `declare` | oui |
| `local` | disponible partout en pratique, hors POSIX stricto sensu |
| documents en place `<<`, `<<-` | **non** (POSIX) |

On choisit donc `#!/usr/bin/env bash` dès qu'on utilise l'une de ces
fonctionnalités, et `#!/bin/sh` seulement quand la portabilité est un
objectif, en vérifiant alors le script avec `shellcheck -s sh`.

Ces limites sont connues depuis longtemps, et bash ne les a pas corrigées. Il
n'a jamais eu à rivaliser avec Python sur le calcul, seulement à lancer
Python, `awk` ou `jq` quand il le fallait. C'est pourquoi on le trouve encore
partout où il s'agit d'enchaîner des programmes : scripts de démarrage,
recettes d'intégration continue, `Containerfile`, et la plupart des commandes
qu'un agent logiciel lance sur une machine.

---

## Pour aller plus loin

**Références normatives**

- Le manuel GNU Bash : <https://www.gnu.org/software/bash/manual/>
- La page de manuel : `man bash`, et `help` pour les commandes internes
- POSIX, *Shell Command Language* :
  <https://pubs.opengroup.org/onlinepubs/9799919799/utilities/V3_chap02.html>

**Guides de qualité**

- Greg's Wiki, et en particulier *BashGuide*, *BashFAQ* et *BashPitfalls* :
  <https://mywiki.wooledge.org/>, la meilleure source sur les pièges du shell
- *Advanced Bash-Scripting Guide* : <https://tldp.org/LDP/abs/html/>, exhaustif,
  mais à lire avec prudence, car certains exemples sont datés
- `shellcheck` : <https://www.shellcheck.net/>

**Livres**

- Brian W. Kernighan et Rob Pike, *The Unix Programming Environment*,
  Prentice Hall, 1984. L'ancêtre direct de cette partie, et le livre qui a
  fixé la façon d'en parler : le shell présenté comme un ordonnanceur de
  commandes, les filtres, puis la construction d'outils complets. Les exemples
  sont en `sh` et non en bash, et c'est instructif : presque tout fonctionne
  encore tel quel, et ce qui a changé se voit d'un coup d'œil.
- Dale Dougherty et Tim O'Reilly, *Unix Text Processing*, Hayden Books, 1987.
  Pour la suite du parcours plutôt que pour le shell lui-même : il mène la
  chaîne du texte jusqu'au document imprimé. La partie consacrée à groff le
  détaille, et sa version 1.0 est librement distribuable.
- Vincent Lozano, *Unix. Pour aller plus loin avec la ligne de commande*,
  Framabook, 2010. Un livre libre en français, écrit pour qui découvre Unix :
  le shell, la boîte à outils, mais aussi le réseau, le développement en C et
  la documentation. Une bonne entrée en matière avant cette partie.

**Les outils que bash ordonnance**

- GNU Coreutils : <https://www.gnu.org/software/coreutils/manual/>
- GNU Awk : <https://www.gnu.org/software/gawk/manual/>
- GNU Sed : <https://www.gnu.org/software/sed/>