# Chapitre 1 — Le shell et la session

> Brouillon de rédaction. Ce fichier est la source de travail du chapitre ;
> la conversion vers `index.mom` (groff `-mom`) viendra ensuite.

Bash fait huit choses, toujours dans le même ordre. Ce chapitre couvre les
quatre premières, celles qui se déroulent avant qu'une seule commande ne soit
lancée : la session et son environnement, la ligne que vous tapez, la
résolution du nom que vous avez écrit, et les expansions qui transforment
cette ligne en la commande réellement exécutée.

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
*quelles* commandes s'exécutent, *dans quel ordre*, *sous quelle condition*,
et *comment* leurs entrées et leurs sorties se raccordent : variables, tests,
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
tâches qui ne lui appartiennent pas, et qu'il délègue. La section *Les limites
de bash* revient sur la frontière, et sur le moment où il faut en changer.

### Interactif ou non interactif

Un shell s'utilise de deux manières. En mode **interactif**, il lit les
commandes au clavier, affiche une invite, et vous rend la main après chaque
commande. En mode **non interactif**, il lit les commandes dans un fichier —
un script — et les exécute sans rien demander à personne.

La distinction n'est pas cosmétique : bash ne charge pas les mêmes fichiers de
configuration, n'active pas les mêmes fonctionnalités (l'édition de ligne et
le contrôle des tâches sont désactivés dans un script), et ne réagit pas aux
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
descripteurs de fichiers et un format : du texte. Il a plus de cinquante ans
et il fonctionne encore.

---

## 1.2 Les huit responsabilités de bash

Bash fait beaucoup de choses, et les manuels les présentent généralement par
ordre logique — la syntaxe, puis les expansions, puis les redirections. Cet
ordre est celui de l'implémentation. Il n'est pas celui de l'apprentissage.

Nous suivrons plutôt l'ordre dans lequel un utilisateur *rencontre* ces
responsabilités, du transparent au piloté : ce que bash prépare pour vous
avant que vous ne touchiez au clavier, puis ce que vous lui demandez, puis ce
qu'il finit par exécuter seul.

![Les responsabilités de bash, dans l'ordre où l'utilisateur les rencontre](assets/responsabilites-bash.png)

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
déclenche toutes les trois, dans un ordre fixe et non négociable. Comprendre
cet ordre, c'est comprendre quatre-vingts pour cent des comportements «
inexplicables » de bash.

