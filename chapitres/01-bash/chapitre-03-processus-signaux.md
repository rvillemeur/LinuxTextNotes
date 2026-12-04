# Chapitre 3 — Processus, orchestration et signaux

> Brouillon de rédaction. Ce fichier est la source de travail du chapitre ;
> la conversion vers `index.mom` (groff `-mom`) viendra ensuite.

Les trois dernières étapes du parcours : la commande tourne, il faut la
surveiller, l'enchaîner avec d'autres et nettoyer derrière elle. Le chapitre
se termine par ce que bash sait mal faire, et par le moment où il faut en
changer.

---

## 3.1 Étape 6 — Processus et contrôle des tâches

La commande tourne. Pour l'utilisateur interactif, une nouvelle responsabilité
apparaît : gérer plusieurs travaux à la fois. Cette section n'a presque aucune
application en script — le contrôle des tâches y est désactivé par défaut.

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
Il explique un comportement souvent mal compris. Lancez `cat` sans argument :

```bash
$ cat
test ?
test ?
```

`cat` lit son entrée standard, qui est le terminal. Vous voyez `test ?` deux
fois parce que le terminal est en **mode canonique** : il affiche lui-même
chaque caractère que vous tapez, et ne transmet la ligne à l'application qu'au
moment où vous appuyez sur <kbd>Entrée</kbd>. Le premier `test ?` est l'écho
du terminal, le second est `cat` qui écrit sur sa sortie standard — le même
écran. <kbd>Ctrl-D</kbd> indique la fin de fichier, `cat` cesse de lire et se
termine, bash reprend la main. Le chapitre *Du télétype au pseudo-terminal*
détaille ces modes.

L'enchaînement typique d'une session :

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

Préférez les **noms** aux numéros : la numérotation dépend de l'architecture.
Et respectez l'escalade : `SIGTERM` d'abord, pour laisser au programme
l'occasion de fermer ses fichiers et de nettoyer ; `SIGKILL` seulement s'il ne
répond pas, car celui-là ne peut pas être intercepté et ne laisse rien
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

### Survivre à la fermeture du terminal

Quand un terminal se ferme, le noyau envoie `SIGHUP` (*hang up*, un héritage
littéral des modems) à tout le groupe de processus. Les tâches en arrière-plan
meurent avec lui. Trois réponses :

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

Mentionnons pour mémoire la **co-routine** : un processus lancé en
arrière-plan dont bash conserve les deux extrémités du tube, permettant un
dialogue bidirectionnel.

```bash
coproc BC { bc -l; }
echo "4 * a(1)" >&"${BC[1]}"
read -r pi <&"${BC[0]}"
echo "$pi"                     # 3.14159265358979323844
```

C'est rarement nécessaire, mais c'est le seul moyen, en bash pur, de maintenir
une conversation avec un processus persistant.

---

## 3.2 Étape 7 — Orchestration

Nous passons au régime *batch*. Plus personne devant l'écran : bash exécute
seul, et doit décider seul.

### Décider : le code de retour comme booléen

Il n'y a pas de type booléen dans le shell. La condition d'un `if` n'est pas
une expression, c'est **une commande dont on regarde le code de retour**. Zéro
vaut vrai.

```bash
if grep -q "motif" fichier; then
    echo "trouvé"
fi
```

Il n'y a ni crochets, ni parenthèses dans cette écriture : `grep` *est* la
condition. Comprendre cela dissipe beaucoup de confusion, car `[` et `[[` ne
sont pas une syntaxe de `if` — ce sont des commandes de test, que `if` traite
comme n'importe quelle autre.

```bash
commande1 && commande2       # commande2 seulement si commande1 réussit
commande1 || commande2       # commande2 seulement si commande1 échoue
! commande                   # inverse le code de retour

# Idiomes
[[ -f config.ini ]] || { echo "config absente" >&2; exit 1; }
mkdir -p "$rep" && cd "$rep"
grep -q motif fichier || echo "absent"
```

