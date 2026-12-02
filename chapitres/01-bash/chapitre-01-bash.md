# Chapitre 1 — Bash, le shell comme machine

> Brouillon de rédaction. Ce fichier est la source de travail du chapitre ;
> la conversion vers `index.mom` (groff `-mom`) viendra ensuite.

Vous ouvrez un terminal. Un curseur clignote derrière une invite, et rien ne
bouge. Ce qui attend derrière ce curseur n'est pas le système d'exploitation :
c'est un programme ordinaire, qui tourne avec vos droits, qui pourrait être
remplacé, et dont le travail consiste à transformer les lignes que vous tapez
en processus qui s'exécutent. Ce programme s'appelle un *shell*, et sur
quasiment toutes les distributions Linux, c'est **bash**.

Ce chapitre décrit ce que bash fait, dans l'ordre où vous le rencontrez — de
ce qu'il prépare avant votre première frappe jusqu'à ce qu'il exécute tout
seul, sans personne devant l'écran.

---

## 1.1 Qu'est-ce qu'un shell ?

### Un interpréteur et un langage

Un shell est, dans sa définition la plus sèche, un **macroprocesseur qui
exécute des commandes**. « Macroprocesseur » désigne ici une machine qui
*étend* du texte : vous écrivez quelques symboles, le shell les remplace par
un texte plus long, puis il exécute le résultat. Tapez `ls *.txt` et bash ne
transmet pas `*.txt` à `ls` ; il remplace d'abord `*.txt` par la liste des
fichiers correspondants, et appelle `ls` avec cette liste. Cette idée
d'expansion est le cœur du shell, et nous y reviendrons longuement.

Un shell Unix est à la fois un **interpréteur de commandes** et un **langage
d'ordonnancement de commandes**. Comme interpréteur, il donne accès au riche
ensemble d'utilitaires du système. Comme langage d'ordonnancement, il décide
*quelles* commandes s'exécutent, *dans quel ordre*, *sous quelle condition*, et
*comment* leurs entrées et leurs sorties se raccordent : variables, tests,
boucles, fonctions, codes de retour, tubes et redirections. Les deux rôles ne
sont pas séparés — la ligne que vous tapez à la main et la ligne d'un script
sont lues par la même machine, avec les mêmes règles. C'est une propriété rare
et précieuse : votre session interactive *est* votre environnement de
développement.

### Un langage d'ordonnancement, pas un langage généraliste

Cette formulation mérite d'être prise au sérieux, car elle commande tout le
reste du chapitre. On présente souvent bash comme un « langage de
programmation », ce qui invite à le comparer à Python ou à Java — et à le
trouver mauvais, puisqu'il y perd sur à peu près tous les terrains.

La comparaison est mal posée. Bash ne calcule presque rien lui-même. Son
travail est d'**ordonnancer** : lancer des programmes, les enchaîner, les
conditionner les uns aux autres, brancher la sortie de l'un sur l'entrée du
suivant, et décider de la suite d'après ce qu'ils renvoient. Les programmes
qu'il lance, eux, font le calcul — `grep` cherche, `sort` trie, `awk` compte,
`curl` transfère.

Deux conséquences immédiates. D'abord, la richesse du shell est celle des
outils installés sur la machine, pas celle de son propre vocabulaire. Ensuite,
la plupart des choses que bash fait mal — l'arithmétique, les données
structurées, les erreurs — ne sont pas des oublis de conception : ce sont des
tâches qui ne lui appartiennent pas, et qu'il délègue. La section 1.12 revient
sur la frontière, et sur le moment où il faut en changer.

### Interactif ou non interactif

Un shell s'utilise de deux manières. En mode **interactif**, il lit les
commandes au clavier, affiche une invite, et vous rend la main après chaque
commande. En mode **non interactif**, il lit les commandes dans un fichier — un
script — et les exécute sans rien demander à personne.

La distinction n'est pas cosmétique : bash ne charge pas les mêmes fichiers de
configuration, n'active pas les mêmes fonctionnalités (l'édition de ligne et le
contrôle des tâches sont désactivés dans un script), et ne réagit pas aux
erreurs de la même façon. Une bonne part des surprises que l'on rencontre avec
bash — « ça marche dans mon terminal mais pas dans le cron » — vient de cette
frontière.

### Synchrone ou asynchrone

Le shell exécute les commandes de façon **synchrone** par défaut : il attend
qu'une commande se termine avant de lire la suivante. Avec l'opérateur `&`, il
les lance de façon **asynchrone** : la commande continue en parallèle pendant
que le shell lit et exécute d'autres commandes. Les constructions de
redirection permettent de contrôler finement l'entrée et la sortie de ces
commandes, et le shell contrôle également le contenu de leur environnement.

### Les commandes internes

Un shell fournit un petit ensemble de **commandes internes** (*builtins*) qui
implémentent des fonctionnalités impossibles ou peu pratiques à obtenir avec
des utilitaires séparés. `cd` est l'exemple canonique : un programme externe
ne peut pas changer le répertoire courant de son parent, donc `cd` *doit* être
interne. Même raisonnement pour `export`, `read`, `exec`, `set` ou `trap`.

### Bash dans la famille des shells

`sh` désignait à l'origine le shell de Stephen Bourne (1977). Bash — *Bourne
Again SHell* — en est la réécriture GNU, compatible et considérablement
étendue. La famille s'est ramifiée :

| Shell | Rôle |
|---|---|
| `sh` | le standard POSIX ; aujourd'hui un lien vers `dash` ou `bash --posix` |
| `bash` | le shell interactif par défaut sur la quasi-totalité des Linux |
| `dash` | implémentation minimale et rapide de `sh`, utilisée pour les scripts de démarrage Debian |
| `ksh` | le Korn shell, source de plusieurs extensions reprises par bash |
| `zsh`, `fish` | shells interactifs modernes, plus riches côté confort |

Cette généalogie a une conséquence pratique. Sur Debian et Ubuntu, `/bin/sh`
est `dash` : un script commençant par `#!/bin/sh` mais utilisant des tableaux
ou `[[ ]]` échouera, alors qu'il fonctionnait « chez vous » parce que votre
`sh` était bash. Nous y revenons à la fin du chapitre.

### Pourquoi le texte

La force de l'environnement shell ne vient pas du shell lui-même, mais de la
convention qu'il exploite. La philosophie Unix se résume en trois points :

1. Chaque programme ne fait qu'une chose, et la fait bien, plutôt que
   d'accumuler des fonctionnalités.
2. Les programmes doivent pouvoir travailler ensemble : la sortie de l'un
   devient l'entrée de l'autre, en particulier à travers le tube `|`.
3. Le format texte est privilégié, parce que c'est un format d'échange
   universel.

Ce qui fait la puissance de cette approche, c'est sa simplicité : on peut
écrire un outil dans n'importe quel langage, à la seule condition qu'il sache
lire et écrire sur les entrées et sorties standard. C'est une forme
rudimentaire d'IPC — communication inter-processus — mais elle démultiplie la
portée de chaque commande.

Les alternatives historiques le font mesurer. Microsoft COM, la JVM, .NET
cherchaient aussi à faire collaborer plusieurs langages, mais au prix d'un
contrat autrement plus lourd : cohérence des types entre langages, règles
d'allocation et de libération de mémoire, identification des composants par la
base de registre, modèles de *threading* multiples. Il fallait porter chaque
langage sur la plate-forme (Jython, IronPython) ou écrire un module de liaison
(PyWin32). DCOM a tenté d'étendre le mécanisme sur le réseau ; il est tombé en
désuétude, remplacé par les API web. Le contrat Unix, lui, tient en trois
descripteurs de fichiers et un format : du texte. Il a soixante ans et il
fonctionne encore.

---

## 1.2 Les huit responsabilités de bash

Bash fait beaucoup de choses, et les manuels les présentent généralement par
ordre logique — la syntaxe, puis les expansions, puis les redirections. Cet
ordre est celui de l'implémentation. Il n'est pas celui de l'apprentissage.

Nous suivrons plutôt l'ordre dans lequel un utilisateur *rencontre* ces
responsabilités, du transparent au piloté : ce que bash prépare pour vous avant
que vous ne touchiez au clavier, puis ce que vous lui demandez, puis ce qu'il
finit par exécuter seul.

![Les responsabilités de bash, dans l'ordre où l'utilisateur les rencontre](bash/responsabilites-bash-parcours.svg)

Huit étapes, regroupées en cinq phases :

| Phase | Étapes | Régime |
|---|---|---|
| 1. Mise en place | 1 — Environnement et session | les deux, transparent |
| 2. Interaction | 2 — Ligne de commande interactive | interactif |
| 3. Exécuter une ligne | 3 — Lancement et résolution<br>4 — Expansions<br>5 — Redirections et tubes | les deux |
| 4. Gérer l'exécution | 6 — Processus et contrôle des tâches | interactif |
| 5. Automatiser | 7 — Orchestration<br>8 — Signaux et nettoyage | batch |

Deux lectures de ce schéma méritent d'être soulignées.

**La phase 3 est une seule machine.** Les étapes 3, 4 et 5 ne sont pas trois
moments distincts de votre travail : un seul appui sur <kbd>Entrée</kbd> les
déclenche toutes les trois, dans un ordre fixe et non négociable. Comprendre cet
ordre, c'est comprendre quatre-vingts pour cent des comportements
« inexplicables » de bash.