**Le régime change la pertinence.** Certaines responsabilités n'existent que
devant un clavier (l'historique, la complétion, le contrôle des tâches),
d'autres ne servent vraiment qu'en script (l'orchestration, les `trap`), et
les plus importantes servent dans les deux cas. Un script qui plante en
production alors qu'il marchait en interactif a presque toujours buté sur
cette frontière.

> **Note de production.** L'illustration est dessinée en `pic` : la source est
> `assets/responsabilites-bash.pic`, et `assets/responsabilites-bash.png` n'en
> est qu'un aperçu pour le brouillon Markdown. Au passage en `.mom`, on
> l'insère avec `.so` entre `.PS` et `.PE`, et `pic` la compose avec le reste
> du document. L'ancien SVG reste dans `bash/` comme archive.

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

Le `LANG=C` temporaire ne change la locale que pour la durée de cette
commande. C'est l'un des idiomes les plus utiles du shell : il permet de
forcer un comportement sans polluer la session.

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
| `TERM` | type de terminal ; sert à retrouver ses capacités (partie *Le terminal*) |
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

Le répertoire courant est un attribut du **processus**, pas une variable.
C'est pour cette raison que `cd` est obligatoirement une commande interne : un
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
> interactif, et il lit pourtant `~/.bashrc`. Le mécanisme n'a rien de
> magique : bash regarde si `SSH_CLIENT` ou `SSH2_CLIENT` est dans son
> environnement, et il ne le fait que s'il a été compilé avec
> `SSH_SOURCE_BASHRC` — ce qui est le cas des paquets de la plupart des
> distributions, mais pas de tous. D'où l'idiome, en tête de nombreux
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
n'existe aucun type « chaîne Unicode » en interne. C'est la locale du
processus — `LC_CTYPE`, hérité de `LC_ALL` ou `LANG` — qui détermine comment
ces octets sont interprétés comme des caractères.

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
son appelant ; lancé par `cron` ou par un service `systemd` avec `LANG=C`,
tous ses calculs de longueur et toutes ses extractions passent en octets —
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
la bibliothèque **GNU Readline**, qu'il partage avec `gdb`, `python`, `psql`
et beaucoup d'autres. Apprendre ses raccourcis, c'est donc les apprendre une
fois pour une dizaine d'outils.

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
> La partie *Le terminal* démonte cette pile.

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

`HISTCONTROL=ignorespace` a un usage précis : préfixer une commande d'un
espace pour qu'elle ne laisse pas de trace — utile pour une commande contenant
un mot de passe.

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

`exec` sans `fork` remplace le shell lui-même — technique classique des
scripts d'enveloppe, qui évite de laisser un processus bash inutile dans
l'arbre :

```bash
#!/usr/bin/env bash
export JAVA_OPTS="-Xmx2g"
exec /usr/bin/java -jar /opt/app.jar "$@"   # bash disparaît, java prend sa place
```

### Sous-shells et groupes de commandes

Un **sous-shell** est un `fork()` de bash sans `exec()` : une copie du shell,
avec ses variables, qui exécute des commandes puis meurt. Tout ce qu'il
modifie est perdu à sa mort.

```bash
# ( ) : sous-shell — les changements sont locaux
( cd /tmp; pwd )     # → /tmp
pwd                  # → inchangé

# { } : groupe de commandes dans le shell courant — les changements persistent
{ cd /tmp; pwd; }    # → /tmp
pwd                  # → /tmp  (attention !)
```

La syntaxe de `{ }` est exigeante : des espaces après `{` et avant `}`, et un
`;` ou un retour à la ligne avant la fermeture. Ce n'est pas un bloc comme en
C, c'est une commande composée.

Créent également un sous-shell : chaque étape d'un tube, une substitution de
commande `$(…)`, une substitution de processus `<(…)`, et toute commande
lancée en arrière-plan avec `&`.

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

Les étapes 3, 4 et 5 se font en une seule passe, de gauche à droite. Les
étapes **7 et 8 sont la source de la majorité des bugs de shell**, et toutes
deux sont désactivées par les guillemets doubles. Voilà pourquoi la règle «
mettez toujours vos variables entre guillemets » n'est pas une préférence de
style, mais une conséquence directe de cet ordre.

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
syntaxique, **avant** les expansions. Aucune variable ne peut en produire.
C'est une limite de conception, et c'est aussi une protection.

### Les accolades

L'expansion des accolades vient en premier, et elle est purement textuelle :
elle ne consulte pas le système de fichiers.

```bash
echo fichier{1,2,3}.txt          # → fichier1.txt fichier2.txt fichier3.txt
echo {a..e}                      # → a b c d e
echo {01..10}                    # → 01 02 … 10  (zéros conservés)
echo {0..20..5}                  # → 0 5 10 15 20  (pas de 5 en 5)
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
oubli de configuration en message clair, au début, au lieu d'une erreur
obscure dix lignes plus loin. Le `:` initial est la commande nulle, qui ne
fait rien d'autre qu'évaluer ses arguments.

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
echo "${s^}"       # École normale  — seule la première lettre change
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
reste est littéral. Découpage en mots et *globbing* sont désactivés. **C'est
la forme à employer par défaut.**

**Guillemets simples `'…'` — tout littéral** :

```bash
echo '$HOME'        # affiche : $HOME
echo '*.txt'        # affiche : *.txt
echo 'it'\''s ok'   # un guillemet simple dans la chaîne : fermer, échapper, rouvrir
```

Rien n'est interprété — ni `$`, ni `\`, ni l'accent grave. Aucun caractère ne
peut être échappé à l'intérieur, pas même `\'`. À employer pour transmettre
une valeur telle quelle à une commande externe : expression régulière pour
`grep`, programme `awk`, requête SQL.

**ANSI-C `$'…'` — séquences d'échappement** :

```bash
echo $'bonjour\nmonde'        # retour à la ligne réel
echo $'\t→\ttabulé'           # tabulation
printf '%s\n' $'\x41'         # → A
printf '%s\n' $'\U0001F600'   # → 😀 (bash 4.2+)
IFS=$'\n'                     # idiome courant : IFS sur le seul retour à la ligne
```

`$'…'` interprète `\n`, `\t`, `\r`, `\\`, `\'`, `\xNN`, `\uNNNN`,
`\UNNNNNNNN`. C'est le seul moyen propre d'insérer un point de code Unicode
par sa valeur numérique dans un script.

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

Point important : **c'est toujours le shell qui développe le motif**, jamais
la commande. `ls *.txt` ne transmet pas `*.txt` à `ls`. D'où la nécessité de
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
d'autres pièges. À intégrer dans le cycle de développement, au même titre
qu'un compilateur.

---