`&&` et `||` ont la même priorité et s'évaluent de gauche à droite : `a && b
|| c` n'est pas un « si-alors-sinon », et le `c` s'exécute aussi si `b`
échoue. Pour un vrai choix, écrivez un `if`.

### `test`, `[` et `[[`

Trois formes coexistent, pour des raisons historiques.

`test` et `[` sont des **commandes** (internes à bash, mais calquées sur les
programmes `/bin/test` et `/bin/[`). `[[ ]]` est une **construction
syntaxique** propre à bash, reprise de `ksh`, et elle apporte plusieurs
améliorations qui en font le meilleur choix dans un script bash.

Puisque `[[` est traité par l'analyseur syntaxique, il a des comportements que
`[` ne peut pas avoir. Vous n'avez plus besoin de mettre vos variables entre
guillemets comme un forcené : `[[` gère les chaînes vides et celles qui
contiennent des espaces de façon intuitive, sans que le découpage en mots
d'`IFS` entre en jeu. Avec `[`, il faut écrire `if [ -f "$fichier" ]` pour
traiter correctement une chaîne vide ou un nom contenant un espace ; avec
`[[`, les guillemets sont superflus : `if [[ -f $fichier ]]`.

Étant syntaxique, `[[` autorise aussi `&&` et `||` pour les tests booléens, et
`<` et `>` pour comparer des chaînes. `[` ne peut pas : c'est une commande
ordinaire, et `&&`, `||`, `<`, `>` ne lui sont pas transmis comme arguments —
le shell les intercepte.

Il dispose de l'opérateur `=~` pour les expressions régulières. Là où `[`
imposait `if [ "$reponse" = y -o "$reponse" = yes ]`, on écrit :

```bash
if [[ $reponse =~ ^y(es)?$ ]]; then … fi
```

Mieux : les groupes capturés sont disponibles dans `BASH_REMATCH`.
`${BASH_REMATCH[1]}` vaudrait `es` si l'utilisateur avait tapé `yes` en
entier.

La correspondance de motifs (*globbing*) vient par-dessus, gratuitement. Si
vous êtes moins regardant sur la façon de taper « oui » :

```bash
if [[ $reponse = y* ]]; then … fi
```

Gardez en tête qu'il s'agit d'une extension bash. Assurez-vous d'avoir
`#!/usr/bin/env bash` en tête de script si vous utilisez les doubles crochets.

**Comparaison de chaînes** :

```bash
[[ a > b ]] || echo "a ne vient pas après b"
[[ az < za ]] && echo "az vient avant za"
[[ a = a ]]  && echo "a égale a"
[[ a != b ]] && echo "a est différent de b"
[[ -z $s ]]  && echo "chaîne vide"
[[ -n $s ]]  && echo "chaîne non vide"
```

Attention : `=` dans `[[ ]]` fait de la **correspondance de motifs** à droite,
pas une comparaison littérale. `[[ $f = *.txt ]]` teste un motif ;
`[[ $f = "*.txt" ]]` compare au texte exact. C'est voulu, et c'est utile, mais
cela surprend.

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
| `-O`, `-G` | vous êtes propriétaire ; le groupe est le vôtre |
| `-u`, `-g`, `-k` | bits setuid, setgid, sticky |
| `-N` | modifié depuis sa dernière lecture |
| `f1 -nt f2` | `f1` est plus récent que `f2` |
| `f1 -ot f2` | `f1` est plus ancien que `f2` |
| `f1 -ef f2` | les deux sont des liens physiques vers le même fichier |
| `!` | inverse le test |

`[[ -t 1 ]]` mérite une mention : il teste si la sortie standard est un
terminal. C'est ainsi qu'un programme décide d'activer ou non la couleur — et
c'est pourquoi `ls | cat` ne colore pas sa sortie.

**Groupement et combinaisons** :

```bash
[[ -n $var && -f $var ]] && echo "$var est un fichier"
[[ -b $var || -c $var ]] && echo "$var est un périphérique"
[[ $var = img* && ($var = *.png || $var = *.jpg) ]] && echo "image img*"
[[ $(LC_ALL=C date +'%a %d') = "Fri 13" ]] && echo "vendredi 13 !"
```

La dernière ligne mérite un mot, parce qu'elle contient un piège que ce livre
rencontrera plusieurs fois. Comparer une date à du texte oblige à fixer la
locale. Sans `LC_ALL=C`, `date` écrit `ven. 13 nov. 2026` sur une machine
française et `Fri 13 Nov 2026` sur une machine anglaise, et le test ne vaut
que pour celle qui l'a vu naître. On fige donc le format avec `LC_ALL=C`, et
l'on compare à `Fri` — l'anglais n'est pas ici une préférence, c'est la seule
valeur sur laquelle on puisse compter. Le message, lui, reste en français.

### Les structures de contrôle

```bash
# Conditionnelle
if [[ -f $fichier ]]; then
    traiter "$fichier"
elif [[ -d $fichier ]]; then
    echo "c'est un répertoire" >&2
else
    echo "introuvable" >&2
fi

# Sélection sur motif — souvent plus lisible qu'une cascade de if
case "$1" in
    start|démarrer)  demarrer ;;
    stop)            arreter ;;
    re*)             redemarrer ;;        # motif glob
    '')              usage; exit 2 ;;
    *)               echo "inconnu : $1" >&2; exit 2 ;;
esac

# Boucles
for f in *.txt; do          # sur une liste de mots
    echo "$f"
done

for i in {1..10}; do …; done
for (( i = 0; i < 10; i++ )); do …; done    # forme C

for arg in "$@"; do …; done          # sur les arguments — guillemets obligatoires

while read -r ligne; do …; done < fichier      # lecture ligne à ligne
until ping -c1 -W1 serveur &>/dev/null; do sleep 1; done   # attendre

# Menu interactif
select choix in pomme poire quitter; do
    [[ $choix = quitter ]] && break
    echo "choisi : $choix"
done

break      # sortir de la boucle
continue   # passer à l'itération suivante
break 2    # sortir de deux niveaux de boucles
```

La lecture ligne à ligne correcte mérite d'être mémorisée telle quelle, car
chacun de ses éléments corrige un piège :

```bash
while IFS= read -r ligne; do
    printf '%s\n' "$ligne"
done < fichier
```

`IFS=` empêche le rognage des espaces en début et fin de ligne. `-r` empêche
l'interprétation des contre-obliques. Et la redirection, plutôt qu'un
`cat fichier |`, évite le sous-shell.

Un dernier détail : si la dernière ligne du fichier n'est pas terminée par un
retour à la ligne, `read` renvoie un code non nul tout en ayant rempli la
variable, et la boucle la perd. La parade :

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

Trois règles tiennent tout le reste.

**La portée est globale par défaut.** Une variable affectée dans une fonction
modifie la variable globale. `local` est le seul garde-fou.

```bash
f() {
    x=10          # modifie la variable globale !
    local y=20    # locale à la fonction
}
```

Notez que la portée de bash est *dynamique* et non lexicale : une variable
`local` est visible dans les fonctions appelées depuis celle qui l'a déclarée.
C'est pratique, et parfois déroutant.

**`return` renvoie un code, pas une valeur.** Un code de retour est un entier
entre 0 et 255. Pour renvoyer des données, écrivez-les sur la sortie standard
et capturez-les.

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

Pour beaucoup de scripts, la première — ou la seule — entrée qui compte est
l'ensemble des arguments reçus sur la ligne de commande. Ils sont placés dans
les **paramètres positionnels** : un tableau de chaînes indexé numériquement
(en shell POSIX, c'est même le seul tableau dont le shell dispose). Le premier
s'appelle `$1`, le deuxième `$2`, et ainsi de suite. Au-delà du neuvième, les
accolades sont obligatoires : `${10}`, `${11}`. En pratique, on en a rarement
besoin, parce qu'il existe de meilleures façons de les traiter en bloc.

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

En pratique, une combinaison de ces techniques : une boucle qui traite `$1`
tant qu'il commence par `-` s'occupe des options, puis, quand toutes les
options ont été traitées et consommées, tout ce qui reste dans `"$@"` est
présumé être un nom de fichier à traiter.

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

> **Bonne pratique.** Identifiez d'où viennent vos entrées avant de commencer à
> écrire. Si c'est à vous de concevoir le flux de données du script, choisissez
> la forme qui convient au type de données. Pour transmettre des noms de
> fichiers, les arguments sont excellents : chacun est encapsulé comme un mot,
> prêt à l'emploi.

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

`-r` devrait être systématique : sans lui, `read` interprète les
contre-obliques et vous perdez les données.

### Le filet de sécurité : `set -euo pipefail`

```bash
#!/usr/bin/env bash
set -euo pipefail
```

- `#!/usr/bin/env bash` trouve `bash` dans `PATH` plutôt que de supposer
  `/bin/bash` — utile sur les BSD et macOS, où le bash du système est ancien.
- `set -e` arrête le script à la première commande qui échoue.
- `set -u` provoque une erreur si une variable non définie est utilisée, ce qui
  attrape les fautes de frappe.
- `set -o pipefail` fait échouer un tube si n'importe laquelle de ses étapes
  échoue ; sans cela, seul le code de la dernière compte.

Ces trois options constituent le filet de sécurité minimal de tout script
sérieux. Elles ont pourtant une histoire, et il faut la connaître.

#### Pourquoi `set -e` ne suffit pas

`set -e` était une tentative d'ajouter au shell une « détection automatique
des erreurs » : faire avorter le shell dès qu'une erreur survient, pour éviter
d'écrire `|| exit 1` après chaque commande importante. En pratique, cela
fonctionne mal.

La raison est structurelle. Dans un shell, l'essentiel du travail qui vous
intéresse est fait par des programmes externes. Le shell ne peut pas savoir si
un programme externe a rencontré quelque chose qu'il considère comme une
erreur — et même s'il le pouvait, il ne saurait pas si cette erreur est
importante au point d'interrompre tout le programme, ou s'il faut continuer.

La seule information que le programme externe transmet au shell est un code de
sortie : par convention, 0 pour le succès, non nul pour « une erreur
quelconque ». Les auteurs du shell Bourne original ont décidé de créer une
fonctionnalité permettant au shell de vérifier le code de sortie de chaque
commande exécutée, et d'avorter si l'une d'elles renvoyait non zéro. Ainsi
naquit `set -e`.

Mais beaucoup de commandes renvoient un code non nul alors qu'il n'y a pas
d'erreur. Par exemple :

```bash
if [ -d /foo ]; then …; else …; fi
```

Si le répertoire n'existe pas, `[` renvoie non zéro. Nous ne voulons
évidemment pas que le script avorte dans ce cas : la branche `else` est là
pour ça. Les implémenteurs ont donc créé un ensemble de règles spéciales — «
les commandes qui font partie d'un test `if` sont immunisées », « les
commandes d'un tube, sauf la dernière, sont immunisées ».

Ces règles sont extrêmement tortueuses, et elles échouent encore à attraper
des cas d'une simplicité remarquable. Pire : elles changent d'une version de
bash à l'autre, bash tentant de suivre une définition POSIX particulièrement
glissante. Avec un sous-shell, c'est encore plus compliqué — le comportement
dépend de l'invocation ou non en mode POSIX.

Conséquence pratique : `set -e` est utile, mais ne vous dispense pas de
réfléchir. Les cas à connaître :

```bash
# grep qui ne trouve rien est un échec : le script s'arrête
grep -q "motif" fichier

# Formes correctes
if grep -q "motif" fichier; then echo "trouvé"; fi
grep -q "motif" fichier || true
grep -q "motif" fichier && traiter || vrai_echec

# Une affectation depuis une substitution masque l'échec avec local/declare
local v=$(commande_qui_echoue)     # le code de retour est celui de « local » !
local v
v=$(commande_qui_echoue)           # correct : l'échec est vu

# (( )) renvoie 1 quand le résultat est 0
(( compteur = 0 ))                 # « échec » → arrêt du script
(( compteur = 0 )) || true
```

Pour un diagnostic sérieux, `trap … ERR` donne le point de défaillance :

```bash
set -Eeuo pipefail      # -E : les fonctions héritent du trap ERR
trap 'echo "Échec ligne $LINENO : $BASH_COMMAND" >&2' ERR
```

---

## 3.3 Étape 8 — Signaux et nettoyage

Dernière responsabilité, et celle qui sépare un script qui marche d'un script
fiable : que se passe-t-il quand les choses tournent mal ?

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

Les numéros dépendent de l'architecture ; utilisez les noms.

`SIGKILL` et `SIGSTOP` ne peuvent être ni interceptés, ni ignorés : c'est une
garantie du noyau, qui assure qu'un processus peut toujours être arrêté. Le
revers est qu'un processus tué par `SIGKILL` ne nettoie rien — ses fichiers
temporaires restent, ses verrous aussi.

`SIGPIPE` explique un comportement courant : `yes | head -3` se termine
proprement parce que `yes`, à la première écriture après la mort de `head`,
reçoit `SIGPIPE` et meurt. C'est voulu, et c'est ce qui permet aux pipelines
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

`EXIT` est le plus utile des quatre, et de loin.

### Le nettoyage, fait correctement

```bash
tmpfile=$(mktemp)
trap 'rm -f "$tmpfile"' EXIT

# Le fichier temporaire est supprimé même en cas d'erreur ou de Ctrl-C
```

`EXIT` se déclenche à toute sortie du script — normale, erreur, ou signal
intercepté. C'est indispensable pour les fichiers temporaires, les verrous et
toute ressource à libérer.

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

Quatre points de méthode, chacun corrigeant une erreur que l'on rencontre
souvent :

**Capturer `$?` en première ligne du gestionnaire.** La moindre commande
l'écrase, `echo` compris.

**Rendre le nettoyage idempotent.** Il peut être appelé plus d'une fois — une
fois par `INT`, une fois par `EXIT`. `rm -f` et `rm -rf` ne protestent pas sur
un fichier absent ; une suppression plus élaborée doit vérifier.

**Ne pas supposer que les variables sont définies.** Une interruption précoce
peut déclencher `EXIT` avant que `tmpdir` n'ait une valeur. Avec `set -u`, le
gestionnaire échoue alors lui-même. La parade est `rm -rf "${tmpdir:-}"`, ou
l'installation du `trap` après l'affectation.

**Terminer avec le bon code.** Un processus tué par le signal N doit sortir
avec 128 + N — 130 pour `SIGINT`. Les outils qui vous appellent comptent sur
cette convention pour distinguer une interruption d'un échec.

Enfin, un `trap` ne s'exécute pas au milieu d'une commande externe bloquante :
bash attend la fin de la commande en cours avant de traiter le signal. Un
script en plein `sleep 300` ne réagit pas immédiatement à <kbd>Ctrl-C</kbd>.
La parade, quand la réactivité compte, est de lancer la commande longue en
arrière-plan et de l'attendre avec `wait` — qui, lui, est interrompu par un
signal.

---

## 3.4 Bonnes pratiques, rassemblées

Le parcours est terminé. Voici ce qu'il en reste sous forme de règles.

### En-tête

```bash
#!/usr/bin/env bash
set -euo pipefail
IFS=$'\n\t'          # optionnel : IFS restreint, pour un découpage plus sûr
export LC_ALL=C.UTF-8
```

### Variables

Toujours protéger les expansions :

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

N'employez pas de majuscules pour vos variables internes : vous risquez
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
rm "$fichier"      # si fichier vaut "-rf /", catastrophe
rm -- "$fichier"   # « -- » marque la fin des options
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

Un chapitre honnête sur bash doit dire où il s'arrête. Et la réponse la plus
juste est celle annoncée en ouverture : bash ne joue pas dans la même
catégorie que Java ou Python. Ce n'est pas un langage généraliste concurrent,
c'est un langage d'**ordonnancement de commandes**. Cela change complètement
la façon d'évaluer ses forces et ses faiblesses — car on ne reproche pas à un
chef de gare de ne pas construire les trains.

### Ce que bash fait mieux

Sa vraie puissance ne vient pas de ses structures de contrôle, mais de sa
capacité à assembler des programmes spécialisés. Un enchaînement comme :

```bash
grep ERREUR journal | cut -d' ' -f4 | sort | uniq -c | sort -rn
```

exprime en une ligne ce qui demanderait vingt lignes en Python. Bash
n'implémente rien ici : il tient la tuyauterie entre des outils qui, eux, font
le travail. C'est la philosophie Unix, et bash en est le tissu conjonctif. Il
emprunte sa puissance aux outils qu'il combine.

S'y ajoutent trois avantages structurels :

- **L'interactivité native.** Le shell *est* le REPL. Vous construisez le
  pipeline commande par commande, vous voyez le résultat de chaque étape en
  direct, puis votre ligne devient votre script sans traduction. Aucun cycle
  éditer-compiler-exécuter.
- **L'ubiquité, et zéro dépendance.** Présent partout, aucun runtime à
  installer, aucune bibliothèque à gérer. Pour l'amorçage d'un système,
  l'administration, les conteneurs, l'intégration continue, c'est décisif.
- **L'accès direct au système.** Processus, redirections, descripteurs de
  fichiers, signaux, codes de retour, contrôle des tâches : bash parle la langue
  native du système, là où un langage généraliste doit passer par des
  bibliothèques.

### Ses limites

Elles apparaissent toutes au même endroit : dès qu'on lui demande de faire le
travail au lieu de l'ordonnancer.

- **Pauvreté des types et des structures de données.** Tout est chaîne. Les
  tableaux existent, les tableaux associatifs aussi depuis bash 4, mais restent
  rudimentaires : pas de données structurées, pas d'imbrication. Manipuler du
  JSON nativement est un calvaire — d'où `jq`.
- **Arithmétique bricolée.** `$(( ))`, `bc`, `awk`, et le flottant exige un
  outil externe. Fragile et verbeux.
- **L'enfer du *quoting* et du découpage en mots.** Première source de bugs.
  `rm $fichier` contre `rm "$fichier"` : un espace dans un nom, un glob mal
  maîtrisé, et le comportement change silencieusement. C'est une véritable
  verrue de conception.
- **Gestion d'erreurs primitive.** Codes de retour, `set -e` truffé de pièges,
  `trap`. Pas d'exceptions, pas de pile d'appels, débogage laborieux.
- **Mauvais passage à l'échelle.** Au-delà de cent à deux cents lignes, un
  script devient difficile à lire, à tester et à maintenir : pas de modules,
  pas de véritables espaces de noms, des fonctions qui ne « retournent » que par
  la sortie standard ou un code, un écosystème de tests marginal.
- **Performance de calcul.** Chaque appel de commande coûte un `fork()`. Une
  boucle qui invoque un sous-processus à chaque itération est lente — plusieurs
  ordres de grandeur derrière un langage compilé, voire derrière Python.
- **Portabilité en trompe-l'œil.** bash contre POSIX `sh` contre `dash`, GNU
  contre BSD pour `sed`, `date`, `readlink` : *write once, debug everywhere*.

### La ligne de partage

La règle empirique est simple : si un script dépasse la centaine de lignes, ou
si vous commencez à vouloir des tableaux d'enregistrements, de l'arithmétique
sérieuse ou une vraie gestion d'erreurs, réécrivez-le dans un langage
généraliste. Bash brille tant que la tâche consiste à *ordonnancer des
programmes existants* autour de flux de texte ; on passe à `awk`, Perl ou
Python dès qu'il faut de la *logique* et des *données structurées*.

### Bash ou `sh` ?

Si votre shebang est `#!/bin/sh`, les extensions bash sont interdites. Sur
Debian et Ubuntu, `/bin/sh` est `dash`, et il ne pardonne pas.

| Fonctionnalité | Spécifique à bash |
|---|---|
| tableaux `()` | oui |
| `[[ ]]` | oui |
| `$'…'` | oui |
| substitution de processus `<()` | oui |
| arithmétique `(( ))` | oui |
| chaîne en place `<<<` | oui |
| `declare` | oui (`local` existe en pratique dans `sh`) |
| `local` | disponible partout en pratique, hors POSIX stricto sensu |
| documents en place `<<`, `<<-` | **non — POSIX** |

Choisissez `#!/usr/bin/env bash` dès que vous utilisez l'une de ces
fonctionnalités, et `#!/bin/sh` seulement si vous visez explicitement la
portabilité — en vérifiant alors avec `shellcheck -s sh`.

---

## Pour aller plus loin

**Références normatives**

- Le manuel GNU Bash : <https://www.gnu.org/software/bash/manual/>
- La page de manuel : `man bash`, et `help` pour les commandes internes
- POSIX, *Shell Command Language* :
  <https://pubs.opengroup.org/onlinepubs/9699919799/utilities/V3_chap02.html>

**Guides de qualité**

- Greg's Wiki, et en particulier *BashGuide*, *BashFAQ* et *BashPitfalls* :
  <https://mywiki.wooledge.org/> — la meilleure source sur les pièges du shell
- *Advanced Bash-Scripting Guide* : <https://tldp.org/LDP/abs/html/> — exhaustif,
  mais à lire avec prudence, certains exemples sont datés
- `shellcheck` : <https://www.shellcheck.net/>

**Livres**

- Brian W. Kernighan et Rob Pike, *The Unix Programming Environment*,
  Prentice Hall, 1984. L'ancêtre direct de cette partie, et le livre qui a
  fixé la façon d'en parler : le shell présenté comme un ordonnanceur de
  commandes, les filtres, puis la construction d'outils complets. Les exemples
  sont en `sh` et non en bash, et c'est instructif — presque tout fonctionne
  encore tel quel, et ce qui a changé se voit d'un coup d'œil.
- Dale Dougherty et Tim O'Reilly, *Unix Text Processing*, Hayden Books, 1987.
  Pour la suite du parcours plutôt que pour le shell lui-même : il mène la
  chaîne du texte jusqu'au document imprimé. La partie consacrée à groff le
  détaille, et sa version 1.0 est librement distribuable.

**Les outils que bash ordonnance**

- GNU Coreutils : <https://www.gnu.org/software/coreutils/manual/>
- GNU Awk : <https://www.gnu.org/software/gawk/manual/>
- GNU Sed : <https://www.gnu.org/software/sed/>

Le chapitre suivant leur est consacré : bash n'est que le chef de gare, et il
est temps de regarder passer les trains.