**Le régime change la pertinence.** Certaines responsabilités n'existent que
devant un clavier (l'historique, la complétion, le contrôle des tâches),
d'autres ne servent vraiment qu'en script (l'orchestration, les `trap`), et les
plus importantes servent dans les deux cas. Un script qui plante en production
alors qu'il marchait en interactif a presque toujours buté sur cette frontière.

> **Note de production.** L'illustration est un SVG ; groff `-mom` n'accepte
> que PDF ou EPS. La conversion (`rsvg-convert -f pdf`, ou `inkscape
> --export-type=pdf`) est à faire au moment du passage en `.mom`, avec dépôt du
> résultat dans `chapitres/01-bash/assets/`.

---

## 1.3 Étape 1 — Environnement et session

Avant votre première frappe, bash a déjà travaillé. Il a lu des fichiers de
configuration, construit un environnement, fixé un répertoire courant, et
allumé ou éteint une vingtaine d'options de comportement. Tout cela est
invisible — et c'est précisément pour cela que les problèmes qui en découlent
sont difficiles à diagnostiquer.

### Un processus hérite de son parent

Tout programme hérite de son processus parent un certain nombre
d'informations, de ressources, de privilèges et de restrictions. Parmi ces
ressources : un jeu de variables appelées **variables d'environnement**.

En bash, les variables d'environnement se manipulent presque exactement comme
les variables ordinaires du shell. La seule vraie différence est qu'elles sont
déjà définies au démarrage du script ; nous n'avons pas à les créer.

La conséquence la plus importante de ce modèle est unidirectionnelle : vos
modifications d'environnement ne sont héritées que par vos **descendants**.
Vous ne pouvez pas changer l'environnement d'un programme déjà lancé, ni d'un
programme que vous ne lancez pas vous-même.

```bash
# Variable de shell : visible ici, pas dans les enfants
nom="Alice"
bash -c 'echo "[$nom]"'        # → []

# Variable d'environnement : héritée
export nom
bash -c 'echo "[$nom]"'        # → [Alice]

# Équivalent en une étape
export nom="Alice"
declare -x nom="Alice"         # même effet, syntaxe declare
```

Un environnement se modifie aussi **pour une seule commande**, en préfixant
l'appel par des affectations :

```bash
$ ls /tpm
ls: impossible d'accéder à '/tpm': Aucun fichier ou dossier de ce type
$ LANG=C ls /tpm
ls: cannot access '/tpm': No such file or directory
```

Le `LANG=C` temporaire ne change la locale que pour la durée de cette commande.
C'est l'un des idiomes les plus utiles du shell : il permet de forcer un
comportement sans polluer la session.

Un script dont le travail principal consiste à modifier l'environnement puis à
lancer un autre programme s'appelle un *wrapper*.

> **Bonne pratique.** N'utilisez pas de noms tout en majuscules pour vos
> variables internes, sauf s'il s'agit effectivement de variables
> d'environnement. La convention historique réserve les majuscules à
> l'environnement (`PATH`, `HOME`) et aux variables spéciales de bash
> (`PIPESTATUS`, `IFS`) ; tant que vos variables contiennent au moins une
> minuscule, vous ne risquez pas d'écraser l'une d'elles par accident.

### Les variables que bash vous prépare

| Variable | Contenu |
|---|---|
| `PATH` | liste de répertoires, séparés par `:`, où chercher les exécutables |
| `HOME` | répertoire personnel ; c'est aussi la cible de `cd` sans argument |
| `PWD`, `OLDPWD` | répertoire courant, et le précédent (cible de `cd -`) |
| `SHELL` | le shell de connexion déclaré dans `/etc/passwd` |
| `USER`, `UID`, `EUID` | identité de l'utilisateur |
| `HOSTNAME` | nom de la machine |
| `TERM` | type de terminal ; sert à retrouver ses capacités (chapitre 3) |
| `LANG`, `LC_*` | locale : encodage, tri, format des dates et des nombres |
| `IFS` | *Internal Field Separator* ; gouverne le découpage en mots |
| `PS1`, `PS2` | invite principale et invite de continuation |
| `BASH_VERSION` | version de bash, utile pour les tests de compatibilité |
| `$$`, `$!`, `$?` | PID du shell, PID du dernier arrière-plan, code de retour |
| `RANDOM`, `SECONDS` | entier pseudo-aléatoire, secondes depuis le démarrage du shell |

### PATH, ou comment une commande est trouvée

`PATH` est une liste ordonnée de répertoires. Quand vous tapez `ls`, bash
parcourt cette liste de gauche à droite et exécute le premier `ls` exécutable
qu'il trouve.

```bash
$ echo "$PATH"
/home/moi/.local/bin:/usr/local/bin:/usr/bin:/bin

$ type ls
ls is aliased to `ls --color=auto'
$ type -a ls          # toutes les résolutions, dans l'ordre
ls is aliased to `ls --color=auto'
ls is /usr/bin/ls

$ command -v python3
/usr/bin/python3
```

Trois pièges classiques :

```bash
# 1. Ajouter en préservant l'existant — jamais PATH="/mon/bin" seul
export PATH="$HOME/.local/bin:$PATH"

# 2. Un composant vide équivaut au répertoire courant : faille de sécurité
export PATH="$PATH:"       # à ne pas faire ; idem pour "." dans PATH

# 3. bash mémorise les chemins trouvés dans une table de hachage
hash              # affiche la table
hash -r           # la vide, après avoir déplacé ou installé un exécutable
```

Le troisième point explique un comportement déroutant : vous installez une
nouvelle version d'un outil dans un répertoire placé plus tôt dans `PATH`, et
bash continue d'exécuter l'ancienne. Il n'a pas refait la recherche — il se
souvient. `hash -r` règle le problème.

### Le répertoire courant

Le répertoire courant est un attribut du **processus**, pas une variable. C'est
pour cette raison que `cd` est obligatoirement une commande interne : un
programme externe ne peut changer que son propre répertoire courant, et il
meurt aussitôt après.

```bash
cd /etc           # chemin absolu
cd ..             # relatif
cd                # retour à $HOME
cd -              # retour au répertoire précédent ($OLDPWD)

# Une pile de répertoires, pour les allers-retours
pushd /var/log    # empile et se déplace
dirs -v           # affiche la pile
popd              # dépile et revient
```

### Les fichiers de démarrage

C'est l'un des points les plus mal compris de bash. Le fichier lu dépend du
**type** de shell, et il y a trois types.

**Shell de connexion** (*login shell*) — après une authentification, ou avec
`bash -l` :

1. `/etc/profile`, qui sur la plupart des distributions lit à son tour
   `/etc/profile.d/*.sh`
2. puis le **premier** trouvé parmi `~/.bash_profile`, `~/.bash_login`,
   `~/.profile`
3. à la déconnexion, `~/.bash_logout`

**Shell interactif sans connexion** — ouvrir un nouvel onglet de terminal :

1. `/etc/bash.bashrc` (Debian) ou `/etc/bashrc` (Fedora)
2. puis `~/.bashrc`

**Shell non interactif** — un script :

Aucun des fichiers ci-dessus. Bash lit le fichier désigné par `BASH_ENV`, si
cette variable est définie — ce qui est rarement le cas.

De là l'idiome universel, placé dans `~/.bash_profile` :

```bash
# Un shell de connexion ne lit pas ~/.bashrc : on l'appelle explicitement
[[ -f ~/.bashrc ]] && . ~/.bashrc
```

Et la règle de partage qui en découle :

| Dans `~/.bash_profile` | Dans `~/.bashrc` |
|---|---|
| `export` de variables d'environnement | alias |
| ajouts à `PATH` | fonctions |
| réglages à faire une seule fois par session | invite `PS1`, options `shopt` |
| | réglages de l'historique et de la complétion |

Mettre un `export PATH=…` dans `~/.bashrc` fonctionne mais s'exécute à chaque
sous-shell, et finit par allonger `PATH` indéfiniment. Mettre un alias dans
`~/.bash_profile` donne un alias qui ne marche que dans le premier terminal.

> **Note.** Un cas limite utile à connaître : quand bash est lancé par `sshd`
> pour exécuter une commande distante (`ssh machine 'commande'`), il n'est pas
> interactif, mais il lit tout de même `~/.bashrc` — il détecte que son entrée
> standard est une connexion réseau. D'où l'idiome, en tête de nombreux
> `~/.bashrc` de distribution : sortir immédiatement si le shell n'est pas
> interactif.
>
> ```bash
> case $- in *i*) ;; *) return ;; esac
> ```

### Les options de comportement : `set` et `shopt`

Bash expose deux jeux d'options. `set` gère celles héritées de `sh` ; `shopt`
celles propres à bash.

```bash
set -o                 # lister les options set, avec leur état
shopt                  # lister les options shopt

set -u                 # activer (forme courte)
set -o nounset         # activer (forme longue, même option)
set +u                 # désactiver — le signe est contre-intuitif

shopt -s extglob       # set : activer
shopt -u extglob       # unset : désactiver
```

Les options qui comptent vraiment :

| Option | Effet |
|---|---|
| `set -e` | arrêter à la première commande qui échoue |
| `set -u` | erreur si une variable non définie est utilisée |
| `set -o pipefail` | un tube échoue si *n'importe quelle* étape échoue |
| `set -x` | tracer chaque commande avant exécution |
| `set -C` (`noclobber`) | refuser d'écraser un fichier existant avec `>` |
| `set -f` (`noglob`) | désactiver l'expansion des noms de fichiers |
| `shopt -s nullglob` | un motif sans correspondance disparaît au lieu de rester littéral |
| `shopt -s extglob` | motifs étendus `?()`, `*()`, `+()`, `@()`, `!()` |
| `shopt -s globstar` | `**` traverse les sous-répertoires |
| `shopt -s histappend` | ajouter à l'historique au lieu de l'écraser |

### La locale, décidée ici et subie partout

La locale appartient à l'environnement, mais ses effets se manifestent dans
les expansions, les tris, les comparaisons et l'affichage. Elle mérite donc
d'être fixée consciemment.

Bash stocke toutes les variables comme des **séquences d'octets brutes**. Il
n'existe aucun type « chaîne Unicode » en interne. C'est la locale du processus
— `LC_CTYPE`, hérité de `LC_ALL` ou `LANG` — qui détermine comment ces octets
sont interprétés comme des caractères.

```bash
export LANG=fr_FR.UTF-8
mot="café"
echo ${#mot}    # → 4  (points de code)

export LANG=C
echo ${#mot}    # → 5  (octets : « é » occupe 2 octets en UTF-8)
```

Le même basculement affecte l'extraction de sous-chaînes, le changement de
casse et les classes de caractères :

| Fonctionnalité | `LANG=C` | `LANG=…UTF-8` |
|---|---|---|
| `${#var}` | octets | caractères |
| `${var:n:m}` | octets | caractères |
| `${var^^}`, `${var,,}` | ASCII seulement | tient compte des accents |
| `[[:alpha:]]` | ASCII seulement | inclut les accents |
| `read`, `IFS` | octets | caractères |

```bash
export LANG=fr_FR.UTF-8
s="éléphant"
echo "${s:0:3}"   # → élé

export LANG=C
echo "${s:0:3}"   # → él  (3 octets : « é » est coupé en deux, résultat invalide)
```

Le piège principal est le script sans locale explicite. Il hérite de celle de
son appelant ; lancé par `cron` ou par un service `systemd` avec `LANG=C`, tous
ses calculs de longueur et toutes ses extractions passent en octets —
silencieusement incorrects dès que le texte n'est pas ASCII. D'où la
déclaration explicite en tête de script :

```bash
#!/usr/bin/env bash
export LC_ALL=fr_FR.UTF-8        # ou C.UTF-8, neutre et toujours disponible
```

---

## 1.4 Étape 2 — La ligne de commande interactive

Nous entrons dans le domaine du clavier. Tout ce qui suit dans cette section
n'existe qu'en mode interactif : dans un script, bash n'offre ni édition de
ligne, ni historique, ni complétion.

### Readline

L'édition de la ligne de commande n'est pas assurée par bash lui-même mais par
la bibliothèque **GNU Readline**, qu'il partage avec `gdb`, `python`, `psql` et
beaucoup d'autres. Apprendre ses raccourcis, c'est donc les apprendre une fois
pour une dizaine d'outils.

Par défaut, Readline est en mode *emacs* :

| Raccourci | Effet |
|---|---|
| <kbd>Ctrl-A</kbd> / <kbd>Ctrl-E</kbd> | début / fin de ligne |
| <kbd>Ctrl-W</kbd> | effacer le mot précédent |
| <kbd>Ctrl-U</kbd> / <kbd>Ctrl-K</kbd> | effacer avant / après le curseur |
| <kbd>Ctrl-Y</kbd> | recoller ce qui vient d'être effacé |
| <kbd>Alt-B</kbd> / <kbd>Alt-F</kbd> | mot précédent / suivant |
| <kbd>Ctrl-R</kbd> | recherche incrémentale dans l'historique |
| <kbd>Alt-.</kbd> | insérer le dernier argument de la commande précédente |
| <kbd>Ctrl-L</kbd> | effacer l'écran |
| <kbd>Ctrl-X</kbd> <kbd>Ctrl-E</kbd> | ouvrir la ligne courante dans `$EDITOR` |

Pour les habitués de `vi` :

```bash
set -o vi          # bascule Readline en mode vi
bind -P            # lister toutes les liaisons de touches
bind -p            # les lister au format ~/.inputrc
```

La configuration de Readline vit dans `~/.inputrc`, indépendamment de bash :

```
# ~/.inputrc
set completion-ignore-case on
set show-all-if-ambiguous on
"\e[A": history-search-backward      # Flèche haut : chercher par préfixe
"\e[B": history-search-forward
```

> Attention à ne pas confondre deux niveaux. Readline gère l'édition *d'une
> ligne* ; les modes du terminal lui-même (écho des caractères, mode canonique,
> interception de <kbd>Ctrl-C</kbd>) sont assurés par le pilote tty, en dessous.
> Le chapitre 3 démonte cette pile.

### L'historique

```bash
history              # lister
history 20           # les 20 dernières
!!                   # relancer la commande précédente
!42                  # relancer la commande numéro 42
!$                   # dernier argument de la commande précédente
!^                   # premier argument
^ancien^nouveau      # relancer la précédente en substituant une chaîne
sudo !!              # idiome : relancer en root ce qui vient d'échouer
```

Les réglages qui améliorent réellement le quotidien :

```bash
# ~/.bashrc
HISTSIZE=10000            # lignes gardées en mémoire
HISTFILESIZE=20000        # lignes gardées dans ~/.bash_history
HISTCONTROL=ignoreboth    # ignorer doublons consécutifs et lignes commençant par un espace
HISTIGNORE='ls:cd:pwd:exit:history'
HISTTIMEFORMAT='%F %T '   # horodater chaque entrée
shopt -s histappend       # ajouter, ne pas écraser : indispensable avec plusieurs terminaux
shopt -s cmdhist          # une commande multiligne tient sur une entrée
```

`HISTCONTROL=ignorespace` a un usage précis : préfixer une commande d'un espace
pour qu'elle ne laisse pas de trace — utile pour une commande contenant un mot
de passe.

### La complétion

<kbd>Tab</kbd> complète. Ce qui est moins connu, c'est que la complétion est
**programmable** : chaque commande peut déclarer comment compléter ses propres
arguments.

```bash
complete -p              # lister les règles de complétion actives
compgen -c mot           # tous les noms de commandes commençant par « mot »
compgen -W "start stop restart" -- re    # → restart
```

Le paquet `bash-completion` fournit des milliers de ces règles. C'est lui qui
permet à <kbd>Tab</kbd> de proposer les branches après `git checkout`, les
unités après `systemctl start`, ou les paquets après `dnf install`.

### L'invite

`PS1` est l'invite principale, `PS2` l'invite de continuation — celle que vous
voyez quand bash attend la suite d'une commande incomplète, et notamment le
corps d'un *here-document*.

```bash
PS1='\u@\h:\w\$ '
```

| Séquence | Contenu |
|---|---|
| `\u`, `\h`, `\H` | utilisateur, nom d'hôte court, nom d'hôte complet |
| `\w`, `\W` | répertoire courant complet, nom de base seulement |
| `\$` | `#` si root, `$` sinon |
| `\t`, `\d` | heure, date |
| `\!`, `\#` | numéro dans l'historique, numéro de commande |
| `\[` … `\]` | encadre des caractères non imprimables (couleurs) |

Les `\[` et `\]` ne sont pas décoratifs : ils indiquent à Readline que ce
qu'ils encadrent n'occupe aucune colonne. Les oublier autour d'un code couleur
produit l'un des bugs les plus agaçants du shell — une ligne qui s'efface de
travers dès qu'elle dépasse la largeur du terminal.

`PROMPT_COMMAND` contient une commande exécutée avant chaque affichage de
l'invite ; c'est le point d'accroche des invites dynamiques (branche git,
code de retour de la commande précédente, durée d'exécution).

---

## 1.5 Étape 3 — Lancement et résolution

Vous appuyez sur <kbd>Entrée</kbd>. Commence alors la phase 3 — la seule
véritable « machine » de bash, qui enchaîne résolution, expansions et
redirections dans un ordre fixe.

Commençons par la question : *qu'est-ce qui va être exécuté ?*

### L'ordre de résolution

Quand le premier mot d'une commande ne contient pas de `/`, bash le cherche
dans un ordre strict :

1. **mot réservé** — `if`, `for`, `while`, `function`, `[[`, `{`… reconnus dès
   l'analyse syntaxique ;
2. **alias** — développé au moment de l'analyse, en mode interactif ;
3. **fonction du shell** ;
4. **commande interne** (*builtin*) ;
5. **fichier exécutable**, cherché dans `PATH` (via la table de hachage).

`type` donne la réponse, et `type -a` donne toutes les réponses :

```bash
$ type -a echo
echo is a shell builtin
echo is /usr/bin/echo

$ type -a cd
cd is a shell builtin

$ type if
if is a shell keyword
```

Il existe pour chaque niveau un moyen de court-circuiter les précédents :

```bash
ls            # passe par l'alias, s'il existe
\ls           # échappe le premier caractère : ignore l'alias
'ls'          # idem, par le quoting
command ls    # ignore alias et fonctions ; garde builtins et PATH
builtin echo  # force la commande interne
enable -n echo  # désactive le builtin : /usr/bin/echo reprend la main
/usr/bin/ls   # chemin absolu : aucune résolution
```

Ce mécanisme sert couramment à *envelopper* une commande sans boucle infinie :

```bash
# Une fonction qui enrichit ls sans s'appeler elle-même
ls() { command ls --color=auto --group-directories-first "$@"; }
```

### `fork()` puis `exec()`

Pour exécuter un programme externe, bash procède en deux temps, qui sont deux
appels système :

1. **`fork()`** duplique le processus bash. L'enfant est une copie : mêmes
   descripteurs de fichiers ouverts, même environnement, même répertoire
   courant.
2. L'enfant applique les redirections demandées, puis **`execve()`** remplace
   son propre code par celui du programme. Le processus garde son PID et ses
   descripteurs, mais ce n'est plus bash.
3. Le parent attend (`wait()`) la fin de l'enfant et récupère son code de
   sortie.

Cette séquence explique plusieurs choses d'un coup. Que les redirections
soient appliquées *avant* le lancement de la commande, par le shell et non par
elle. Que l'enfant hérite de l'environnement exporté et seulement de lui. Que
`cd` ne puisse pas être externe. Et que le shell soit lent pour le calcul
intensif : chaque appel de commande coûte un `fork()`.

`exec` sans `fork` remplace le shell lui-même — technique classique des scripts
d'enveloppe, qui évite de laisser un processus bash inutile dans l'arbre :

```bash
#!/usr/bin/env bash
export JAVA_OPTS="-Xmx2g"
exec /usr/bin/java -jar /opt/app.jar "$@"   # bash disparaît, java prend sa place
```

### Sous-shells et groupes de commandes

Un **sous-shell** est un `fork()` de bash sans `exec()` : une copie du shell,
avec ses variables, qui exécute des commandes puis meurt. Tout ce qu'il modifie
est perdu à sa mort.

```bash
# ( ) : sous-shell — les changements sont locaux
( cd /tmp; pwd )     # → /tmp
pwd                  # → inchangé

# { } : groupe de commandes dans le shell courant — les changements persistent
{ cd /tmp; pwd; }    # → /tmp
pwd                  # → /tmp  (attention !)
```

La syntaxe de `{ }` est exigeante : des espaces après `{` et avant `}`, et un
`;` ou un retour à la ligne avant la fermeture. Ce n'est pas un bloc comme en C,
c'est une commande composée.

Créent également un sous-shell : chaque étape d'un tube, une substitution de
commande `$(…)`, une substitution de processus `<(…)`, et toute commande lancée
en arrière-plan avec `&`.

### Le code de retour

Chaque commande renvoie un entier entre 0 et 255. **Zéro signifie succès**,
tout le reste un échec. C'est la seule information qu'un programme externe
transmet au shell sur son déroulement.

```bash
$ grep motif fichier
$ echo $?
0

$ grep motif_absent fichier
$ echo $?
1
```

Les conventions sont établies :

| Code | Signification |
|---|---|
| 0 | succès |
| 1 | erreur générale |
| 2 | mauvaise utilisation (option inconnue, arguments manquants) |
| 126 | fichier trouvé mais non exécutable |
| 127 | commande introuvable |
| 128 + N | processus tué par le signal N (130 = 128 + SIGINT) |
| 255 | code de sortie hors limites |

`$?` est volatil : il ne vaut que pour la *dernière* commande exécutée, y
compris le `echo` qui vient de l'afficher. Capturez-le immédiatement si vous
devez l'utiliser deux fois.

```bash
commande
code=$?          # capturer tout de suite
if (( code != 0 )); then
    echo "échec : $code" >&2
fi
```

---

## 1.6 Étape 4 — Les expansions

C'est ici que vit le véritable pouvoir du shell, et c'est ici que vivent ses
pièges. Bash ne transmet presque jamais à une commande le texte que vous avez
tapé : il le transforme d'abord.

### L'ordre, qui n'est pas négociable

Après avoir découpé la ligne en mots, bash applique les expansions dans cet
ordre :

1. **expansion des accolades** — `{a,b}`, `{1..10}`
2. **expansion du tilde** — `~`, `~utilisateur`
3. **expansion des paramètres et des variables** — `$var`, `${var:-défaut}`
4. **expansion arithmétique** — `$(( ))`
5. **substitution de commande** — `$( )`
6. **substitution de processus** — `<( )`, `>( )`
7. **découpage en mots** (*word splitting*) — sur les caractères d'`IFS`
8. **expansion des noms de fichiers** (*globbing*) — `*`, `?`, `[…]`

puis la **suppression des guillemets** (*quote removal*).

Les étapes 3, 4 et 5 se font en une seule passe, de gauche à droite. Les étapes
**7 et 8 sont la source de la majorité des bugs de shell**, et toutes deux sont
désactivées par les guillemets doubles. Voilà pourquoi la règle « mettez
toujours vos variables entre guillemets » n'est pas une préférence de style,
mais une conséquence directe de cet ordre.

Deux conséquences qui surprennent toujours :

```bash
# Le résultat d'une expansion n'est pas re-développé comme du code
cmd='ls -l'
$cmd                 # fonctionne : découpage en mots → ls, -l
motif='*.txt'
echo $motif          # développe le glob (étape 8 vient après l'étape 3)
echo "$motif"        # → *.txt littéral

# Mais une expansion ne produit jamais un opérateur
redir='> fichier'
echo bonjour $redir  # → bonjour > fichier    (affiché, pas redirigé)
```

Les redirections, les tubes et les opérateurs sont reconnus à l'analyse
syntaxique, **avant** les expansions. Aucune variable ne peut en produire. C'est
une limite de conception, et c'est aussi une protection.

### Les accolades

L'expansion des accolades vient en premier, et elle est purement textuelle :
elle ne consulte pas le système de fichiers.

```bash
echo fichier{1,2,3}.txt          # → fichier1.txt fichier2.txt fichier3.txt
echo {a..e}                      # → a b c d e
echo {01..10}                    # → 01 02 … 10  (zéros conservés)
echo {0..20..5}                  # → 0 5 10 15 20  (pas de 5)
mkdir -p projet/{src,test,doc}/{a,b}

# L'idiome de sauvegarde
cp config.ini{,.bak}             # → cp config.ini config.ini.bak
mv rapport.{txt,md}              # → mv rapport.txt rapport.md
```

La différence avec le *globbing* est fondamentale : `*.txt` ne produit que des
fichiers qui existent, `{a,b}.txt` produit des noms, qu'ils existent ou non.
C'est ce qui permet de l'utiliser avec `mkdir` ou `cp`.

### Le tilde

```bash
echo ~                  # → /home/moi
echo ~root              # → /root
echo ~+                 # → $PWD
echo ~-                 # → $OLDPWD
echo "~"                # → ~  : les guillemets inhibent l'expansion
```

### Les paramètres et les variables

La forme simple est `$var` ou `${var}`. Les accolades sont obligatoires dès
qu'il y a ambiguïté, et indispensables pour tous les opérateurs.

```bash
nom="Alice"
echo "$nom"              # Alice
echo "${nom}ville"       # Aliceville  — sans accolades, bash chercherait $nomville
```

**Longueur et valeurs par défaut** :

```bash
echo ${#nom}                   # 5 — longueur
port="${PORT:-8080}"           # valeur par défaut si vide ou non défini
port="${PORT-8080}"            # défaut seulement si non défini (vide accepté)
: "${TIMEOUT:=30}"             # assigner le défaut à la variable elle-même
: "${API_KEY:?variable requise}"  # sortir avec un message si vide ou non définie
echo "${DEBUG:+--verbose}"     # produire du texte seulement si DEBUG est défini
```

La forme `:?` est la plus utile des quatre pour un script : elle transforme un
oubli de configuration en message clair, au début, au lieu d'une erreur obscure
dix lignes plus loin. Le `:` initial est la commande nulle, qui ne fait rien
d'autre qu'évaluer ses arguments.

**Découpe de chaînes** :

```bash
chemin="/usr/local/bin/outil.tar.gz"

echo "${chemin##*/}"     # outil.tar.gz   — plus longue correspondance au début
echo "${chemin#*/}"      # usr/local/…    — plus courte
echo "${chemin%/*}"      # /usr/local/bin — plus courte à la fin
echo "${chemin%%.*}"     # /usr/local/bin/outil — plus longue à la fin

# Mnémotechnique : sur un clavier, # est à gauche de $, % est à droite.
# # coupe au début, % coupe à la fin. Doublé = glouton.

echo "${chemin:0:4}"     # /usr — sous-chaîne (position, longueur)
echo "${chemin: -2}"     # gz   — l'espace avant -2 est obligatoire
```

**Substitution** :

```bash
texte="un deux trois deux"
echo "${texte/deux/DEUX}"     # un DEUX trois deux   — première occurrence
echo "${texte//deux/DEUX}"    # un DEUX trois DEUX   — toutes
echo "${texte/#un/UN}"        # UN deux trois deux   — ancré au début
echo "${texte/%deux/DEUX}"    # un deux trois DEUX   — ancré à la fin
echo "${texte//deux/}"        # suppression
```

**Casse** (bash 4+) et **transformations** (bash 4.4+) :

```bash
s="école normale"
echo "${s^}"       # École        — première lettre
echo "${s^^}"      # ÉCOLE NORMALE
echo "${s,,}"      # tout en minuscules
echo "${s@Q}"      # 'école normale'  — citée, réutilisable telle quelle par le shell
echo "${s@E}"      # interprète les échappements type $'…'
declare -p s       # équivalent de ${s@A} : la déclaration qui recrée la variable
```

`${var@Q}` mérite d'être retenu : c'est la façon correcte de produire du texte
destiné à être relu par un shell, par exemple pour journaliser une commande ou
la transmettre à `ssh`.

**Indirection et listes de noms** :

```bash
nom_var="HOME"
echo "${!nom_var}"       # /home/moi — la valeur de la variable *nommée* par nom_var
echo "${!BASH_@}"        # tous les noms de variables commençant par BASH_
```

### Tout est chaîne de caractères

Une variable bash n'a pas de type : elle contient toujours une chaîne
d'octets. Le type est décidé par le *contexte* d'utilisation.

```bash
x=42
echo $((x + 1))   # 43 — ici, bash interprète la chaîne comme un entier
echo ${#x}        # 2  — ici, c'est la longueur de la chaîne « 42 »
```

`declare -i x` force l'interprétation entière à chaque affectation, mais c'est
rare en pratique ; l'arithmétique explicite est plus lisible.

### Les guillemets : quatre mécanismes

Le *quoting* n'est pas une décoration syntaxique. C'est le moyen de choisir
quelles étapes d'expansion s'appliquent.

**Sans guillemets — expansion maximale** :

```bash
echo $HOME          # expansion de variable
echo *.txt          # glob : liste les fichiers
echo $((2 + 2))     # arithmétique
msg="bonjour monde"
for w in $msg; do echo "$w"; done   # découpage → « bonjour », puis « monde »
```

**Guillemets doubles `"…"` — expansion sans découpage** :

```bash
echo "$HOME"        # expansion, mais pas de découpage en mots
echo "$(date)"      # substitution de commande préservée
echo "*.txt"        # glob désactivé : affiche littéralement *.txt
fichier="mon fichier.txt"
rm "$fichier"       # un seul argument, malgré l'espace
```

À l'intérieur, `$`, `` ` ``, `\` et `!` gardent leur sens spécial ; tout le
reste est littéral. Découpage en mots et *globbing* sont désactivés. **C'est la
forme à employer par défaut.**

**Guillemets simples `'…'` — tout littéral** :

```bash
echo '$HOME'        # affiche : $HOME
echo '*.txt'        # affiche : *.txt
echo 'it'\''s ok'   # un guillemet simple dans la chaîne : fermer, échapper, rouvrir
```

Rien n'est interprété — ni `$`, ni `\`, ni l'accent grave. Aucun caractère ne
peut être échappé à l'intérieur, pas même `\'`. À employer pour transmettre une
valeur telle quelle à une commande externe : expression régulière pour `grep`,
programme `awk`, requête SQL.

**ANSI-C `$'…'` — séquences d'échappement** :

```bash
echo $'bonjour\nmonde'        # retour à la ligne réel
echo $'\t→\ttabulé'           # tabulation
printf '%s\n' $'\x41'         # → A
printf '%s\n' $'\U0001F600'   # → 😀 (bash 4.2+)
IFS=$'\n'                     # idiome courant : IFS sur le seul retour à la ligne
```

`$'…'` interprète `\n`, `\t`, `\r`, `\\`, `\'`, `\xNN`, `\uNNNN`, `\UNNNNNNNN`.
C'est le seul moyen propre d'insérer un point de code Unicode par sa valeur
numérique dans un script.

**La contre-oblique `\`** neutralise le caractère suivant, hors guillemets et
dans les guillemets doubles. Pratique sur un caractère, à éviter sur une
chaîne longue.

| Mécanisme | Variables | `$()` | Glob | Découpage | `\n` |
|---|---|---|---|---|---|
| sans guillemets | oui | oui | oui | oui | non |
| `"…"` | oui | oui | non | non | non |
| `'…'` | non | non | non | non | non |
| `$'…'` | non | non | non | non | **oui** |

**Règle pratique** : `"$var"` par défaut, `'…'` pour les valeurs brutes,
`$'…'` pour les caractères de contrôle.

### Le découpage en mots et `IFS`

`IFS` ne change pas ce qu'une variable *contient*. Il contrôle la façon dont
bash *découpe* sa valeur lors d'une expansion **sans guillemets**. Par défaut,
`IFS` vaut espace, tabulation et retour à la ligne.

```bash
var="a:b:c"
IFS=":"

for item in $var; do     # découpage → « a », « b », « c »
    echo "$item"
done

for item in "$var"; do   # guillemets → un seul mot « a:b:c »
    echo "$item"
done
```

La distinction entre `$var` et `"$var"` est la source de la majorité des bugs
de shell :

```bash
fichier="mon fichier.txt"
rm $fichier      # BUG : rm reçoit deux arguments, « mon » et « fichier.txt »
rm "$fichier"    # correct : un seul argument
```

### Les tableaux

Pour stocker plusieurs valeurs, n'utilisez pas une chaîne et `IFS` : utilisez
un tableau.

```bash
# Tableau indexé
fruits=(pomme poire cerise)
echo "${fruits[1]}"        # poire — indices à partir de 0
echo "${fruits[@]}"        # tous les éléments
echo "${#fruits[@]}"       # 3 — nombre d'éléments
fruits+=(fraise)           # ajouter
echo "${fruits[@]: -1}"    # dernier élément

# Tableau associatif (bash 4+)
declare -A capitales
capitales[france]="Paris"
capitales[espagne]="Madrid"
echo "${capitales[france]}"
echo "${!capitales[@]}"    # les clés

# Remplir depuis une commande, une ligne par élément
mapfile -t lignes < fichier.txt
echo "${#lignes[@]}"
```

`"${tableau[@]}"` — avec guillemets **et** `@` — préserve chaque élément comme
un mot distinct. `"${tableau[*]}"` fusionne tout en une seule chaîne, séparée
par le premier caractère d'`IFS` ; c'est rarement ce que l'on veut.

Même distinction pour les arguments d'un script ou d'une fonction :

```bash
ma_fonction() {
    cp "$@" /dest/     # correct : chaque argument préservé
    cp $* /dest/       # BUG : découpage sur les espaces
}
```

```bash
# Mauvais : des chemins dans une chaîne
fichiers="/etc/hosts /etc/passwd"
for f in $fichiers; do … done       # cassé si un chemin contient un espace

# Bon : un tableau
fichiers=("/etc/hosts" "/etc/passwd")
for f in "${fichiers[@]}"; do … done
```

| Situation | À éviter | À faire |
|---|---|---|
| variable simple | `$var` | `"$var"` |
| liste de valeurs | chaîne + `IFS` | tableau `()` |
| parcourir un tableau | `${arr[*]}` | `"${arr[@]}"` |
| passer des arguments | `$*` | `"$@"` |
| fichiers avec espaces | `find \| xargs` | `find -print0 \| xargs -0` |

### L'arithmétique

```bash
echo $((2 + 3 * 4))        # 14 — expansion arithmétique, produit du texte
(( compteur++ ))           # commande arithmétique, pas de sortie
(( x = 5, y = x * 2 ))
if (( x > 3 )); then … fi   # pas de $ devant les variables ici

echo $((2#1010))           # 10 — binaire
echo $((16#ff))            # 255 — hexadécimal
echo $((10#08))            # 8 — forcer la base 10
```

Deux limites à connaître. D'abord, **bash ne fait que de l'arithmétique
entière** : `$((7 / 2))` vaut 3, et il n'y a pas de virgule flottante. Il faut
sortir du shell :

```bash
echo "scale=4; 7/2" | bc          # 3.5000
awk 'BEGIN { printf "%.4f\n", 7/2 }'
printf '%.2f\n' "$(bc -l <<< '7/2')"
```

Ensuite, **un nombre commençant par zéro est lu en octal** :

```bash
echo $((010))     # 8, et non 10
echo $((08))      # erreur : « valeur trop grande pour la base »
```

Ce piège frappe typiquement au traitement des dates et des heures : `$((08))`
sur le mois d'août, ou sur une minute. La parade est `$((10#$valeur))`.

Attention enfin à `(( ))` avec `set -e` : la commande arithmétique renvoie 1
quand son résultat vaut zéro. `(( i = 0 ))` est donc un « échec » aux yeux du
shell, et arrête le script.

### Substitution de commande

```bash
date_courante=$(date +%Y-%m-%d)
nb=$(wc -l < fichier.txt)        # redirection, pas « cat fichier | wc -l »
echo "Il y a $(( $(ls | wc -l) )) entrées"    # imbrication possible
```

La forme `` `commande` `` est l'ancienne syntaxe. `$( )` lui est préférable :
elle s'imbrique sans échappement et se lit mieux.

Deux comportements à mémoriser. **Les retours à la ligne finaux sont
supprimés** — tous, ce qui est généralement souhaitable mais interdit de
capturer fidèlement un fichier. Et la substitution s'exécute dans un
**sous-shell** : ce qu'elle modifie est perdu.

```bash
contenu=$(cat fichier)         # les lignes vides finales disparaissent
contenu=$(cat fichier; echo x) # idiome de préservation
contenu="${contenu%x}"
```

### Le globbing

L'expansion des noms de fichiers est la dernière étape, et la seule qui
consulte le disque.

```bash
echo *.txt           # tous les .txt du répertoire courant
echo rapport?.md     # un seul caractère quelconque
echo [abc]*          # commence par a, b ou c
echo [!0-9]*         # ne commence pas par un chiffre
echo [[:upper:]]*    # commence par une majuscule (sensible à la locale)
```

Le comportement par défaut en cas de non-correspondance est contre-intuitif et
mérite d'être su : **un motif sans correspondance reste littéral**.

```bash
# Dans un répertoire sans aucun .log
for f in *.log; do
    echo "traitement de $f"      # affiche « traitement de *.log » !
done

# Parade 1 : vérifier l'existence
for f in *.log; do
    [[ -e $f ]] || continue
    echo "traitement de $f"
done

# Parade 2 : changer le comportement
shopt -s nullglob     # un motif sans correspondance disparaît
shopt -s failglob     # un motif sans correspondance est une erreur
```

Les motifs étendus et récursifs demandent une activation explicite :

```bash
shopt -s extglob
echo !(*.txt)              # tout sauf les .txt
echo *.@(jpg|png)          # un des deux
echo +([0-9]).log          # un ou plusieurs chiffres

shopt -s globstar
echo **/*.md               # récursif, tous les sous-répertoires

shopt -s dotglob           # inclure les fichiers cachés
shopt -s nocaseglob        # insensible à la casse
```

Point important : **c'est toujours le shell qui développe le motif**, jamais la
commande. `ls *.txt` ne transmet pas `*.txt` à `ls`. D'où la nécessité de
protéger le motif quand c'est la commande qui doit l'interpréter :

```bash
find . -name "*.log"       # guillemets obligatoires : find doit voir le motif
find . -name *.log         # BUG : le shell développe avant find
```

### Détecter les bugs : `shellcheck`

L'ensemble de cette section décrit un terrain miné. Il existe un outil qui en
connaît la carte :

```bash
shellcheck monscript.sh
```

`shellcheck` repère les variables non protégées, les `$*` dangereux, les
comparaisons incorrectes, les redirections suspectes et quelques dizaines
d'autres pièges. À intégrer dans le cycle de développement, au même titre qu'un
compilateur.

---

## 1.7 Étape 5 — Redirections et tubes

Les expansions ont produit la commande définitive. Avant de la lancer, bash
branche ses entrées et ses sorties.

### Le modèle : les descripteurs de fichiers

Un **descripteur de fichier** (*file descriptor*, FD) est un entier par lequel
un processus désigne un fichier ouvert — ou toute ressource qui se comporte
comme un fichier : tube, terminal, périphérique, socket. C'est une sorte de
pointeur vers une source ou une destination de données.

Tout nouveau processus démarre avec trois descripteurs ouverts :

| FD | Nom | Constante `unistd.h` | Flux `stdio.h` | Branché par défaut sur |
|---|---|---|---|---|
| 0 | entrée standard | `STDIN_FILENO` | `stdin` | le clavier |
| 1 | sortie standard | `STDOUT_FILENO` | `stdout` | l'écran du terminal |
| 2 | sortie d'erreur | `STDERR_FILENO` | `stderr` | l'écran du terminal |

Dans l'implémentation Unix traditionnelle, ces entiers indexent une table de
descripteurs propre au processus, maintenue par le noyau. Celle-ci indexe à son
tour une table globale des fichiers ouverts par tous les processus, qui
enregistre le mode d'ouverture (lecture, écriture, ajout) et indexe une
troisième table, celle des inœuds, qui décrit les fichiers réels. Le processus
n'accède jamais directement à ces tables : il passe le descripteur au noyau par
un appel système, et le noyau agit en son nom.

```txt
Processus individuels          Réserve partagée
          +------+            +------------------+
Processus A | fd 1 | ----+---> | pointe /dev/tty |
          +------+     |      +------------------+
Processus B | fd 1 | ----+
          +------+            +------------------+
Processus C | fd 1 | --------> | pointe un fichier |
          +------+            +------------------+
```

Chaque processus a donc ses propres descripteurs, mais plusieurs peuvent
désigner le même fichier de destination — ce qui est exactement ce que fait un
terminal partagé par plusieurs commandes.

La distinction entre `stdout` et `stderr` est une **convention**, pas une
contrainte technique : les deux sont branchés sur le terminal par défaut, donc
les deux s'affichent. L'intérêt est de pouvoir les séparer *ensuite* : filtrer
la sortie utile, journaliser les erreurs, ou taire l'une sans taire l'autre.

> **Bonne pratique.** Envoyez vos propres messages d'erreur sur `stderr`. C'est
> une convention, et elle est très commode quand les applications la
> respectent — alors respectez-la.
>
> ```bash
> echo "Erreur : fichier introuvable" >&2
> ```

### Rediriger vers un fichier

```bash
$ echo "C'était une nuit sombre et orageuse." > histoire
$ cat histoire
C'était une nuit sombre et orageuse.
```

L'opérateur `>` ouvre une redirection de sortie. Elle ne s'applique qu'à une
commande, et elle est effectuée **par bash, avant** que la commande ne soit
lancée. Bash ne vérifie pas que le fichier existe : il l'ouvre, et s'il
existait, son contenu précédent est perdu. S'il n'existait pas, il est créé
vide.

```bash
commande > fichier       # stdout vers fichier (écrase)
commande 1> fichier      # identique : 1 est le FD par défaut de >
commande >> fichier      # stdout vers fichier (ajoute à la fin)
commande < fichier       # fichier comme stdin
commande 0< fichier      # identique : 0 est le FD par défaut de <
commande 2> fichier      # stderr seulement
commande 2>> fichier     # stderr, en ajout
commande > /dev/null     # jeter la sortie
```

`set -C` (ou `set -o noclobber`) fait refuser à `>` d'écraser un fichier
existant ; `>|` passe outre ponctuellement.

La redirection peut porter sur une **commande composée** entière, ce qui est
souvent plus propre que de la répéter :

```bash
for rep in /home/*; do
    rm "$rep/secret"
done 2> erreurs
```

Le `2>` est sur le `done`, pas sur le `rm`. Bash ouvre `erreurs` et y branche
`stderr` avant le début de la boucle, le referme à la fin, et chaque commande
exécutée dans la boucle hérite du descripteur déjà ouvert. Une seule ouverture,
un seul fichier, toutes les erreurs de la boucle.

`/dev/null` est un fichier spécial toujours vide, quoi qu'on y écrive : un
périphérique virtuel, parfois appelé le « seau à bits ». Y rediriger une sortie
la fait disparaître.

> **Note.** Rediriger vers `/dev/null` ne coûte rien : le noyau court-circuite
> l'écriture dès qu'il reconnaît ce périphérique.

### Dupliquer un descripteur, et pourquoi l'ordre compte

Comment taire complètement une commande — sortie **et** erreurs ? La réponse
naïve est fausse :

```bash
# Incorrect
grep motif fichier 'pas un fichier' > journal 2> journal
```

Nous venons de créer deux descripteurs **indépendants** pointant sur le même
fichier, chacun avec sa propre position d'écriture. Le résultat n'est pas
défini : les écritures de l'un peuvent écraser celles de l'autre.

```bash
$ echo "Je suis une phrase très fière, avec beaucoup de mots, rien que pour vous." > fichier2
$ grep fière fichier2 'pas un fichier' > journal 2> journal
$ cat journal
grep: pas un fichier: Aucun fichier ou dossier de ce type
coup de mots, rien que pour vous.
```

`grep` a écrit la phrase via le FD 1, positionné au début du fichier ; puis le
message d'erreur via le FD 2, positionné *lui aussi* au début. La seconde
écriture a écrasé le début de la première.

La solution est de **dupliquer** un descripteur plutôt que d'en ouvrir un
second :

```bash
grep motif fichier 'pas un fichier' > journal 2>&1
```

**Lisez les redirections de gauche à droite** — c'est l'ordre dans lequel bash
les traite. D'abord `stdout` est branché sur `journal`. Ensuite `2>&1`
*duplique* le FD 1 et place la copie dans le FD 2. Les deux descripteurs
partagent dès lors la même position d'écriture ; les écritures de l'un et de
l'autre s'enchaînent proprement.

Inverser l'ordre change tout :

```bash
grep motif fichier 'pas un fichier' 2>&1 > journal
```

Ici, `2>&1` duplique le FD 1 **tel qu'il est alors**, c'est-à-dire pointant sur
le terminal ; puis `>` branche `stdout` sur `journal`. Résultat : la sortie
normale est journalisée, les erreurs continuent de s'afficher. C'est
l'inverse de ce qu'on voulait.

Bash offre un raccourci pour le cas courant :

```bash
commande &> journal        # équivaut à > journal 2>&1
commande &>> journal       # en ajout
commande > journal 2>&1    # la forme portable, à préférer dans les scripts
```

`&>` n'existe pas dans le shell Bourne ; reconnaissez-le quand vous le lisez,
préférez la forme explicite quand vous l'écrivez.

Le cas inverse — envoyer `stdout` sur `stderr` — sert à journaliser :

```bash
echo "message de diagnostic" >&2
```

### Ouvrir ses propres descripteurs

Les descripteurs 0, 1 et 2 sont attribués d'office. Les descripteurs 3 à 9 sont
libres, à condition de les ouvrir.

```bash
exec 3<> /tmp/foo        # ouvrir le FD 3 en lecture-écriture
echo "test" >&3          # y écrire
exec 3>&-                # le fermer

# Sauvegarder stdout, le détourner, puis le restaurer
exec 4>&1                # sauvegarde
exec 1> journal.txt      # tout stdout va dans le fichier
echo "cette ligne est journalisée"
exec 1>&4 4>&-           # restauration, et fermeture de la sauvegarde
echo "cette ligne revient au terminal"

# Lire deux fichiers en parallèle
exec 3< fichier1
exec 4< fichier2
read -r ligne1 <&3
read -r ligne2 <&4
exec 3<&- 4<&-
```

Bash 4.1 ajoute une allocation automatique, qui évite de choisir un numéro au
risque de collision :

```bash
exec {fd}< fichier       # bash choisit un numéro libre et le place dans $fd
read -r ligne <&"$fd"
exec {fd}<&-
```

### Les documents en place (*here-documents*)

Parfois, stocker des données dans un fichier est disproportionné. On n'en a
qu'un peu — assez peu pour tenir commodément dans le script lui-même. Le
*here-document* répond à ce besoin : il fournit à une commande, sur son entrée
standard, un bloc de texte écrit sur place. C'est une redirection, pas une
syntaxe à part, et elle sert principalement à quatre choses :

- produire un fichier de configuration ;
- transmettre une suite de commandes à une machine distante par `ssh` ;
- piloter une commande interactive — `bc`, `sqlite3`, `mysql`, `ftp`, `mail` ;
- écrire dans un script une chaîne multiligne lisible.

```bash
$ grep fière <<FIN
> Je suis une phrase fière.
> Et moi une phrase modeste.
> FIN
Je suis une phrase fière.
```

Le `>` en début des lignes suivantes n'est pas une redirection : c'est `PS2`,
l'invite de continuation, que bash affiche tant qu'il attend la suite. Zsh, le
shell par défaut de macOS, affiche `heredoc>` au même endroit, ce qui est plus
explicite. Pour abandonner la saisie sans exécuter la commande, tapez
<kbd>Ctrl-C</kbd> ; pour la terminer, écrivez le délimiteur seul sur sa ligne.

La syntaxe générale est :

```
commande <<[-] [']DÉLIMITEUR[']
   … corps du document …
DÉLIMITEUR
```

On choisit un mot qui sert de **sentinelle**. Ce peut être n'importe quel mot ;
`EOF`, `FIN` et `END` sont les usages. Choisissez-en un qui ne peut pas
apparaître dans vos données. Toutes les lignes qui suivent la première
occurrence de la sentinelle, jusqu'à la seconde, deviennent l'entrée standard
de la commande. La seconde occurrence doit être **seule sur sa ligne**, sans
espace ni avant, ni après — la seule exception étant les tabulations de tête
quand on emploie `<<-`.

#### Les expansions ont lieu dans le corps

Par défaut, bash développe le corps du document : variables, substitutions de
commande, arithmétique. Il n'y applique en revanche **ni découpage en mots, ni
globbing** — le texte garde sa forme, seules les expansions de valeurs opèrent.

```bash
$ nom="Alice"
$ cat <<FIN
> Bonjour $nom, nous sommes le $(date +%A).
> Dans deux ans : $((2026 + 2)).
> FIN
Bonjour Alice, nous sommes le mardi.
Dans deux ans : 2028.
```

#### Protéger le délimiteur pour tout prendre au pied de la lettre

Si le mot délimiteur est **cité** — `'FIN'`, `"FIN"` ou `\FIN` — bash n'effectue
**aucune** expansion dans le corps. Essayez l'exemple avec et sans les
guillemets pour voir la différence :

```bash
$ cat <<'XYZ'
> Mon répertoire personnel est $HOME
> Le coût est de $12, et $(date) n'est pas exécuté.
> XYZ
Mon répertoire personnel est $HOME
Le coût est de $12, et $(date) n'est pas exécuté.
```

C'est la forme à employer dès que le corps contient du code destiné à être lu
par quelqu'un d'autre — un script à écrire sur le disque, une configuration, un
programme `awk`, une commande à exécuter à distance. Le délimiteur cité est la
règle, le délimiteur nu l'exception.

#### `<<-` : indenter sans polluer les données

Normalement, un *here-document* ne s'indente pas. Les espaces que vous mettez
pour aligner votre code apparaissent dans l'entrée standard de la commande, et
le délimiteur de fin doit être collé en début de ligne.

```bash
echo "Testons abc :"
if [[ abc = a* ]]; then
    cat <<FIN
        abc semble commencer par un a !
FIN
fi
```

Ce qui donne :

```
Testons abc :
        abc semble commencer par un a !
```

L'indentation du corps est passée telle quelle. On peut évidemment désindenter
le bloc, mais cela ruine l'alignement du script. L'opérateur `<<-` existe pour
cela : bash **retire les tabulations en tête** de chaque ligne du corps avant
de les transmettre à la commande — et il les retire aussi devant le
délimiteur de fin, qui peut donc être indenté lui aussi.

```bash
if [[ abc = a* ]]; then
	cat <<-FIN
	abc semble commencer par un a !
	La ligne de fin peut être indentée elle aussi.
	FIN
fi
```

Un point crucial, et une source d'énervement réelle : **`<<-` ne retire que les
tabulations, jamais les espaces**. Un éditeur configuré pour convertir les
tabulations en espaces — ce qui est la configuration par défaut de beaucoup
d'entre eux — fait silencieusement échouer la construction : le délimiteur
indenté avec des espaces n'est plus reconnu, et bash lit le reste du script
comme des données jusqu'à la fin du fichier. L'erreur se présente alors sous une
forme déroutante : « *warning: here-document delimited by end-of-file* ».

Deuxième point, moins connu : `<<-` retire **toutes** les tabulations de tête,
pas seulement la première. Une indentation imbriquée faite de tabulations
disparaît donc entièrement de la sortie. La technique consiste à employer les
deux caractères pour deux rôles distincts : la **tabulation** pour le niveau
d'indentation du script, que bash retirera, et les **espaces** pour
l'indentation du contenu, qu'il conservera.

```bash
generer_page() {
	cat <<-FIN
	<html>
	<head>
	    <title>$1</title>
	</head>
	<body>
	    <h1>$1</h1>
	</body>
	</html>
	FIN
}

generer_page "Ma page"
```

Les lignes `<title>` et `<h1>` sont indentées d'une tabulation — retirée — puis
de quatre espaces — conservés. La sortie garde la structure du HTML sans garder
celle du script :

```html
<html>
<head>
    <title>Ma page</title>
</head>
<body>
    <h1>Ma page</h1>
</body>
</html>
```

#### Un *here-document* est une redirection comme les autres

Techniquement, les documents en place et les chaînes en place sont des
redirections ordinaires. Elles peuvent donc **coexister avec d'autres**
redirections sur la même ligne, toutes évaluées dans l'ordre habituel.

```bash
$ cat <<FIN > fichier
> Mon répertoire est $HOME
> FIN
$ cat fichier
Mon répertoire est /home/moi
```

```bash
# Vers un autre descripteur que stdin
commande 3<<FIN
données sur le FD 3
FIN

# Dans un tube : le document alimente la première commande
cat <<FIN | sort | uniq -c
pomme
poire
pomme
FIN

# En entrée d'une commande qui compte
wc -l <<FIN
une
deux
FIN
```

#### Les usages canoniques

**Le message d'aide.** L'emploi le plus répandu — vider de la documentation
vers l'utilisateur :

```bash
usage() {
    cat <<FIN
Usage : $0 [-x] [-v] [-z] [fichier …]

Une courte explication du fonctionnement.
Quelques lignes suffisent ; au-delà, c'est une page de manuel qu'il faut.
FIN
}
```

**Écrire un fichier de configuration.** Délimiteur cité, pour que le contenu
arrive intact :

```bash
cat > /etc/monapp.conf <<'FIN'
# Ne pas éditer : fichier généré
listen = 0.0.0.0:8080
log_format = $remote_addr "$request"
FIN
```

Si le fichier de destination demande les droits du superutilisateur, c'est la
commande d'écriture qu'il faut élever, pas la redirection — `sudo cat > …`
échoue, parce que c'est le shell non privilégié qui ouvre le fichier. `tee` est
la réponse :

```bash
sudo tee /etc/monapp.conf <<'FIN' > /dev/null
listen = 0.0.0.0:8080
FIN
```

Il arrive qu'on veuille développer *certaines* variables et pas d'autres. Le
délimiteur nu, combiné à un `\$` devant celles à préserver, le permet — c'est
le cas d'une configuration qui contient ses propres variables :

```bash
DOMAINE=exemple.fr

cat <<FIN > /tmp/nginx.conf
server {
    listen 80;
    server_name $DOMAINE;
    root /var/www/$DOMAINE/html;

    location / {
        try_files \$uri \$uri/ =404;
    }
}
FIN
```

`$DOMAINE` est développé par bash ; `\$uri` est écrit littéralement, et sera lu
par nginx. Quand le nombre d'échappements commence à dépasser le nombre
d'expansions voulues, revenez au délimiteur cité et construisez la
substitution avec `sed` ou `envsubst`.

**Alimenter un interpréteur.** `bc`, `sqlite3`, `mysql`, `ftp`, `mail`,
`gnuplot` acceptent tous leurs instructions sur l'entrée standard :

```bash
bc -l <<'FIN'
scale = 10
4 * a(1)
FIN

sqlite3 base.db <<'FIN'
CREATE TABLE IF NOT EXISTS mesures (date TEXT, valeur REAL);
.mode csv
.import mesures.csv mesures
FIN

sudo mysql <<'FIN'
CREATE DATABASE monapp;
USE monapp;
CREATE TABLE utilisateurs (
    id INT AUTO_INCREMENT PRIMARY KEY,
    nom VARCHAR(100)
);
FIN
```

Le délimiteur est cité dans les trois cas : ces instructions contiennent des
`$`, des guillemets et des points-virgules, et doivent parvenir intactes à
l'interpréteur.

**Exécuter un bloc de commandes à distance.** C'est ici que le choix du
délimiteur devient une question de correction, et non de style :

```bash
# Le corps est développé LOCALEMENT avant l'envoi
ssh -T utilisateur@machine 'bash -s' <<FIN
echo "Répertoire local : $PWD"
echo "Répertoire distant : \$PWD"
FIN
# $PWD est développé ici ; \$PWD est envoyé tel quel et développé là-bas

# Délimiteur cité : rien n'est développé localement
ssh -T utilisateur@machine 'bash -s' <<'FIN'
cd /opt/app
git pull
systemctl restart app
FIN
```

Deux options méritent une explication.

`bash -s` dit au shell distant de lire ses commandes sur l'entrée standard.
Sans cet argument, `ssh` démarre un shell de connexion, qui affiche d'abord sa
bannière d'accueil — le message du jour — au milieu de votre sortie.

`-T` évite l'allocation d'un pseudo-terminal, dont `ssh` n'a pas besoin ici et
dont l'absence provoque sinon l'avertissement « *Pseudo-terminal will not be
allocated because stdin is not a terminal* ».

La règle de choix, pour ce cas précis : **délimiteur cité par défaut**, puisque
les commandes sont destinées à la machine distante ; délimiteur nu seulement
quand une valeur locale doit effectivement voyager, et alors `\$` devant toutes
les autres.

**Capturer un bloc dans une variable.** Deux formes, qui ne se valent pas :

```bash
# Avec une substitution de commande : la parenthèse fermante va sur la ligne
# qui suit le délimiteur
texte=$(cat <<'FIN'
Première ligne
Deuxième ligne
FIN
)
printf '%s\n' "$texte"
```

La substitution de commande supprime tous les retours à la ligne finaux, et
coûte un sous-processus (`cat`). Sans guillemets à l'affichage, le shell
recollerait toutes les lignes en une seule.

```bash
# Avec read : pas de sous-processus, et les retours à la ligne survivent
IFS= read -r -d '' texte <<'FIN'
Première ligne
Deuxième ligne
FIN
printf '%s' "$texte"
```

`IFS=` préserve les espaces de début et de fin de ligne. `-d ''` fait lire
jusqu'à un octet nul au lieu d'un retour à la ligne, donc la totalité du
document. `-r` empêche l'interprétation des contre-obliques.

> **Attention.** Dans un script sous `set -e`, cette forme arrête le script :
> `read` atteint la fin de l'entrée sans avoir rencontré son délimiteur `''`, et
> renvoie donc un code non nul, bien qu'il ait correctement rempli la variable.
> Écrivez `IFS= read -r -d '' texte <<'FIN' || true`.

#### Les erreurs classiques

Cinq fautes reviennent sans cesse. Elles valent d'être connues, parce que les
messages d'erreur de bash ne désignent pas l'endroit du problème.

**Un espace devant ou derrière le délimiteur de fin.** Le délimiteur doit
occuper la ligne entière. Une seule espace à la suite suffit à le rendre
méconnaissable, et bash avale alors tout le reste du fichier comme des données.

```bash
cat <<FIN
Bonjour
FIN
echo "cette ligne ne s'exécute jamais"
```

Si la ligne `FIN` se termine par une espace, voici ce que donne le script :

```
script.sh: line 4: warning: here-document at line 1 delimited by end-of-file (wanted `FIN')
Bonjour
FIN 
echo "cette ligne ne s'exécute jamais"
```

Le `echo` n'est pas exécuté, il est affiché. Le même avertissement apparaît
quand le délimiteur de fin manque, ou qu'il est mal orthographié. Quand vous le
voyez, allez examiner la ligne du délimiteur, caractère par caractère.

**Des espaces au lieu de tabulations avec `<<-`.** Déjà dit, et répété ici
parce que c'est le plus fréquent : `<<-` ne retire que des tabulations. Indenté
avec des espaces, le délimiteur n'est plus reconnu, et le script échoue.

**`echo` à la place de `cat`.** `echo` ne lit pas son entrée standard ; il
n'affiche que ses arguments. Un *here-document* passé à `echo` est simplement
ignoré :

```bash
echo <<FIN      # affiche une ligne vide
Bonjour
FIN
```

Employez `cat` pour afficher, `tee` pour afficher et écrire en même temps.

**Une expansion non voulue.** Le délimiteur nu développe tout ce qui ressemble
à une variable, y compris ce qui n'en est pas une :

```bash
$ cat <<FIN
> Le prix est de $5.00
> FIN
Le prix est de .00
```

Bash a lu `$5` comme le cinquième paramètre positionnel, qui n'est pas défini,
et l'a remplacé par rien. Deux parades : échapper le dollar (`\$5.00`) ou citer
le délimiteur (`<<'FIN'`). Dès qu'un corps contient des sommes, des expressions
régulières ou du code, citez le délimiteur.

**Un délimiteur qui apparaît dans les données.** `EOF` est si répandu qu'il
finit par figurer dans le texte transmis — un script qui écrit lui-même un
script, par exemple. Choisissez une sentinelle improbable
(`FIN_DE_CONFIG_NGINX`) plutôt que de déboguer une troncature silencieuse.

#### La chaîne en place (*here-string*)

Plus compacte, et souvent plus appropriée : l'opérateur `<<<` fournit sur
l'entrée standard la chaîne qui le suit, suivie d'un retour à la ligne.

```bash
$ grep fière <<< "Je suis une phrase fière."
Je suis une phrase fière.

$ grep fière <<< "$USER siège fièrement dans $HOSTNAME."
moi siège fièrement dans ma-machine.
```

Le mot subit l'expansion du tilde, des paramètres, de l'arithmétique et des
commandes, puis la suppression des guillemets — mais ni découpage en mots, ni
*globbing*.

Les chaînes en place sont plus courtes, moins envahissantes et globalement plus
commodes que leur encombrant cousin. Surtout, **elles ne créent pas de
sous-shell**, contrairement au tube. Beaucoup de gens écrivent
`echo "$var" | commande` pour transmettre le contenu d'une variable ; `<<<` est
la bonne réponse, plus légère pour le shell comme pour la lecture :

```bash
$ echo 'Replier cette phrase bavarde.' | fmt -t -w 20
Replier cette
   phrase bavarde.
$ fmt -t -w 20 <<< 'Replier cette phrase bavarde.'
Replier cette
   phrase bavarde.
```

C'est aussi la façon correcte d'alimenter une boucle `while read` sans perdre
les variables qu'elle affecte — nous y revenons avec les tubes.

#### Récapitulatif

| Forme | Expansions dans le corps | Indentation | Portabilité |
|---|---|---|---|
| `<<FIN` | oui (`$var`, `$( )`, `$(( ))`) | aucune | POSIX |
| `<<'FIN'` | aucune | aucune | POSIX |
| `<<"FIN"` | aucune — identique à `<<'FIN'` | aucune | POSIX |
| `<<-FIN` | oui | tabulations retirées | POSIX |
| `<<-'FIN'` | aucune | tabulations retirées | POSIX |
| `<<< "chaîne"` | oui, sur une ligne | — | bash, ksh, zsh |

Et les combinaisons à retenir telles quelles :

| Forme | Usage |
|---|---|
| `cat <<'FIN' > fichier` | écrire un fichier, contenu littéral |
| `sudo tee fichier <<'FIN' > /dev/null` | écrire un fichier privilégié |
| `cat <<FIN \| commande` | passer le document dans un tube |
| `var=$(cat <<'FIN' … FIN` + `)` | capturer le document dans une variable |
| `ssh machine 'bash -s' <<'FIN'` | exécuter un bloc à distance |
| `commande <<< "$var"` | passer une variable à un filtre |

> **Bonne pratique.** Les longs documents en place sont généralement une
> mauvaise idée : un script doit contenir de la logique, pas des données. Si
> votre script a besoin d'un gros document, livrez-le dans un fichier à part.
> Les chaînes en place, en revanche, servent très souvent — surtout pour
> transmettre le contenu d'une variable à un filtre comme `grep` ou `sed`.

> **Note d'implémentation.** Bash matérialise le corps du document avant de
> lancer la commande. Historiquement dans un fichier temporaire ; depuis
> bash 5.1, par un tube quand le corps est assez petit. C'est transparent, sauf
> pour un point : l'entrée standard d'un *here-document* n'est pas toujours
> « déplaçable » (*seekable*), ce qui peut gêner les rares programmes qui
> remontent dans leur entrée.

### Les tubes

Vous savez désormais brancher un descripteur sur un fichier. Reste à connecter
directement la sortie d'un programme à l'entrée d'un autre.

Il existe une solution explicite, qui éclaire le mécanisme : le tube nommé.

```bash
$ mkfifo montube
$ grep ours montube &
[1] 32635
$ printf '%s\n' rat vache cerf ours serpent > montube
ours
```

`mkfifo` crée un fichier spécial de type FIFO (*First In, First Out*). Ce n'est
pas un fichier ordinaire : il ne contient jamais vraiment de données. Une
lecture sur un FIFO **bloque** jusqu'à ce qu'un autre processus y écrive, et une
écriture bloque jusqu'à ce qu'un autre processus y lise. D'où le `&` dans
l'exemple : `grep` attend, en arrière-plan, et nous pouvons continuer à taper.

Ces fichiers temporaires sont une gêne réelle : il faut un répertoire où écrire,
penser à nettoyer, et s'assurer que les deux extrémités sont bien présentes
sous peine de blocage. D'où le **tube**, qui fait la même chose sans fichier :

```bash
$ printf '%s\n' rat vache cerf ours serpent | grep ours
ours
```

L'opérateur `|` connecte la sortie standard de la commande de gauche à l'entrée
standard de celle de droite. L'ensemble des commandes ainsi reliées s'appelle
un **pipeline**. Les FIFO sont d'ailleurs appelés *tubes nommés* : même
mécanisme, accessible par un nom de fichier.

```bash
# stderr n'entre pas dans le tube par défaut
commande 2>&1 | moins          # l'y faire entrer explicitement
commande |& moins              # raccourci bash, équivalent

# Voir et enregistrer en même temps
commande | tee journal.txt
commande | tee -a journal.txt | grep ERREUR
```

#### Chaque étape est un sous-shell

C'est le point à retenir absolument. **L'opérateur de tube crée un sous-shell
pour chaque commande.** Toute variable que vous modifiez ou créez dans la
seconde commande reste inchangée en dehors.

```bash
$ message=Test
$ echo 'Salut, le monde !' | read message
$ echo "Le message est : $message"
Le message est : Test
$ echo 'Salut, le monde !' | { read message; echo "Le message est : $message"; }
Le message est : Salut, le monde !
$ echo "Le message est : $message"
Le message est : Test
```

Dès que le pipeline se termine, les sous-shells qu'il a créés meurent, et avec
eux toutes les modifications qu'ils portaient.

C'est la cause du grand classique « mes variables disparaissent après la
boucle » :

```bash
# BUG : total vaut 0 après la boucle
total=0
cat fichier | while read -r ligne; do
    (( total += ${#ligne} ))
done
echo "$total"       # → 0

# Correct : pas de tube — redirection
total=0
while read -r ligne; do
    (( total += ${#ligne} ))
done < fichier
echo "$total"       # → correct

# Correct aussi : chaîne en place
while read -r ligne; do …; done <<< "$contenu"

# Ou substitution de processus
while read -r ligne; do …; done < <(commande)
```

`shopt -s lastpipe` fait exécuter la **dernière** étape d'un pipeline dans le
shell courant, ce qui résout le problème — mais seulement si le contrôle des
tâches est désactivé, donc en pratique seulement dans les scripts.

#### Le code de retour d'un pipeline

Par défaut, un pipeline renvoie le code de sa **dernière** commande. Une erreur
en amont est donc invisible :

```bash
$ commande_inexistante | sort
$ echo $?
0                    # sort a réussi — l'échec en amont est perdu
```

Deux outils :

```bash
set -o pipefail      # le pipeline échoue si n'importe quelle étape échoue

# PIPESTATUS : le code de chaque étape
commande1 | commande2 | commande3
echo "${PIPESTATUS[@]}"      # → par exemple : 0 1 0
```

`PIPESTATUS` est écrasé par la commande suivante, `echo` compris. Copiez-le si
vous devez l'examiner plusieurs fois : `codes=("${PIPESTATUS[@]}")`.

> **Bonne pratique.** Les tubes sont un moyen très séduisant de post-traiter la
> sortie d'un programme ; attention à ne pas en abuser. Si votre pipeline
> compte trois applications ou plus, demandez-vous si l'une des commandes
> précédentes n'offre pas déjà la fonctionnalité que vous ajoutez en bout de
> chaîne. Chaque étage coûte un sous-shell et un chargement de programme, et
> rend la logique plus difficile à suivre.

### La substitution de processus

Cousine du tube, la **substitution de processus** existe en deux formes,
`<(commande)` et `>(commande)`. Elle offre les avantages des fichiers
temporaires ou des tubes nommés sans qu'il faille les créer soi-même. Chaque
fois que vous pensez avoir besoin d'un fichier temporaire, c'est peut-être
qu'une substitution de processus suffit.

`<(commande)` exécute la commande et vous rend un **nom de fichier** où lire sa
sortie. L'avantage sur le tube est décisif : on peut passer ce nom en argument
à une commande qui exige un fichier.

```bash
# Comparer deux fichiers non triés, sans fichiers temporaires
diff <(sort fichier1) <(sort fichier2)

# Comparer la sortie de deux commandes
diff -y <(head -n 1 dictionnaire) <(tail -n 1 dictionnaire)
```

Sans cette construction, il faudrait écrire deux fichiers, les comparer, puis
les effacer. Ce que bash passe réellement à `diff` est visible en préfixant par
`echo` :

```bash
$ echo diff -y <(head -n 1 dict) <(tail -n 1 dict)
diff -y /dev/fd/63 /dev/fd/62
```

Les `/dev/fd/NN` sont les descripteurs que bash a ouverts pour vous. Sur
d'autres systèmes, l'implémentation diffère et un FIFO temporaire apparaît à la
place :

```
$ echo <(cat /dev/null)
/var/tmp//sh-np-605454726
```

La forme `>(commande)` fait l'inverse : elle fournit un nom de fichier où
*écrire*, et ce qui y est écrit alimente l'entrée standard de la commande. Elle
est plus rare, mais résout élégamment le cas du double traitement :

```bash
# Journaliser la sortie et la compresser en un seul passage
commande > >(tee journal.txt) 2> >(tee erreurs.txt >&2)
producteur | tee >(gzip > archive.gz) | analyse
```

> **Bonne pratique.** La substitution de processus donne une façon concise de
> créer des tubes nommés automatiquement. Elle est moins souple qu'un FIFO créé
> à la main, mais parfaite pour les commandes courantes comme `diff` qui
> réclament des noms de fichiers en entrée.

### Le `cat` inutile

Un mot, parce que l'erreur est omniprésente dans les exemples qui circulent.
`cat` sert à **concaténer** plusieurs fichiers, ou à jeter un œil rapide à un
contenu depuis l'invite. Il ne sert pas à alimenter une commande.

```bash
cat fichier | grep motif        # un processus de trop
grep motif fichier              # grep sait ouvrir un fichier
grep motif < fichier            # ou passez par une redirection

cat fichier | wc -l             # idem
wc -l < fichier
```

Au-delà du processus superflu, le tube **prive la commande de la possibilité de
se déplacer dans son entrée**, puisqu'un tube n'est pas déplaçable. Une
application conçue pour lire son entrée standard de façon générale s'appelle un
**filtre** ; c'est la bonne façon de concevoir un outil, car l'utilisateur peut
alors lui donner ce qu'il veut par redirection.

---

## 1.8 Étape 6 — Processus et contrôle des tâches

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
moment où vous appuyez sur <kbd>Entrée</kbd>. Le premier `test ?` est l'écho du
terminal, le second est `cat` qui écrit sur sa sortie standard — le même écran.
<kbd>Ctrl-D</kbd> indique la fin de fichier, `cat` cesse de lire et se termine,
bash reprend la main. Le chapitre 3 détaille ces modes.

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
répond pas, car celui-là ne peut pas être intercepté et ne laisse rien nettoyer.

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
réponses : ils conservent la session entière, interactive, et permettent de s'y
rebrancher. Le chapitre 3 y revient.

### `coproc`

Mentionnons pour mémoire la **co-routine** : un processus lancé en arrière-plan
dont bash conserve les deux extrémités du tube, permettant un dialogue
bidirectionnel.

```bash
coproc BC { bc -l; }
echo "4 * a(1)" >&"${BC[1]}"
read -r pi <&"${BC[0]}"
echo "$pi"                     # 3.14159265358979323844
```

C'est rarement nécessaire, mais c'est le seul moyen, en bash pur, de maintenir
une conversation avec un processus persistant.

---

## 1.9 Étape 7 — Orchestration

Nous passons au régime *batch*. Plus personne devant l'écran : bash exécute
seul, et doit décider seul.

### Décider : le code de retour comme booléen

Il n'y a pas de type booléen dans le shell. La condition d'un `if` n'est pas une
expression, c'est **une commande dont on regarde le code de retour**. Zéro vaut
vrai.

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

`&&` et `||` ont la même priorité et s'évaluent de gauche à droite : `a && b ||
c` n'est pas un « si-alors-sinon », et le `c` s'exécute aussi si `b` échoue.
Pour un vrai choix, écrivez un `if`.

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
traiter correctement une chaîne vide ou un nom contenant un espace ; avec `[[`,
les guillemets sont superflus : `if [[ -f $fichier ]]`.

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
`${BASH_REMATCH[1]}` vaudrait `es` si l'utilisateur avait tapé `yes` en entier.

La correspondance de motifs (*globbing*) vient par-dessus, gratuitement. Si vous
êtes moins regardant sur la façon de taper « oui » :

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
[[ $(date) =~ ^ven\ ...\ 13 ]] && echo "vendredi 13 !"
```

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
entre 0 et 255. Pour renvoyer des données, écrivez-les sur la sortie standard et
capturez-les.

```bash
# Mauvais : passer par une variable globale
calculer() { resultat=$((2 + 2)); }

# Bien : stdout pour les données, return pour l'état
calculer() { echo $((2 + 2)); }
valeur=$(calculer)
```

**Les arguments sont ceux de la fonction.** Dans une fonction, `$1`, `$@`, `$#`
désignent les arguments de la fonction, non ceux du script. `$0` reste le nom du
script.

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

`shift` supprime le premier paramètre : `$2` devient `$1`, `$3` devient `$2`, et
ainsi de suite. Cela permet d'écrire une boucle qui traite indéfiniment `$1`.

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
tant qu'il commence par `-` s'occupe des options, puis, quand toutes les options
ont été traitées et consommées, tout ce qui reste dans `"$@"` est présumé être
un nom de fichier à traiter.

`getopts` fait le même travail pour les options courtes, de façon plus compacte,
mais ne gère pas les options longues :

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

`-r` devrait être systématique : sans lui, `read` interprète les contre-obliques
et vous perdez les données.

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

`set -e` était une tentative d'ajouter au shell une « détection automatique des
erreurs » : faire avorter le shell dès qu'une erreur survient, pour éviter
d'écrire `|| exit 1` après chaque commande importante. En pratique, cela
fonctionne mal.

La raison est structurelle. Dans un shell, l'essentiel du travail qui vous
intéresse est fait par des programmes externes. Le shell ne peut pas savoir si
un programme externe a rencontré quelque chose qu'il considère comme une erreur
— et même s'il le pouvait, il ne saurait pas si cette erreur est importante au
point d'interrompre tout le programme, ou s'il faut continuer.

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

Si le répertoire n'existe pas, `[` renvoie non zéro. Nous ne voulons évidemment
pas que le script avorte dans ce cas : la branche `else` est là pour ça. Les
implémenteurs ont donc créé un ensemble de règles spéciales — « les commandes
qui font partie d'un test `if` sont immunisées », « les commandes d'un tube,
sauf la dernière, sont immunisées ».

Ces règles sont extrêmement tortueuses, et elles échouent encore à attraper des
cas d'une simplicité remarquable. Pire : elles changent d'une version de bash à
l'autre, bash tentant de suivre une définition POSIX particulièrement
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

## 1.10 Étape 8 — Signaux et nettoyage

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
reçoit `SIGPIPE` et meurt. C'est voulu, et c'est ce qui permet aux pipelines de
s'arrêter sans que l'amont tourne indéfiniment.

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

**Terminer avec le bon code.** Un processus tué par le signal N doit sortir avec
128 + N — 130 pour `SIGINT`. Les outils qui vous appellent comptent sur cette
convention pour distinguer une interruption d'un échec.

Enfin, un `trap` ne s'exécute pas au milieu d'une commande externe bloquante :
bash attend la fin de la commande en cours avant de traiter le signal. Un script
en plein `sleep 300` ne réagit pas immédiatement à <kbd>Ctrl-C</kbd>. La parade,
quand la réactivité compte, est de lancer la commande longue en arrière-plan et
de l'attendre avec `wait` — qui, lui, est interrompu par un signal.

---

## 1.11 Bonnes pratiques, rassemblées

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

## 1.12 Les limites de bash

Un chapitre honnête sur bash doit dire où il s'arrête. Et la réponse la plus
juste est celle annoncée en ouverture : bash ne joue pas dans la même catégorie
que Java ou Python. Ce n'est pas un langage généraliste concurrent, c'est un
langage d'**ordonnancement de commandes**. Cela change complètement la façon
d'évaluer ses forces et ses faiblesses — car on ne reproche pas à un chef de
gare de ne pas construire les trains.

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
programmes existants* autour de flux de texte ; on passe à `awk`, Perl ou Python dès qu'il
faut de la *logique* et des *données structurées*.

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

**Les outils que bash ordonnance**

- GNU Coreutils : <https://www.gnu.org/software/coreutils/manual/>
- GNU Awk : <https://www.gnu.org/software/gawk/manual/>
- GNU Sed : <https://www.gnu.org/software/sed/>

Le chapitre suivant leur est consacré : bash n'est que le chef de gare, et il
est temps de regarder passer les trains.
