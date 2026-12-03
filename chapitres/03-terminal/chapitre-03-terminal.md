# Chapitre 3 — Le terminal, de la machine à écrire au TUI

> Brouillon de rédaction. Ce fichier est la source de travail du chapitre ;
> la conversion vers `index.mom` (groff `-mom`) viendra ensuite.

Au chapitre précédent, bash lisait des lignes et lançait des processus. On a
pris pour acquis l'endroit où ces lignes étaient tapées, et l'endroit où les
résultats s'affichaient. Ce chapitre ouvre cette boîte.

Ce qu'on appelle aujourd'hui « un terminal » est une fenêtre sur un bureau
graphique. Pourtant la fenêtre n'est que la dernière couche, et la plus
récente, d'un empilement qui a commencé avec des machines à écrire reliées par
des fils. Entre votre frappe et le caractère qui apparaît à l'écran, il y a un
pilote de périphérique, un module du noyau qui tient un tampon d'édition, une
notion de session, une notion de groupe de processus, et un dialecte de
commandes d'affichage né sur un terminal à écran de 1978.

Rien de cela n'est de l'archéologie. C'est exactement cet empilement qui
explique pourquoi `Ctrl-C` interrompt un programme mais pas tous, pourquoi les
flèches du clavier fonctionnent dans `vim` et pas dans `cat`, pourquoi une
session `ssh` interrompue laisse parfois un processus en vie, et pourquoi un
éditeur plein écran peut s'afficher sur n'importe quelle machine depuis
quarante ans sans qu'on ait jamais eu à l'y adapter.

Le plan du chapitre suit cette logique. On commence par l'histoire, parce
qu'elle est la seule explication de la forme actuelle. On décrit ensuite la
pile du noyau — trois couches, un seul nom : le *tty*. On examine les trois
façons d'obtenir un tty sous Linux, qui donnent les trois familles de
terminaux. On montre ce que cette pile ajoute par-dessus les octets : les
sessions, les groupes de processus, les signaux. On arrive alors aux codes de
contrôle, qui permettent de *placer* le texte au lieu de l'empiler, et qui
ouvrent la porte aux interfaces en mode texte. Et pour finir, on étudie le
premier et le plus durable de ces programmes : `vi`.

---

## 3.1 Le télétype, ou pourquoi tout cela a cette forme

### Un ticker de bourse, en 1869

L'ancêtre n'est pas un ordinateur. C'est le *ticker* de bourse de 1869 : une
machine électromécanique faite d'une machine à écrire, d'une longue paire de
fils, et d'une imprimante à bande de papier. Son travail était de distribuer
les cours de la bourse à distance, en temps réel.

Ce ticker a évolué vers une machine plus rapide, travaillant sur un code à
sept bits qui deviendra l'ASCII : le *téléimprimeur*, en anglais **teletype**,
abrégé en **TTY**. Les téléimprimeurs ont formé un réseau mondial, le Telex,
utilisé pour les télégrammes commerciaux. À ce stade, aucun ordinateur dans le
tableau : des machines à écrire qui se parlent entre elles, par paires de
fils.

Un téléimprimeur fonctionne par symétrie. D'un côté, il lit les touches,
encode chaque caractère, et l'envoie sur le fil. De l'autre, il reçoit des
caractères sur le fil, les décode, et les **imprime sur du papier**. Deux
canaux indépendants, un dans chaque sens, et aucune mémoire de ce qui est
passé. C'est le périphérique d'entrée-sortie parfait, et c'est aussi la
structure qu'on retrouvera, intacte, dans la fenêtre de terminal de votre
bureau.

> **Note.** Dans ce chapitre, le mot *terminal* désigne l'appareil (ou le
> programme) qui affiche les caractères et transmet les frappes. Le mot *tty*
> désigne le périphérique du côté du système, c'est-à-dire ce que le noyau
> présente aux processus. Les deux mots sont souvent employés l'un pour
> l'autre ; on les tiendra distincts ici, parce que toute la suite repose sur
> cette séparation.

### Le hasard qui a fait la forme

Dans les années 1960, les ordinateurs deviennent capables de multitâche et
d'interaction en temps réel. La ligne de commande remplace le traitement par
lots : il faut un périphérique pour taper des commandes et lire des réponses.
Les téléimprimeurs ont été utilisés pour cela parce qu'ils étaient
**disponibles sur le marché** — pas parce qu'ils étaient le bon outil.

De ce choix d'opportunité découle tout le reste. Les modèles de téléimprimeurs
étaient nombreux et incompatibles : longueur de mot, débit, contrôle de flux,
parité. Il a donc fallu une couche logicielle de compatibilité. L'approche
Unix a été de la mettre **dans le noyau**, et d'y mettre précisément ceci :

- la longueur de mot, le débit, le contrôle de flux et la parité ;
- quelques codes de contrôle élémentaires pour l'édition de la ligne en cours.

Et d'y laisser *dehors* tout le reste : les déplacements fins du curseur, les
couleurs, les attributs d'affichage. Ceux-là sont l'affaire des applications.

Cette frontière, tracée pour des raisons pratiques il y a cinquante ans, est
celle qui structure encore aujourd'hui l'environnement texte sous Linux. Le
noyau gère la *ligne* ; l'application gère l'*écran*. Tout ce chapitre est
construit sur cette coupure.

### L'écran, puis le VT100

À la fin des années 1970 arrivent les terminaux vidéo à semi-conducteurs,
dont le plus célèbre est le **VT100** de Digital Equipment Corporation. Le
papier disparaît, l'écran le remplace, et avec lui une possibilité nouvelle :
on peut *réécrire* un caractère déjà affiché. Le curseur n'est plus une
position mécanique irréversible, c'est une adresse.

Le VT100 n'a pas inventé les séquences d'échappement, mais il les a imposées.
Son jeu de commandes — hérité et normalisé plus tard sous le nom ANSI, puis
ECMA-48 — est devenu le dialecte commun. Quarante-cinq ans plus tard, votre
émulateur de terminal l'interprète encore, et c'est la raison pour laquelle la
variable d'environnement `TERM` vaut souvent `xterm-256color` : un descendant
revendiqué du VT100.

Les téléimprimeurs physiques et les terminaux vidéo ont pratiquement disparu.
Ce qui reste porte leur nom et leur forme. Comme l'écrit Linus Åkesson dans
« The TTY demystified », l'article qui a inspiré ce chapitre, l'héritage de ces
vieilles bêtes en fonte continue de rôder sous la surface. Le même auteur
prévient son lecteur dès l'introduction : ce que vous allez voir n'est pas
particulièrement élégant. Il appelle le sous-système tty « un petit fouillis
tortueux de cas particuliers », tout en rappelant qu'il est central dans la
conception de Linux et d'Unix en général.

Les deux affirmations sont vraies en même temps. C'est ce qui rend le sujet
intéressant.

---

## 3.2 Anatomie d'un tty : trois couches, un seul nom

Un tty sous Linux n'est pas un objet, c'est un empilement de trois choses que
le noyau assemble pour vous. Les nommer séparément est la seule façon de
comprendre ensuite les différences entre familles de terminaux, car toutes
jouent sur une couche et laissent les deux autres intactes.

![Pile tty, bash et application TUI — le flux d'octets dans les deux sens](tty/pile-tty-flux-octets.svg)

### Le pilote matériel

En bas, le pilote du périphérique physique. Pour un terminal au bout d'un
câble série, c'est le pilote **UART** : il gère la transmission effective des
octets, les vérifications de parité, le contrôle de flux matériel. Il ne sait
rien du texte ; il transporte des octets.

Cette couche est la seule des trois qui change vraiment selon la famille de
terminal — et dans deux cas sur trois, elle n'existe tout simplement pas.

### La discipline de ligne

Au milieu, la **discipline de ligne**. C'est le module le plus méconnu de la
pile, et c'est celui qui fait le plus de travail visible. Son implémentation
par défaut s'appelle **N_TTY** (fichier `drivers/tty/n_tty.c` dans les noyaux
actuels, historiquement `drivers/char/n_tty.c`).

La discipline de ligne assure :

- l'**édition de la ligne en cours** : effacement du caractère précédent,
  effacement du mot, effacement de la ligne, réaffichage de la ligne ;
- l'**écho** des caractères reçus, c'est-à-dire leur renvoi vers l'affichage ;
- la **conversion des fins de ligne**, notamment `\n` en `\r\n` en sortie ;
- la reconnaissance des **caractères de contrôle** qui déclenchent des
  signaux, `Ctrl-C` et `Ctrl-Z` au premier chef.

Åkesson la décrit comme « un `sed(1)` primitif au niveau du noyau ». La
formule est juste : c'est un filtre, placé entre le périphérique et le
processus, qui transforme le flux dans les deux sens.

C'est ici qu'il faut poser le point le plus contre-intuitif du chapitre :
**l'éditeur de ligne du terminal est dans le noyau**. Quand vous tapez une
commande dans un shell et que vous corrigez une faute avec la touche de
retour arrière, deux choses très différentes peuvent se passer, selon le
régime de la ligne.

#### Mode canonique et mode brut

La discipline de ligne a deux régimes principaux.

En **mode canonique** — on dit aussi *cooked*, « cuit » —, la discipline
accumule les caractères dans un tampon et ne les livre au processus qu'au
retour chariot. Tant que la ligne n'est pas terminée, le processus ne voit
*rien*. Pendant ce temps, c'est le noyau qui fait l'écho des caractères et qui
applique les corrections. C'est le régime par défaut.

En **mode brut** — *raw* —, la discipline ne retient rien : chaque octet est
livré au processus dès son arrivée, sans écho, sans édition, sans
interprétation. C'est le régime dont a besoin tout programme qui veut réagir à
une touche isolée.

La démonstration tient en deux commandes. Lancez un programme volontairement
bête, qui ne configure rien lui-même :

```bash
stty -icanon      # on coupe le mode canonique
cat               # tapez du texte ; chaque caractère part immédiatement
```

Chaque caractère tapé est transmis à `cat` et réaffiché aussitôt. Ajoutez
maintenant la suppression de l'écho :

```bash
stty -echo
cat               # tapez : plus rien ne s'affiche à la frappe
```

Ce qui apparaît encore à l'écran n'est plus votre frappe, c'est la sortie de
`cat`. Pour revenir à un état sain :

```bash
stty sane
```

> **Note.** N'essayez pas cette expérience avec bash ou avec `vim`. Ces
> programmes configurent eux-mêmes, à chaque fois qu'ils prennent la main, le
> régime exact dont ils ont besoin : votre réglage est écrasé immédiatement.
> C'est précisément pour cela qu'il faut un programme bête comme `cat` pour
> observer la discipline de ligne à nu.

Ce point referme une question laissée ouverte au chapitre 1. Quand bash vous
laisse naviguer dans l'historique avec les flèches, compléter un nom de
fichier avec la tabulation et remonter au début de la ligne avec `Ctrl-A`, ce
n'est pas la discipline de ligne qui travaille : bash est passé en mode brut
et c'est **readline**, dans l'espace utilisateur, qui réimplémente l'édition —
en beaucoup plus riche. L'éditeur du noyau n'est utilisé que par les
programmes qui ne font pas mieux.

### Le pilote tty

En haut, le **pilote tty** (`drivers/tty/tty_io.c`). Il ne transforme pas les
octets. Il tient ce qui n'est pas de l'octet : la gestion de **session**, le
**contrôle des tâches**, et la **génération des signaux**. C'est la couche
dont la section 3.4 est entièrement consacrée.

Åkesson insiste sur un point qu'il faut retenir : le pilote tty est un objet
**passif**, et la discipline de ligne aussi. Ni l'un ni l'autre ne décide de
quoi que ce soit. Ils tiennent un état que quelqu'un d'autre — le shell, en
pratique — doit mettre à jour explicitement. Le noyau ne devine pas quel
programme est au premier plan ; on le lui dit.

### Le périphérique tty

Les trois couches ensemble forment un **périphérique tty**, que l'on appelle
simplement « un tty ». Les processus y accèdent par un fichier spécial sous
`/dev`, et il faut le droit d'écriture pour s'en servir. C'est la raison pour
laquelle `login(1)`, qui tourne sous l'identité de root, donne la propriété du
fichier de périphérique à l'utilisateur qui vient de se connecter.

Trois commandes pour s'orienter :

```bash
tty                 # quel est mon terminal de contrôle ?
stty -a             # tout l'état de la discipline de ligne
cat /proc/tty/ldiscs   # quelles disciplines de ligne sont disponibles
```

### `termios`, ou la configuration de tout ceci

Toute cette configuration passe par l'appel système `ioctl(2)`, dont l'API
spécifique aux tty est documentée dans `tty_ioctl(4)`. Åkesson la juge « non
portable » et recommande de passer par les enveloppes POSIX décrites dans
`termios(3)` — `tcgetattr()`, `tcsetattr()`. En ligne de commande,
l'équivalent est `stty(1)`, qui est une interface directe à `termios`.

La sortie de `stty -a` mérite d'être lue une fois en entier. Quelques champs
qui comptent :

```
speed 38400 baud; rows 73; columns 238; line = 0;
intr = ^C; quit = ^\; erase = ^?; kill = ^U; eof = ^D; ... susp = ^Z ...
```

- **`speed`** : le débit. **Ignoré pour un pseudo-terminal** — il n'y a plus
  de fil. Le champ survit par héritage.
- **`rows`, `columns`** : la taille du terminal. Ce sont « juste une paire de
  variables dans l'espace noyau ». Personne ne les mesure : l'émulateur les
  écrit, et les modifier envoie `SIGWINCH` au premier plan. Rien n'interdit de
  les mentir.
- **`line`** : le numéro de discipline de ligne. `0` est N_TTY ; la liste des
  valeurs valides est dans `/proc/tty/ldiscs`.
- **`intr`, `quit`, `erase`, `kill`, `eof`, `susp`** : les caractères qui
  déclenchent une action plutôt que d'être transmis. Ils sont
  **reconfigurables**, un par un.

Åkesson qualifie l'ensemble de « tout mélangé dans un seau pour monsieur ».
L'appréciation est méritée, et quelques expériences valent mieux qu'un
commentaire :

```bash
stty -F /dev/pts/3 rows 20      # redimensionne un AUTRE terminal
stty intr o                     # désormais la touche « o » envoie SIGINT
stty tostop; (sleep 5; echo bonjour) &   # le job s'arrêtera sur SIGTTOU
stty sane                       # remet tout d'aplomb
```

La troisième ligne mérite une explication, qui viendra en 3.4 : par défaut un
processus d'arrière-plan peut écrire sur le terminal, et `tostop` supprime
cette tolérance.

Enfin, le cas pratique le plus connu. Si la touche de retour arrière affiche
`^?` ou `^H` au lieu d'effacer, c'est que le terminal et la discipline de ligne
ne sont pas d'accord sur l'octet qu'elle envoie :

```bash
stty erase ^H      # ou
stty erase ^?
```

Les applications qui utilisent readline ne sont pas concernées : elles sont en
mode brut, et gèrent elles-mêmes la touche.

---

## 3.3 Les trois familles de terminaux

Il y a exactement trois façons d'obtenir un tty sous Linux. Elles diffèrent
par le bas de la pile — par ce qui fournit les octets — et elles sont
**rigoureusement identiques** par le haut : même `termios`, même discipline
N_TTY, même session, même terminal de contrôle, même `/dev/tty`.

C'est cette identité par le haut qui fait la richesse de l'environnement
texte. Un programme écrit pour un terminal fonctionne sur les trois, sans une
ligne de code spécifique.

![Les trois familles de terminaux sous Linux](tty/trois_familles_de_tty_linux.svg)

### Le terminal réel, au bout d'un câble

Le cas d'origine, et aujourd'hui le plus rare. Un appareil physique est relié
par une paire de fils à un UART de la machine. Le pilote UART remplit la pile
par le bas, et le fichier de périphérique s'appelle `/dev/ttyS0`,
`/dev/ttyS1`, et ainsi de suite.

Ce cas n'est pas tout à fait mort. Il reste la console de secours des
serveurs, des routeurs et des cartes embarquées — un câble série, un
`minicom` ou un `screen /dev/ttyS0 115200` à l'autre bout, et on parle à une
machine qui n'a plus de réseau. La commande `ldattach(8)` sert à attacher une
discipline de ligne particulière à une telle ligne.

La variante par modem ajoute une chose qui n'existe que là : la **détection de
raccrochage**. Quand la ligne tombe, le pilote UART envoie `SIGHUP` à la
session entière. C'est l'origine du nom de la commande `nohup(1)`, rencontrée
au chapitre 1 : « no hangup », immunité contre un raccrochage de modem
téléphonique.

### La console Linux

Deuxième famille : pas d'UART, pas d'appareil. Le noyau lui-même émule un
terminal vidéo — il tient un tampon de caractères et d'attributs, et le rend
sur l'écran par le pilote graphique. Les périphériques s'appellent
`/dev/tty1`, `/dev/tty2`, … `/dev/tty6` selon la distribution, et on passe de
l'un à l'autre par `Ctrl+Alt+F1` à `Ctrl+Alt+F6`, ou en ligne de commande par
`chvt N`.

Ces consoles sont de vrais terminaux, indépendants, chacun avec sa session.
Écrire dans `/dev/tty2` affiche sur la deuxième console ; lire depuis
`/dev/tty2` consomme les frappes de son clavier.

Deux noms voisins prêtent à confusion :

- `/dev/tty0` désigne la console **active**, celle qui est affichée ;
- `/dev/tty` désigne, pour n'importe quel processus, **son propre** terminal de
  contrôle, quel qu'il soit. C'est un alias dynamique, pas un périphérique.

La différence est pratique : un script qui veut parler à l'utilisateur même
quand sa sortie standard est redirigée écrit dans `/dev/tty`.

```bash
echo "ceci va dans le fichier" > journal.txt
echo "ceci va à l'écran" > /dev/tty
```

Åkesson juge ce sous-système « plutôt rigide ». Le nombre de consoles est
fixé, leur émulation est figée dans le noyau, leurs capacités sont celles que
le noyau implémente. D'où la troisième famille.

Cette description est celle qui vaut depuis trente ans, et elle est en train
de cesser d'être exacte. Fedora est la première distribution majeure à faire
basculer ses consoles vers un émulateur en espace utilisateur, `kmscon`. Le
mécanisme est précisément celui de la troisième famille, appliqué à la
deuxième ; c'est pourquoi il est décrit plus loin dans cette section, une fois
le pseudo-terminal présenté.

### Le pseudo-terminal

Troisième famille, et de très loin la plus courante aujourd'hui : l'émulation
du terminal **remonte dans l'espace utilisateur**. Le noyau garde tout le
sous-système tty — sessions, contrôle des tâches, discipline de ligne — et un
programme ordinaire fournit les octets.

C'est pour cela que le **pseudo-terminal**, ou **pty**, a été inventé : pour
pouvoir déplacer l'émulation sans rien démonter de ce qui est au-dessus.

Un pseudo-terminal a deux extrémités, créées ensemble :

- l'extrémité tenue par l'émulateur, obtenue en ouvrant `/dev/ptmx` — le
  *pseudo-teletype multiplexor*. Le noyau l'appelle le **maître** ;
- l'extrémité côté processus, qui apparaît comme un fichier `/dev/pts/N` et
  que le noyau appelle l'**esclave**. C'est elle qui devient `stdin`, `stdout`
  et `stderr` du shell.

Les deux noms désignent une **position**, pas une hiérarchie. Le maître n'a
aucune autorité sur l'esclave : il est simplement du côté de l'écran, et
l'esclave du côté du programme. La fonction `ptsname(3)` donne, depuis le
descripteur du maître, le nom du fichier esclave correspondant. Les fonctions
`openpty(3)` et `forkpty(3)` font l'ensemble de la cérémonie en un appel.

> **Note.** `man 4 pts` décrit ces fichiers : `/dev/ptmx` est de type
> caractère, majeur 5, mineur 2, en mode 0666, et les esclaves apparaissent
> dans un système de fichiers `devpts` monté sur `/dev/pts`. Le numéro `N`
> dans `/dev/pts/N` est attribué à la création et réutilisé après fermeture.

Ce que fait un émulateur de terminal, concrètement, tient en cinq étapes :

1. il dessine sa fenêtre, ses polices, sa barre de défilement — du travail
   purement graphique, qui ne concerne pas le tty ;
2. il demande au noyau un pseudo-terminal, et garde l'extrémité maître ;
3. il lance un shell ;
4. il raccorde les descripteurs 0, 1 et 2 du shell à l'extrémité esclave
   `/dev/pts/N` ;
5. il entre dans une boucle : lire les frappes de la fenêtre et les écrire sur
   le maître ; lire les octets qui ressortent du maître, les interpréter, et
   redessiner.

![Pile et flux de communication : tty, bash et application TUI](tty/pile-tty-bash-tui.svg)

Le trajet complet d'une frappe mérite d'être suivi une fois, parce qu'il
contient un détour surprenant. Vous appuyez sur `a` dans la fenêtre :

1. l'émulateur encode l'octet `0x61` et l'écrit sur le maître ;
2. la discipline de ligne le reçoit. En mode canonique, elle le **range dans
   son tampon** et en fait l'écho — c'est-à-dire qu'elle le renvoie vers le
   maître, donc vers l'écran ;
3. l'émulateur lit cet écho et affiche `a`. **Le programme, lui, n'a encore
   rien vu** ;
4. vous appuyez sur `Entrée`. La discipline de ligne livre alors la ligne
   entière à qui lit sur `/dev/pts/N` ;
5. le programme travaille, et écrit sa réponse sur son descripteur 1 ;
6. la discipline de ligne post-traite la sortie — `\n` devient `\r\n` ;
7. les octets ressortent par le maître ;
8. l'émulateur les interprète et dessine.

Le caractère que vous voyez pendant que vous tapez n'a donc, en mode
canonique, jamais atteint votre programme. Il a fait un aller-retour dans le
noyau. En mode brut — c'est-à-dire sous bash, sous `vim`, sous `tmux` — l'écho
du noyau est coupé, et c'est l'application qui réaffiche ce que vous tapez par
la voie de sortie normale, étapes 5 à 8.

Cela éclaire deux observations familières. D'abord, un mot de passe n'apparaît
pas à l'écran parce que le programme a simplement **désactivé l'écho** le
temps de la saisie. Ensuite, quand un programme plante en laissant le terminal
muet, il a été tué avant d'avoir rétabli le régime qu'il avait changé — d'où
le `stty sane` salvateur, ou le `reset` qui en est la version complète.

### Le terminal ssh : deux pseudo-terminaux en série

Les terminaux `ssh` sont souvent présentés comme une quatrième famille. Ils ne
le sont pas : ce sont **deux pseudo-terminaux chaînés**, et c'est bien plus
instructif.

![Chaîne des terminaux dans une session ssh](tty/ssh_sshd_pty_chain.svg)

Sur le poste client, rien de nouveau : l'émulateur de terminal détient le
maître d'un pty local, et le client `ssh` tourne dedans comme n'importe quel
programme. Le client `ssh` met ce pty local en **mode brut, sans écho** : il
ne veut rien interpréter, il veut seulement transporter des octets.

Sur le serveur, `sshd` fait exactement le travail d'un émulateur de terminal :
il demande un second pseudo-terminal, garde le maître, et lance le shell
distant sur l'esclave `/dev/pts/M`. Ce pty distant est, lui, en **mode
canonique, avec écho et signaux**. C'est le shell distant qui a un terminal de
contrôle, une session, des groupes de processus.

Entre les deux, le canal SSH chiffré ne fait que relayer des octets.

Trois conséquences se lisent directement sur ce schéma.

- L'écho que vous voyez en session distante est produit par la machine
  **distante**. C'est pour cela qu'on « sent » la latence du réseau à la
  frappe : chaque caractère fait l'aller-retour.
- `Ctrl-C` est transmis comme l'octet `0x03` ; c'est la discipline de ligne du
  pty **distant** qui le transforme en `SIGINT`. Le signal n'a pas traversé le
  réseau, seulement l'octet.
- Si `ssh` n'a pas de terminal sur son entrée standard, il n'en demande pas un
  sur le serveur. C'est le message rencontré au chapitre 1 avec les documents
  en ligne :

```
Pseudo-terminal will not be allocated because stdin is not a terminal
```

Ce n'est pas une erreur : c'est `ssh` qui constate qu'il n'y a pas de
terminal à relayer, et qui n'en alloue donc pas à l'autre bout.

Enfin, le même mécanisme s'empile. Un multiplexeur comme `tmux` ou `screen`
tient lui-même les maîtres de plusieurs pseudo-terminaux, et tourne dans un
pseudo-terminal. Åkesson note sobrement que les choses se compliquent encore
quand on fait tourner des pseudo-terminaux dans des pseudo-terminaux, à la
manière de `screen(1)` ou de `ssh(1)`. Le résultat est pourtant précisément ce
qui donne sa valeur à `tmux` : la session distante survit à la déconnexion,
parce que le pty qui porte le shell n'est pas celui que `ssh` a fermé.

```bash
tmux new -s travail      # créer une session nommée
# déconnexion sauvage, panne de réseau, fermeture du portable…
tmux attach -t travail   # tout est là, inchangé
```

### `kmscon` : la console Linux rejoint les pseudo-terminaux

La deuxième famille est la seule des trois où l'émulation du terminal se fait
dans le noyau. C'est une anomalie, elle est reconnue comme telle depuis
longtemps, et elle est en train d'être corrigée. En 2026, Fedora 45 est la
première distribution majeure à remplacer la console du noyau par un programme
ordinaire : **`kmscon`**.

#### Ce qui est remplacé, exactement

L'affirmation « le noyau n'émule plus de terminal » est presque vraie, et il
faut la rendre exacte, parce que la nuance porte toute l'architecture.

Du côté du noyau, deux morceaux distincts se cachent derrière le mot
« console ». Le sous-système **VT** (`drivers/tty/vt/`) tient les terminaux
virtuels : il interprète les séquences d'échappement, maintient le tampon de
caractères et d'attributs, et gère la commutation entre consoles. Le pilote
**`fbcon`** est le dessinateur : il prend ce tampon et le rend en pixels sur
le tampon vidéo.

La proposition de changement de Fedora vise `fbcon` nommément — « replace the
kernel console fbcon with the userspace console kmscon » — et annonce comme
objectif de plus long terme de déprécier l'émulation `fbcon`/`fbdev` dans le
noyau, dont elle est « la première étape ». Le projet `kmscon`, lui, se décrit
depuis ses débuts comme une tentative de remplacer l'implémentation VT du
noyau par une console en espace utilisateur.

En pratique, aujourd'hui :

- `kmscon` ouvre directement le périphérique DRM/KMS de la carte graphique, et
  dessine lui-même les caractères. Il ne dépend d'aucune bibliothèque
  graphique, seulement de `libdrm` ;
- l'émulation de terminal proprement dite — l'automate VT100 à VT520 décrit en
  3.5 — est assurée par la bibliothèque **`libtsm`**, en espace utilisateur ;
- `kmscon` **occupe** malgré tout un terminal virtuel du noyau, qu'on lui
  désigne par `--vt=ttyN`, et il passe par les API VT du noyau pour la
  commutation. Sa page de manuel dit qu'il « remplace la console Linux sur ce
  VT » ;
- `fbcon` reste compilé dans le noyau. Il sert au démarrage, à la saisie de la
  phrase de passe de chiffrement, et de solution de repli.

Autrement dit : la couche qui *interprète* et qui *dessine* quitte le noyau ;
la couche qui *numérote* les consoles et qui commute entre elles y reste.

#### Pourquoi cela appartient à la troisième famille

`kmscon` ne lance pas un shell sur `/dev/ttyN`. Il « engendre `login(1)` sur
chaque nouveau terminal » — dans l'unité `systemd` de Fedora, c'est `agetty` :

```
kmscon --vt=tty3 --seats=seat0 --no-switchvt --login -- /sbin/agetty …
```

Le programme fils a donc besoin d'un terminal, et ce terminal ne peut pas être
le VT lui-même : si c'était le cas, c'est encore l'émulateur du noyau qui
interpréterait les séquences, et `libtsm` ne servirait à rien. Le terminal du
fils est donc un **pseudo-terminal**, exactement comme sous `xterm` ou sous
`ssh`. `kmscon` tient le maître, `agetty` puis le shell tiennent l'esclave.

> **Note.** Ce dernier point est une déduction d'architecture, pas une citation.
> Ni la page de changement de Fedora ni la page de manuel de `kmscon` ne
> nomment le pseudo-terminal. Elles décrivent le résultat — un programme
> engendré sur chaque session de terminal — sans détailler le mécanisme. À
> vérifier sur une machine Fedora 45 par un `tty` lancé dans une console : la
> réponse attendue est `/dev/pts/N`, et non `/dev/tty3`.

La conséquence est structurelle, et c'est elle qui compte pour ce chapitre :
**les trois familles deviennent deux**. Le terminal série reste à part, parce
que les octets viennent d'un câble. Tout le reste — console locale, fenêtre de
bureau, session `ssh`, `tmux` — devient un programme en espace utilisateur
au-dessus d'un pseudo-terminal. La solution inventée pour les fenêtres
graphiques en 1983 finit par absorber la console du noyau.

Ce qui, au passage, valide l'architecture décrite en 3.2. Rien au-dessus de la
couche d'octets ne bouge : même `termios`, même discipline N_TTY, mêmes
sessions, mêmes groupes de processus, mêmes signaux. On change l'émulateur et
`Ctrl-C` continue de fonctionner exactement pareil, parce que `Ctrl-C` n'a
jamais été l'affaire de l'émulateur.

#### Ce qu'on y gagne

Les arguments retenus par Fedora sont ceux qu'on attend d'un passage en espace
utilisateur, plus quelques-uns propres au cas.

**Clavier.** `kmscon` utilise `libxkbcommon`, c'est-à-dire le même moteur de
dispositions que X11 et Wayland, sans dépendre d'eux. Plusieurs dispositions
simultanées, et un raccourci configurable pour passer de l'une à l'autre. La
console du noyau n'a jamais su faire cela.

**Unicode et polices.** Rendu par `freetype` ou `pango`, police choisie par
`fontconfig`, meilleure gestion des caractères à double chasse. Une console
qui affiche correctement du japonais ou de l'arabe cesse d'être un problème de
police de 256 glyphes chargée par `setfont`.

**Défilement.** Un tampon de défilement de 1000 lignes par défaut, réglable
par `--sb-size`, parcouru par `Maj+PageHaut` et `Maj+PageBas`.

**Robustesse.** L'argument le plus parlant : « un plantage de `kmscon` fait
que le service `systemd` le redémarre ; un plantage de `fbcon` déclenche un
*kernel panic* ». Et un émulateur de terminal en espace utilisateur ne peut
plus servir de surface d'attaque contre le noyau.

**Repli.** Si `kmscon` ne démarre pas, Fedora revient à `getty` et `fbcon`.

#### Ce qu'on y perd

La liste des incompatibilités est courte et précise, et elle frappe surtout
des outils d'administration anciens.

- **`setfont` et `loadkeys` ne fonctionnent plus.** Ils configurent la police
  et la disposition clavier *du noyau*, qui n'affiche plus rien. La
  configuration passe par `/etc/kmscon/kmscon.conf`, et par défaut `kmscon`
  prend la disposition déclarée à `localectl`.
- **`gpm` et `consolation` ne fonctionnent plus.** Ces démons ajoutaient le
  pointeur de souris à la console du noyau en détournant le tty. `kmscon`
  intègre son propre support souris, avec sélection et copier-coller.
- **Lancer une application graphique depuis la console ne marche plus
  directement.** `kmscon` tient le périphérique DRM en accès exclusif. Un
  `startx` lancé depuis une console `kmscon` doit passer par le script
  `kmscon-launch-gui`.
- Plus généralement, Fedora prévient que « `kmscon` est un peu différent de
  `fbcon`, donc certaines applications ne fonctionneront pas dessus ».

#### Le mécanisme de bascule

Tout tient dans un lien symbolique. `systemd` démarre un terminal à la demande
par l'unité modèle `autovt@.service`, qui pointe traditionnellement vers
`getty@.service`. Fedora la fait pointer vers `kmsconvt@.service` :

```bash
ls -l /usr/lib/systemd/system/autovt@.service
# avant : -> getty@.service
# après : -> kmsconvt@.service
```

Pour essayer sans basculer tout le système, on redirige l'unité pour une seule
console :

```bash
sudo ln -s /usr/lib/systemd/system/kmsconvt@.service \
           /etc/systemd/system/autovt@.service
sudo systemctl restart kmsconvt@tty3
```

Et pour revenir en arrière : ne pas installer `kmscon`, ou rétablir le lien
vers `getty@.service`.

> **État au moment de la rédaction (décembre 2026).** Le changement
> `UseKmsconVTConsole` est porté par Jocelyn Falempe, accepté pour Fedora 45
> après un report depuis Fedora 44, et présent dans la bêta du 15 septembre
> 2026. Des rapports d'anomalie postérieurs font état de consoles inutilisables
> sur certaines configurations, et d'un retour à `fbcon`. Le détail de ce qui a
> été livré dans la version finale, et sur quel matériel, est à vérifier avant
> publication. Ce qui ne dépend pas de l'issue, et qui est la raison de cette
> section, c'est la direction : l'émulation de terminal quitte le noyau, et la
> console locale rejoint la famille des pseudo-terminaux.

---

## 3.4 Session, groupes de processus, terminal de contrôle

Jusqu'ici le tty transportait des octets. Il porte aussi une structure de
contrôle, et c'est elle qui explique le comportement de `Ctrl-C`, de
`Ctrl-Z`, de `&`, et des commandes `jobs`, `fg` et `bg` vues au chapitre 1.

### Trois niveaux d'appartenance

Un processus Unix appartient à trois collectivités emboîtées.

- Le **processus** lui-même, identifié par son PID.
- Le **groupe de processus**, qui est l'unité du contrôle des tâches. Un
  **job** au sens du shell *est* un groupe de processus. Un `fork(2)` place
  l'enfant dans le groupe de son parent ; le shell, lui, crée explicitement un
  nouveau groupe pour chaque pipeline qu'il lance. C'est ce qui permet à
  `kill(2)` de signaler un pipeline entier d'un seul coup.
- La **session**, qui regroupe les groupes de processus attachés à un même
  terminal. Chaque session est dirigée par un **meneur de session** : le
  shell.

Le terminal, de son côté, retient deux choses : le groupe de processus de
contrôle, et le **groupe de processus de premier plan**. Et il les retient de
façon **passive**. Le noyau ne devine pas qui est au premier plan : c'est le
meneur de session qui s'y installe, par un appel `ioctl`. La taille du
terminal fonctionne de la même façon — l'émulateur l'écrit, personne ne la
mesure.

Dans la configuration par défaut, **seul le job de premier plan** lit depuis
le terminal et écrit vers lui. Un processus d'arrière-plan qui tente de lire
est suspendu par un signal.

`ps l` donne à voir cet état. Deux drapeaux de la colonne `STAT` comptent
ici :

- `s` : ce processus est un meneur de session ;
- `+` : ce processus fait partie du groupe de premier plan.

```
F  UID  PID  PPID PRI NI VSZ RSS WCHAN STAT TTY    TIME COMMAND
0 1000 5942  5916  20  0 ...     wait  Ss   pts/14 0:00 bash
0 1000 12235 5942  20  0 ...     -     S+   pts/14 0:00 vim
```

Ici bash est meneur de session (`Ss`) mais n'est pas au premier plan : il
attend, dans `wait(2)`, que `vim` lui rende la main. `vim` porte le `+`.

Les cinq états de processus, pour mémoire :

| Code | État |
|---|---|
| `R` | en cours d'exécution, ou prêt à l'être (dans la file d'exécution) |
| `D` | sommeil ininterruptible, en attente d'un événement |
| `S` | sommeil interruptible, en attente d'un événement ou d'un signal |
| `T` | arrêté, par un signal de contrôle de tâche ou par un débogueur |
| `Z` | zombie — terminé, mais pas encore récolté par son parent |

### Les signaux du terminal

Le tableau suivant rassemble les signaux que le sous-système tty produit ou
qui le concernent directement. L'action indiquée est l'action par défaut, en
l'absence de gestionnaire — le chapitre 1, section 1.10, a montré comment en
installer un avec `trap`.

| Signal | Action par défaut | Origine |
|---|---|---|
| `SIGHUP` | terminer | raccrochage détecté ; envoyé à **toute la session** |
| `SIGINT` | terminer | caractère d'interruption, en général `^C` (ASCII 3) |
| `SIGQUIT` | vidange mémoire | caractère de sortie, `^\` |
| `SIGPIPE` | terminer | écriture dans un tube sans lecteur |
| `SIGCHLD` | ignorer | un enfant est mort ou a changé d'état |
| `SIGSTOP` | suspendre | **ne peut pas être intercepté** ; non envoyé par le noyau pour le contrôle des tâches |
| `SIGTSTP` | suspendre | caractère de suspension, `^Z` (ASCII 26) ; interceptable |
| `SIGCONT` | reprendre | envoyé par le shell sur `fg` |
| `SIGTTIN` | suspendre | un job d'arrière-plan **lit** le terminal |
| `SIGTTOU` | suspendre | un job d'arrière-plan **écrit** sur le terminal |
| `SIGWINCH` | ignorer | la taille du terminal a changé |

Quelques points à retenir de ce tableau.

`SIGINT` et `SIGTSTP` sont envoyés au **groupe de premier plan**, pas au
processus. C'est la réponse à une question que tout le monde se pose un jour :
`Ctrl-C` dans un pipeline interrompt le pipeline entier, parce que le pipeline
est un groupe.

`SIGSTOP` ne peut pas être intercepté, et c'est pour cela que le contrôle des
tâches n'en envoie pas. `^Z` déclenche `SIGTSTP`, que l'application *peut*
intercepter — ce qui lui laisse l'occasion de ranger l'écran avant de
s'arrêter. C'est le sujet de l'exemple ci-dessous.

`SIGPIPE` est l'explication de `yes | head` : `head` affiche dix lignes puis
se termine, et `yes`, qui écrit dans un tube désormais sans lecteur, reçoit
`SIGPIPE` et meurt. Sans ce signal, `yes` tournerait indéfiniment.

`SIGTTOU` est la raison du réglage `tostop` essayé plus haut. Par défaut, un
job d'arrière-plan peut écrire sur le terminal — d'où les sorties qui
s'intercalent dans votre invite. Avec `stty tostop`, il est suspendu à sa
première écriture. Åkesson s'interroge d'ailleurs ouvertement sur l'intérêt de
`SIGTTIN` et `SIGTTOU` plutôt que de s'appuyer sur un blocage d'entrée-sortie
ordinaire, et relève l'asymétrie : écrire sur un terminal **arrêté par le
contrôle de flux** bloque le processus, alors qu'écrire depuis un job
**d'arrière-plan** produit un `SIGTTOU`. Son explication est que le pilote tty
raisonne sur des jobs entiers, non sur des processus individuels.

Son verdict général sur le sujet vaut d'être cité : les signaux sous Unix ne
sont ni propres ni généraux — chaque signal est un cas particulier, et doit
être étudié pour lui-même.

Enfin, le **contrôle de flux** par caractères survit : `^S` (ASCII 19)
suspend l'affichage, `^Q` (ASCII 17) le reprend. C'est l'explication la plus
fréquente d'un terminal « gelé » sans raison. Quand le tampon du noyau est
plein, `write(2)` bloque — ou échoue avec `EAGAIN` en entrée-sortie non
bloquante.

### Le trajet d'un `Ctrl-Z`, étape par étape

Voici l'exemple que développe Åkesson, et qui fait travailler ensemble toutes
les pièces. Vous éditez un fichier dans un éditeur plein écran, une
substitution longue est en cours, et vous appuyez sur `Ctrl-Z`.

1. La discipline de ligne est configurée pour intercepter `^Z` (ASCII 26).
   Elle **n'attend pas** que l'éditeur lise quoi que ce soit : elle envoie
   instantanément `SIGTSTP` au groupe de processus de premier plan, qui
   contient l'éditeur et ses enfants.
2. L'éditeur a installé un gestionnaire pour `SIGTSTP`. Le noyau l'exécute.
   Le gestionnaire ramène le curseur sur la dernière ligne de l'écran, en
   écrivant des séquences de contrôle sur le terminal — ce qui fonctionne,
   puisque l'éditeur est encore au premier plan. Puis l'éditeur envoie
   `SIGSTOP` à son propre groupe de processus.
3. L'arrêt est rapporté au meneur de session par `SIGCHLD`, qui porte le PID
   suspendu. Quand tous les processus de premier plan sont suspendus, le shell
   **lit la configuration du terminal et la met de côté**, s'installe lui-même
   comme groupe de premier plan par un appel `ioctl`, et affiche quelque chose
   comme `[1]+ Stopped`.
4. `ps(1)` montre alors l'état `T`. Si l'on réveille l'éditeur avec `bg`, ou
   avec un `kill` qui envoie `SIGCONT`, son gestionnaire tente de redessiner
   l'écran — donc d'écrire sur le terminal. Comme il est maintenant un job
   d'arrière-plan, il reçoit `SIGTTOU` et s'arrête de nouveau. Le shell
   réaffiche `[1]+ Stopped`.
5. Avec `fg`, le shell procède dans le bon ordre : il **restaure d'abord** la
   configuration de discipline de ligne qu'il avait mise de côté, puis il fait
   du job le groupe de premier plan, puis il envoie `SIGCONT` au groupe. Le
   redessin réussit, parce que cette fois l'éditeur est bien au premier plan.

Cet enchaînement est la meilleure illustration de la remarque faite plus haut :
le pilote tty est passif. Rien dans ces cinq étapes n'est décidé par le noyau.
Le shell sauvegarde, restaure, s'installe, signale ; l'éditeur intercepte,
range, s'arrête, redessine. Le noyau ne fait que transporter — et produire les
signaux qu'on lui a demandé de produire.

---

## 3.5 Les codes de contrôle : placer le texte

Reprenons la frontière tracée en 3.1. Le noyau gère la ligne ; l'écran est
l'affaire de l'application. Il ne reste donc qu'un canal — le flux d'octets de
sortie — pour tout dire : le contenu *et* la mise en place.

La solution est d'une économie remarquable. Dans ce flux unique, certains
octets ne sont pas du texte mais des **ordres**. Il n'y a pas de canal de
contrôle séparé, pas de protocole annexe, pas de négociation. Un seul flux,
dans lequel les ordres sont reconnaissables.

### Les caractères de contrôle C0

Les trente-trois premiers octets d'ASCII ne représentent pas des glyphes. Ils
sont exécutés immédiatement, sans former de séquence. Les plus utiles :

| Octet | Sigle | Effet |
|---|---|---|
| `07` | BEL | sonnerie (bip ou flash visuel) |
| `08` | BS | recul du curseur d'une colonne |
| `09` | HT | tabulation horizontale |
| `0A` | LF | saut de ligne |
| `0D` | CR | retour chariot, colonne 1 |
| `1B` | ESC | débute une séquence d'échappement |
| `7F` | DEL | ignoré ; historiquement, effacement de ruban |

Tous décrivent une machine à écrire. `CR` ramène le chariot, `LF` fait avancer
le papier d'une ligne, `BEL` sonne une cloche réelle. La distinction entre
`CR` et `LF`, qui empoisonne encore les échanges de fichiers texte entre
systèmes, est le souvenir de deux opérations mécaniques distinctes.

### L'anatomie d'une séquence

Au-delà de ces ordres élémentaires, tout passe par une séquence introduite par
`ESC`. La forme de très loin la plus courante est la **séquence de contrôle**,
introduite par `CSI` — *Control Sequence Introducer* — qui s'écrit `ESC [` :

```
ESC  [  n ; m  lettre
 │   │    │      └── l'octet final : l'ACTION
 │   │    └───────── les paramètres, séparés par « ; »
 │   └────────────── CSI
 └────────────────── l'introducteur, octet 0x1B
```

Toutes les séquences ont ce squelette. Ce qui change est la lettre finale et
les paramètres. C'est une grammaire pauvre, et c'est sa pauvreté qui fait sa
portée.

![La symétrie des séquences d'échappement : entrée et sortie](tty/symetrie-sequences.svg)

En pratique, on écrit `ESC` avec `\e` dans `printf` (ou `\033`, ou `\x1b`) :

```bash
printf '\e[31mTexte en rouge\e[0m\n'   # couleur, puis retour à la normale
printf '\e[5;10H'                      # curseur ligne 5, colonne 10
printf '\e[2K'                         # effacer la ligne courante
printf '\e[2J\e[H'                     # effacer l'écran, curseur en haut
```

La dernière ligne est, littéralement, ce que fait la commande `clear`.

> **Note.** La touche `Échap` et la combinaison `Ctrl-[` envoient le même
> octet, `0x1B`. Ce n'est pas une coïncidence : dans la table ASCII, `Ctrl`
> plus une lettre efface les deux bits de poids fort, et `[` vaut `0x5B`.
> C'est aussi pourquoi `Ctrl-C` vaut 3, `Ctrl-D` vaut 4 et `Ctrl-Z` vaut 26.

### Le répertoire utile

Les séquences se comptent par centaines ; celles qu'on rencontre réellement
tiennent dans trois tableaux.

**Déplacer le curseur.** Le défaut du paramètre `Ps` est 1.

| Séquence | Sigle | Effet |
|---|---|---|
| `CSI Ps A` | CUU | curseur haut de `Ps` lignes |
| `CSI Ps B` | CUD | curseur bas |
| `CSI Ps C` | CUF | curseur droite |
| `CSI Ps D` | CUB | curseur gauche |
| `CSI Ps G` | CHA | colonne absolue `Ps` |
| `CSI Ps d` | VPA | ligne absolue `Ps` |
| `CSI l ; c H` | CUP | position ligne `l`, colonne `c` (défaut 1;1) |
| `ESC 7` / `ESC 8` | DECSC / DECRC | sauver / restaurer curseur et attributs |

Quand le curseur atteint le bord, il s'arrête. Il n'y a pas d'erreur.

**Effacer et faire défiler.**

| Séquence | Sigle | Effet |
|---|---|---|
| `CSI Ps J` | ED | effacer : `0` curseur→fin, `1` début→curseur, `2` tout l'écran, `3` + l'historique |
| `CSI Ps K` | EL | effacer la ligne : `0` →fin, `1` début→, `2` toute |
| `CSI Ps L` / `CSI Ps M` | IL / DL | insérer / supprimer `Ps` lignes |
| `CSI Ps @` / `CSI Ps P` | ICH / DCH | insérer `Ps` blancs / supprimer `Ps` caractères |
| `CSI h ; b r` | DECSTBM | définir la région de défilement, lignes `h` à `b` |

`DECSTBM` est la séquence qui permet les lignes d'état fixes : on restreint le
défilement aux lignes centrales, et le haut et le bas de l'écran ne bougent
plus.

**Changer le rendu : SGR**, pour `CSI Pm m`. Les paramètres se cumulent,
séparés par `;`.

| `Ps` | Effet | `Ps` | Effet |
|---|---|---|---|
| `0` | réinitialiser tous les attributs | `30`–`37` | couleur de texte (8 couleurs) |
| `1` | gras / intense | `40`–`47` | couleur de fond |
| `2` | atténué | `90`–`97` | texte, 8 couleurs vives |
| `3` | italique | `100`–`107` | fond, 8 couleurs vives |
| `4` | souligné | `38;5;n` | texte, palette 256 couleurs |
| `5` | clignotant | `38;2;r;g;b` | texte, couleur RVB 24 bits |
| `7` | inversé (vidéo inverse) | `48;5;n` | fond, palette 256 |
| `9` | barré | `39` / `49` | couleur de texte / de fond par défaut |

**Changer de mode.** `CSI Pm h` active, `CSI Pm l` désactive ; les modes privés
DEC et xterm portent un `?`. Ce sont eux que les applications plein écran
utilisent :

| Séquence | Effet |
|---|---|
| `CSI ? 25 h` / `l` | curseur visible / masqué |
| `CSI ? 7 h` / `l` | retour à la ligne automatique activé / coupé |
| `CSI ? 1 h` / `l` | touches curseur en mode application / normal |
| `CSI ? 1049 h` / `l` | passer à l'**écran alternatif** / revenir |
| `CSI ? 1000 h`, `1002`, `1003` | rapports souris : clic, clic-glisser, tout mouvement |
| `CSI ? 1006 h` | encodage souris SGR |
| `CSI ? 2004 h` | collage entre crochets (*bracketed paste*) |

`1049` est la séquence qui rend `vim` et `less` propres : ils sauvegardent
l'écran de l'utilisateur, travaillent sur un écran vierge, et le restaurent en
sortant. Votre invite réapparaît exactement comme vous l'aviez laissée.

Au-delà de `CSI`, deux autres familles méritent d'être connues. `OSC`
(`ESC ]`) porte les chaînes système : titre de fenêtre, palette, hyperliens,
presse-papiers. `DCS` (`ESC P`) porte les charges utiles longues, dont les
graphismes Sixel.

```bash
printf '\e]0;mon titre\a'              # titre de la fenêtre (OSC 0)
printf '\e]8;;https://exemple.org\e\\cliquez\e]8;;\e\\\n'   # hyperlien
```

### L'automate : il n'existe aucune sortie « erreur »

Comment un terminal fait-il le tri entre texte et commandes dans ce flux
unique ? Il fait tourner une machine à états — l'automate que Paul Williams a
dégagé des terminaux DEC, et que presque tous les émulateurs modernes
implémentent.

![L'automate d'analyse du terminal — aucune sortie « erreur »](tty/automate-terminal.svg)

Les états sont peu nombreux : **Sol** (*ground*, l'état de repos),
**Échappement** (on a vu `ESC`), **CSI entrée**, **CSI paramètres**, **CSI
intermédiaires**, **CSI ignore**, **Chaîne** (pour `OSC` et `DCS`). Et les
dispositions ne sont que trois : **imprimer**, **exécuter**, **collecter**.

Chaque octet provoque une transition **définie**. Il n'y a aucune transition
d'erreur, et c'est le point remarquable :

- au Sol, un octet `20`–`7E` est imprimé, un octet `00`–`1F` est exécuté ;
- dans une séquence, un octet final `40`–`7E` exécute la commande — ou la
  **laisse tomber** si elle est inconnue — et tout retombe au Sol ;
- une séquence malformée est **abandonnée sans effet**, et retombe au Sol ;
- `ESC` (`1B`) depuis n'importe quel état recommence une séquence ;
- `CAN` (`18`) et `SUB` (`1A`) annulent la séquence en cours et ramènent au
  Sol ;
- en UTF-8, un octet invalide est remplacé par le caractère de remplacement
  U+FFFD.

Un octet imprévu ne provoque jamais d'arrêt. Il y a toujours une transition
définie.

Ce n'est pas un hasard de conception. Un récepteur qui planterait à la
première surprise ne survivrait pas sur une interface publique, où l'émetteur
n'est ni connu ni versionné. Les émulateurs doivent interpréter des flux
produits par n'importe quel programme écrit depuis quarante ans, et
réciproquement. La robustesse n'a pas été ajoutée après coup : c'est le prix
d'entrée dans le commun.

Et c'est aussi la raison pratique pour laquelle un `cat` sur un fichier
binaire déglingue l'affichage sans jamais faire tomber le terminal. Les octets
ont été interprétés comme des ordres, parfois absurdes, mais chacun avait une
transition.

### La symétrie : une grammaire, deux sens

La même grammaire sert dans l'autre sens. Les touches spéciales — flèches,
fonctions, `Suppr` — n'ont pas d'octet ASCII. Le terminal les encode donc en
séquences, avec exactement la même syntaxe :

| Séquence reçue | Signification |
|---|---|
| `ESC [ A/B/C/D` | flèches, mode normal |
| `ESC O A/B/C/D` | flèches, mode application (`DECCKM`) |
| `ESC [ 1~` … `6~` | Origine, Insér., Suppr., Fin, Page préc./suiv. |
| `ESC [ 11~` … `24~` | F1 à F12 |
| `ESC [ < b ; x ; y M` | événement souris, encodage SGR |
| `ESC [ 200~` … `ESC [ 201~` | début et fin de collage entre crochets |
| `ESC [ I` / `ESC [ O` | la fenêtre gagne / perd le focus |

Une touche ordinaire arrive en un seul octet ; seules les touches spéciales et
les rapports deviennent des séquences. Et la paire la plus éloquente est
celle-ci :

```
ESC [ 6 ; 10 H     ordre   : place le curseur en (6,10)
ESC [ 6 ; 10 R     constat : le curseur EST en (6,10)
```

Même syntaxe, mêmes paramètres ; seule la lettre finale change. Vers l'écran,
le registre est impératif — « fais ceci ». Vers le programme, il est constatif
— « ceci vient d'arriver ».

D'où la possibilité du **sondage dans le flux** : l'application écrit une
question dans son flux de sortie, et lit la réponse dans son flux d'entrée,
comme si l'utilisateur l'avait tapée.

### Mesurer son terminal, trois façons

Le sondage n'est pas une curiosité : c'est ainsi qu'un programme apprend la
taille réelle de l'écran. La méthode la plus pure consiste à envoyer le
curseur dans le coin inférieur droit — où il s'arrêtera au bord — puis à
demander sa position.

```bash
#!/bin/sh
# Déplacer le curseur en (999,999) : il butera sur le coin.
# Puis CSI 6 n : le terminal répond \e[LIGNE;COLONNER sur l'entrée standard.
# read -s : sans écho ; -d R : lire jusqu'au « R » ; -p : écrire l'invite.
IFS=';' read -sdR -p $'\e[999;999H\e[6n' ROW COL

# La réponse commence par « \e[ » : on la retire par expansion de paramètre.
# ${VAR#*[} supprime la plus courte amorce se terminant par « [ ».
rows=${ROW#*[}
cols=$COL

printf '\e[0m'
echo "Largeur du terminal : $cols"
echo "Hauteur du terminal : $rows"
```

Ce script est un condensé du chapitre 1 et de celui-ci : une expansion de
paramètre, un `read` en mode brut, une invite écrite sur la sortie d'erreur,
et une séquence de contrôle qui sert d'ordre *et* de question.

Deux méthodes plus courtes existent, et il faut connaître les trois parce
qu'elles échouent dans des cas différents.

```bash
# 1. Par le noyau, qui tient rows et columns dans termios (POSIX, partout).
read -r LIGNES COLONNES < <(stty size)

# 2. Par bash lui-même (bash 4+). checkwinsize peuple LINES et COLUMNS
#    à chaque commande ; (:;:) sert de commande factice.
shopt -s checkwinsize; (:;:)
echo "$LINES x $COLUMNS"
```

Le sondage par curseur fonctionne même quand `termios` mentirait — rappelons
que `rows` et `columns` ne sont que deux variables que personne ne vérifie.
`stty size` est portable et instantané. `checkwinsize` est gratuit, mais
propre à bash.

Reste à réagir aux changements. C'est le rôle de `SIGWINCH` :

```bash
taille() { read -r LIGNES COLONNES < <(stty size); }
trap taille WINCH
taille
```

Trois lignes, et le programme suit le redimensionnement de la fenêtre. Le
chapitre 1 avait introduit `trap` pour le nettoyage ; voici son autre usage.

### `terminfo`, ou le catalogue des dialectes

Tous les terminaux ne parlent pas exactement le même dialecte. Les émulateurs
modernes convergent largement vers xterm, mais les capacités diffèrent encore
— nombre de couleurs, séquences des touches de fonction, écran alternatif
disponible ou non.

La base **terminfo** est le catalogue de ces différences. Elle vit sous
`/usr/share/terminfo`, et la variable d'environnement `TERM` dit quelle fiche
s'applique à votre terminal.

```bash
echo $TERM                 # xterm-256color, tmux-256color, linux…
infocmp | head -20         # la fiche du terminal courant
infocmp -1 | wc -l         # combien de capacités sont décrites
tput cols                  # interroger : largeur
tput smcup                 # entrer dans l'écran alternatif
tput sgr0                  # réinitialiser les attributs
```

`tput(1)` est l'interface en ligne de commande à terminfo : on lui demande une
capacité par son nom, il renvoie la séquence que *ce* terminal comprend. C'est
la bonne façon de rester portable.

> **Note.** `$TERM` doit décrire le terminal **réel**. C'est la source d'un
> classique des artefacts d'affichage : une session `ssh` qui exporte
> `TERM=xterm-256color` vers une machine dont la base terminfo ne connaît pas
> cette entrée, ou un `tmux` qui annonce `screen` alors que l'émulateur
> extérieur fait bien mieux. Les symptômes sont des couleurs absentes, des
> touches de fonction inopérantes, des restes à l'écran.

La valeur `linux` de cette liste est un bon exemple de fiche décrivant un
émulateur contraint : seize couleurs, pas d'écran alternatif, un jeu de
séquences réduit à ce que le noyau implémente. C'est cette fiche qui perd son
sens quand la console passe à `kmscon` : l'émulateur n'est plus celui du
noyau, et ses capacités sont celles de `libtsm`. Vérifier `$TERM` et le
comparer à `infocmp` est le premier réflexe à avoir sur une console qui
s'affiche mal après la bascule.

Faut-il toujours passer par `tput` ? Pas nécessairement, et l'argument
contraire est intéressant. Dylan Araps, dans « Writing a TUI in BASH »,
l'écarte pour deux raisons : chaque invocation de `tput` coûte 10 à 15
millisecondes, ce qui se voit dans une boucle de rafraîchissement, et `tput`
ajoute une dépendance à ncurses — ce qui annule l'intérêt d'écrire le
programme en bash. Son choix est d'émettre directement les séquences VT100
standard, en pariant qu'elles sont universellement comprises.

Les deux positions se défendent. `tput` pour un script qui doit tourner
n'importe où, les séquences en dur pour un programme dont la boucle
d'affichage compte et qui ne vise que des terminaux modernes.

---

## 3.6 Du code de contrôle à l'interface : le TUI

### Ce que les primitives permettent

Rassemblons ce qui précède. On sait placer le curseur n'importe où, effacer
une ligne ou l'écran, poser des couleurs et des attributs, masquer le curseur,
restreindre le défilement, passer sur un écran vierge et le rendre, couper
l'écho et l'édition pour lire les touches une par une, connaître la taille de
l'écran et suivre ses changements.

C'est exactement ce qu'il faut pour écrire une interface. Pas une interface
graphique : une **interface en mode terminal**, ou **TUI**.

Le squelette d'une telle application tient en quelques lignes, et il est le
même pour `vim`, `top`, `tmux` ou `htop` :

```bash
#!/usr/bin/env bash

init() {
    printf '\e[?1049h'     # écran alternatif : on sauve l'écran de l'utilisateur
    printf '\e[?25l'       # curseur masqué
    printf '\e[2J'         # écran vierge
    stty -echo -icanon     # mode brut : on lit les touches une par une
}

restaurer() {
    stty echo icanon       # on rétablit le régime d'origine
    printf '\e[?25h'       # curseur visible
    printf '\e[?1049l'     # retour à l'écran de l'utilisateur
}

dessiner() {
    printf '\e[H'                                  # curseur en haut à gauche
    printf '\e[1;7m %-*s \e[0m\n' "$((COLONNES-2))" "Démonstration TUI"
    printf '\e[3;3HLigne 3, colonne 3'
    printf '\e[%d;1H\e[2m q pour quitter \e[0m' "$LIGNES"
}

taille() { read -r LIGNES COLONNES < <(stty size); }

trap restaurer EXIT        # quoi qu'il arrive, on rend le terminal propre
trap 'taille; dessiner' WINCH

taille; init; dessiner
while IFS= read -rsn1 touche; do
    [ "$touche" = q ] && break
    dessiner
done
```

Quatre choses à remarquer dans ce squelette, car elles reviennent dans tous
les programmes du genre.

D'abord, le `trap restaurer EXIT`. Un programme qui change le régime du
terminal **doit** le rendre, sur toutes les sorties, y compris les sorties en
erreur. C'est la règle d'idempotence du nettoyage vue au chapitre 1, section
1.10, appliquée à une ressource qui n'appartient pas au processus.

Ensuite, l'écran alternatif. L'application ne détruit jamais ce qui était
affiché : elle travaille à côté, et rend la place en partant.

Puis la boucle de lecture, `read -rsn1`, un caractère à la fois. En mode brut,
une flèche arrive en trois octets (`ESC`, `[`, `A`) : un programme sérieux doit
donc reconnaître les séquences en entrée, avec la même grammaire qu'en sortie.
C'est la symétrie de la section 3.5, vécue depuis le code.

Enfin le `trap … WINCH`, qui rend l'interface responsive au sens strict : elle
se recompose quand la fenêtre change de taille.

### Les contraintes et ce qu'elles donnent

Une TUI est plus contrainte qu'une interface graphique. La grille de
caractères est son unité indivisible : pas de demi-colonne, pas de pixel. Les
attributs sont fixes — un texte en gras reste un texte en gras, on ne peut pas
redéfinir son apparence comme on le ferait avec une feuille de style. Les
codes du terminal sont l'équivalent, quarante ans plus tôt, des balises HTML,
à ceci près qu'il n'existe pas de CSS pour les reprendre.

En échange, trois propriétés que peu d'interfaces graphiques peuvent revendiquer :

- **l'ubiquité** : l'interface s'affiche sur n'importe quel terminal
  compatible, local, série ou distant, sans portage ;
- **la frugalité** : quelques kilo-octets de trafic et presque aucune mémoire ;
- **la survie** : à travers `tmux`, elle survit à la déconnexion de celui qui
  la regarde.

Et une quatrième, moins souvent dite : la contrainte force à ne montrer que
l'essentiel.

Historiquement, les fenêtres des applications textuelles étaient dessinées
avec les glyphes de la table *Box Drawing* d'Unicode — `─ │ ┌ ┐ └ ┘ ├ ┤` — ou,
avant Unicode, avec le jeu semi-graphique DEC qu'on activait par `ESC ( 0`.
Les terminaux récents vont bien au-delà : polices à ligatures, jeux de glyphes
techniques comme *Caskaydia*, émojis en couleur, et accélération matérielle
pour le rendu du texte. Le vieux cadre s'est considérablement élargi sans
changer de nature.

### Le prompt, TUI minimal

La plus petite interface en mode terminal est l'invite du shell. Le chapitre 1
a montré comment la composer avec `PS1` ; avec les séquences SGR, elle devient
un afficheur d'état : couleur selon le code de retour de la commande
précédente, branche Git courante, heure, répertoire tronqué.

C'est un bon exercice, et le rappel utile que la frontière entre « ligne de
commande » et « interface texte » est une pente continue, non une marche.

### Le paysage logiciel

Le multiplexeur de terminaux est l'outil de base de ce monde : `tmux` (licence
BSD) et `screen` (projet GNU) permettent d'afficher plusieurs environnements
shell dans une seule fenêtre, côte à côte — un éditeur, une exécution, une
surveillance. On a vu en 3.3 comment ils fonctionnent, et pourquoi la session
survit à la déconnexion. Leur vocabulaire — *session*, *window*, *pane* — et
leurs raccourcis sont un sujet en soi.

Les bibliothèques ont suivi la même trajectoire. `ncurses`, l'historique,
abstrait terminfo et gère le rafraîchissement différentiel. Les alternatives
récentes raisonnent en termes de boîtes et de disposition, comme les
bibliothèques graphiques : `textual` en Python en est l'exemple le plus abouti,
avec un rendu qui se rapproche réellement d'une interface complète.

Quant aux applications, elles couvrent à peu près tous les usages : `weechat`
pour l'IRC, `mutt` pour le courriel, `htop` pour les processus, `ncdu` pour
l'espace disque, `lazygit` pour Git. Les listes communautaires — *awesome-tuis*
— en recensent des centaines. Et il existe même des tentatives d'environnement
de bureau complet en mode texte, comme `twin` : plus démonstration que outil
quotidien, mais la démonstration est éloquente.

Un dernier point, qui justifie le sujet dans ce livre. Ces outils sont
pilotables par programme. `tmux` a une bibliothèque Python (`libtmux`), `vim`
s'utilise en client-serveur, `textual` compose des interfaces. On peut donc
assembler des outils sur mesure à partir de briques existantes — ce qui est
exactement le propos du chapitre 1, transposé de la ligne de commande à
l'écran.

---

## 3.7 Première étude de cas : `vi`

### Pourquoi `vi`, et pas un autre

`vi` est le programme à étudier pour trois raisons.

C'est d'abord la première TUI largement diffusée, et son nom le dit : `vi`
signifie *visual*, parce que c'est l'**interface visuelle** d'un éditeur de
lignes antérieur, `ex`. La lignée est `ed` → `ex` → `vi` : un éditeur
travaillant une ligne à la fois sur du papier, puis un éditeur de lignes
étendu, puis la version qui exploite enfin l'écran. Chaque couche est encore
là, et `vi` est le seul programme courant où l'on peut observer les trois.

C'est ensuite un programme **façonné par les contraintes de ce chapitre**. Il
a été conçu avec, pour référence, le clavier du terminal ADM-3A. Sur ce
clavier, les touches `h`, `j`, `k` et `l` portent les flèches imprimées ; la
touche `Échap` est là où se trouve aujourd'hui la tabulation ; le tilde `~`
partage sa place avec `Home` — ce qui explique le `~` de `vi` pour désigner le
répertoire personnel, et les `~` qui marquent les lignes vides en fin de
tampon. Les choix de touches ne sont pas arbitraires : c'est de l'ergonomie
pour un clavier qui n'existe plus.

C'est enfin un programme fait pour une liaison lente. Les débits courants
étaient de 110 bauds, soit environ onze caractères par seconde — plus lent
qu'un dactylographe rapide. Une commande devait donc tenir en très peu de
frappes. D'où une règle de conception qui est restée : limiter le nombre de
touches pour atteindre son but, limiter les mouvements des doigts, et
s'appuyer sur des moyens mnémotechniques anglophones — `d` pour *delete*, `y`
pour *yank*, `c` pour *change*, `w` pour *word*.

### Les modes, ou la vraie raison de la confusion

`vi` est **modal**. En mode normal, les touches sont des commandes ; en mode
insertion, elles produisent du texte. `h` déplace le curseur d'un caractère à
gauche en mode normal, et insère la lettre « h » en mode insertion.

C'est le point de blocage de tout débutant, et c'est pourtant la seule
décision qui rend le reste possible. Un éditeur non modal doit réserver des
combinaisons avec `Ctrl` ou `Alt` pour ses commandes, et il n'y en a pas
assez. Un éditeur modal a **tout l'alphabet** disponible, deux fois, en
minuscules et en capitales.

Les modes de `vi` historique sont trois : normal, insertion, et le mode `ex`
(la ligne de commande, introduite par `:`). Vim en ajoute — visuel, visuel
par blocs, remplacement, terminal — mais les trois premiers suffisent à tout.

### Une langue, pas une liste de raccourcis

Voici l'idée qui fait la différence entre connaître `vi` et savoir s'en
servir, et la meilleure formulation en est celle d'un fameux message de
StackOverflow intitulé « Votre problème avec Vim, c'est que vous ne comprenez
pas vi » :

> Le « Zen » de `vi`, c'est que vous parlez une langue.

Les commandes ne sont pas une liste à mémoriser, c'est une grammaire à
combiner. Elle a des verbes, des sujets, des objets, des adjectifs.

Les **verbes** sont les opérateurs : `d` supprimer, `y` copier, `c` changer,
`>` indenter, `!` filtrer.

Les **sujets** sont les déplacements. Tout déplacement valide est un sujet
valide pour tout verbe. `w` est « jusqu'au mot suivant », donc `dw` est
« supprimer jusqu'au mot suivant ». `}` est « jusqu'à la fin du paragraphe »,
donc `y}` est « copier jusqu'à la fin du paragraphe ». Une recherche est un
déplacement, donc `d/foo` est « supprimer d'ici jusqu'à la prochaine ligne
contenant *foo* ». Une marque est un déplacement, donc `y'a` est « copier
d'ici jusqu'à la ligne portant la marque *a* ».

Les **objets** sont les registres, préfixés par `"`. `"add` supprime la ligne
dans le registre *a* ; `"ap` la recolle. Il y a vingt-six registres nommés et
vingt-six marques.

Les **adjectifs** sont les comptes. `3J` joint les trois lignes suivantes ;
`d5}` supprime d'ici à la fin du cinquième paragraphe.

Le modèle général de la commande est donc :

```
[registre] [compte] VERBE [compte] SUJET
```

Et le doublement d'un verbe signifie « sur la ligne entière » : `dd` supprime
la ligne, `yy` la copie, `cc` la change. `yy` n'est pas une commande à part :
c'est un synonyme commode de `y_`.

Une fois cette grammaire comprise, on n'apprend plus des raccourcis. On
apprend des mots, et les combinaisons viennent seules. C'est, très exactement,
ce que bash fait avec les commandes : un petit vocabulaire, une règle de
composition, et une expressivité qui dépasse la somme des parties.

### Les commandes du mode normal

Les tableaux qui suivent sont un récapitulatif de référence, dans l'ordre des
besoins : se déplacer, insérer, supprimer, modifier, déplacer du texte.

**Se déplacer dans la ligne et le texte**

| Commande | Effet |
|---|---|
| `h` `j` `k` `l` | gauche, bas, haut, droite |
| `0` / `$` | début / fin de ligne |
| `^` | premier caractère non blanc de la ligne |
| `n¦` | caractère `n` de la ligne |
| `w` / `W` | mot suivant (petit / grand mot) |
| `e` / `E` | fin du mot |
| `b` / `B` | mot précédent |
| `+` ou `Entrée` / `-` | premier caractère de la ligne suivante / précédente |
| `(` / `)` | début / fin de la phrase courante |
| `{` / `}` | début / fin du paragraphe courant |
| `[[` / `]]` | début / fin de la section courante |
| `nG` | aller à la ligne `n` du fichier |

**Se déplacer dans l'écran**

| Commande | Effet |
|---|---|
| `H` / `M` / `L` | première / médiane / dernière ligne de l'écran |
| `nH` / `nL` | `n` lignes sous le haut / au-dessus du bas de l'écran |
| `Ctrl-F` / `Ctrl-B` | un écran en avant / en arrière |
| `Ctrl-D` / `Ctrl-U` | un demi-écran en avant / en arrière |
| `Ctrl-E` / `Ctrl-Y` | défiler d'une ligne |
| `Ctrl-L` | redessiner l'écran |
| `z` / `z.` / `z-` | amener la ligne courante en haut / au milieu / en bas |

`Ctrl-L` n'est pas une commodité : sur une liaison bruitée, un caractère perdu
désynchronisait l'écran, et il fallait tout redemander. La commande a survécu
à la raison qui l'a fait naître — et reste utile le jour où un programme
d'arrière-plan écrit par-dessus votre écran.

**Chercher**

| Commande | Effet |
|---|---|
| `/motif` / `?motif` | chercher vers l'avant / vers l'arrière |
| `n` / `N` | répéter la recherche, même sens / sens inverse |
| `fx` / `Fx` | aller **sur** la prochaine / précédente occurrence de `x` |
| `tx` / `Tx` | aller **avant** la prochaine / **après** la précédente occurrence |
| `;` / `,` | répéter ce déplacement, même sens / sens inverse |

**Marquer**

| Commande | Effet |
|---|---|
| `mx` | marquer la position courante avec `x` (`[a-zA-Z]`) |
| `` `x `` | revenir **à la position** marquée par `x` |
| `'x` | revenir **au début de la ligne** marquée par `x` |
| ``` `` ``` / `''` | revenir à la marque précédente / à sa ligne |

**Insérer**

| Commande | Effet |
|---|---|
| `i` / `I` | insérer ici / au début de la ligne |
| `a` / `A` | ajouter après le curseur / en fin de ligne |
| `o` / `O` | ouvrir une ligne en dessous / au-dessus |

**Supprimer, modifier, déplacer**

| Commande | Effet |
|---|---|
| `d` + sujet / `dd` / `D` | supprimer / la ligne / jusqu'à la fin de ligne |
| `x` / `X` | supprimer le caractère sous / avant le curseur |
| `c` + sujet / `cc` / `C` | changer / la ligne / jusqu'à la fin de ligne |
| `r` / `R` | remplacer un caractère / passer en mode remplacement |
| `s` / `S` | substituer le caractère / la ligne entière |
| `~` | changer la casse du caractère |
| `y` + sujet / `yy` | copier / la ligne entière |
| `p` / `P` | coller après / avant le curseur |
| `J` | joindre la ligne suivante à la courante |

**Divers, et sortir**

| Commande | Effet |
|---|---|
| `.` | rejouer la dernière commande de modification |
| `u` / `U` | annuler la dernière commande / les modifications de la ligne courante |
| `Ctrl-G` | afficher les statistiques du fichier |
| `"b` + commande | utiliser le registre `b` pour cette commande |
| `@b` | **exécuter** le contenu du registre `b` comme des commandes |
| `Q` | passer en mode `ex` |
| `ZZ` | enregistrer et quitter |

La commande `.` est celle qui change le plus la pratique : combinée à une
recherche, elle remplace la plupart des macros. On corrige une occurrence,
puis `n` `.` `n` `.` suffit.

Et `@` est probablement la commande la plus obscure de `vi` : elle exécute le
contenu d'un registre comme s'il s'agissait de commandes tapées. Puisqu'on
peut écrire du texte dans un registre, on peut **fabriquer** une commande dans
le tampon, la copier dans un registre, et l'exécuter. L'éditeur devient son
propre langage.

### Le mode `ex` : adresses et commandes globales

Tout ce qui commence par `:` est une commande `ex`, héritée des éditeurs de
lignes. Leur modèle est :

```
:adresse COMMANDE OPTIONS
```

L'**adresse** est une ligne ou un intervalle de lignes. C'est la moitié de la
puissance de `ex`, et elle est systématique :

| Adresse | Désigne |
|---|---|
| `.` | la ligne courante |
| `$` | la dernière ligne |
| `n` | la ligne `n` |
| `%` | toutes les lignes (synonyme de `1,$`) |
| `n,m` | les lignes `n` à `m` |
| `/motif/` / `?motif?` | la prochaine / précédente ligne contenant le motif |
| `'a,'b` | de la marque `a` à la marque `b` |
| `.,+21` | de la ligne courante aux 21 lignes suivantes |

Les commandes utiles, ensuite, sont peu nombreuses :

| Commande | Effet |
|---|---|
| `:w` / `:w!` / `:w >> fichier` | écrire / forcer / ajouter à un fichier |
| `:r fichier` | insérer le contenu d'un fichier |
| `:q` / `:q!` / `:wq` / `:x` | quitter / forcer / enregistrer et quitter |
| `:e!` | relire le fichier en perdant les modifications |
| `:s/motif/remplacement/cgp` | substituer — `c` confirmer, `g` global, `p` afficher |
| `:&` / `:~` | répéter la substitution |
| `:d` / `:m` / `:co` ou `:t` / `:j` | supprimer / déplacer / copier / joindre des lignes |
| `:g/motif/cmd` | appliquer `cmd` à **toutes** les lignes correspondant au motif |
| `:v/motif/cmd` | appliquer `cmd` à toutes les lignes **ne** correspondant **pas** |
| `:set option` | régler une option |
| `:map` / `:ab` | définir un raccourci / une abréviation |
| `:so fichier` | évaluer les commandes `ex` contenues dans un fichier |
| `:!commande` | exécuter une commande du système |
| `:n` / `:args` / `:e fichier` | tampon suivant / liste / ouvrir |

Les deux commandes à retenir absolument sont `:g` et `:v`. Elles appliquent
une commande à toutes les lignes qui satisfont — ou ne satisfont pas — une
expression régulière. Le `v` vient de *conVerse*.

```vim
:%s/foo/bar/g           " la substitution globale classique
:.,$v/bar/d             " d'ici à la fin, supprimer les lignes SANS « bar »
:%g/foo/m$              " déplacer toutes les lignes contenant « foo » à la fin
:%g/^ /-1j              " joindre chaque ligne commençant par un blanc à la précédente
:%g/foo/s/bar/zzz/g     " sur les lignes contenant « foo », remplacer bar par zzz
```

La dernière mérite un instant d'attention : séparer la **sélection** de la
**transformation** évite les expressions régulières à captures et
rétro-références qui ne fonctionnent qu'à moitié. C'est exactement la logique
d'un pipeline — un outil sélectionne, un autre transforme.

> **Note.** `grep` doit son nom à l'une de ces commandes. Dans `ed` et `ex`,
> `:g/re/p` signifiait « globalement, pour les lignes correspondant à cette
> *regular expression*, afficher ». L'utilitaire autonome qui fait la même
> chose en a pris le nom. De même, `sed` est l'éditeur `ed` transformé en
> filtre de flux. Les outils du chapitre 2 sortent, littéralement, de cet
> éditeur.

### L'éditeur n'est pas un silo

Voici le point qui, dans un livre sur l'environnement texte, justifie la place
de `vi`. L'éditeur n'est pas une application fermée sur elle-même : c'est un
**nœud dans le pipeline**.

La forme générale est :

```
:intervalle ! commande
```

Elle fait passer les lignes de l'intervalle à travers la commande, et les
remplace par sa sortie. N'importe quelle commande. Y compris un pipeline.

```vim
:%!sort                        " trier tout le fichier
:%!fmt                         " reformater les paragraphes
:%!sort | uniq -c | sort -n    " fréquence des lignes, triée
:'a,'b!column -t               " aligner en colonnes la zone entre deux marques
:r !ls -l | grep bin           " insérer le résultat d'un pipeline
:r !date                       " insérer la date
```

Tout ce que le chapitre 2 présentera — `sort`, `uniq`, `fmt`, `awk`, `sed`,
`column`, `jq` — devient une commande d'édition disponible depuis `vi`, sans
qu'aucune ligne de code n'ait été écrite pour cela dans l'éditeur. La
convention « lire sur l'entrée standard, écrire sur la sortie standard »
suffit.

C'est la même propriété qu'au chapitre 1, exprimée autrement : la richesse ne
vient pas de la taille du programme, elle vient de la **composition**. Bash
n'est riche que des outils installés ; `vi` n'est riche que des filtres
disponibles. Et dans les deux cas, la liste s'allonge sans que le programme
change.

### Forces et limites

Puisque ce chapitre est une étude de cas, il faut dire aussi ce que `vi` ne
fait pas.

Ce qu'il fait remarquablement bien : une grammaire d'édition dense et
composable, une personnalisation profonde par programmation, et une interface
claire, entièrement centrée sur le texte.

Ce qu'il ne fait pas : il ne traite pas les images, et il n'offre aucune
personnalisation graphique au-delà du choix de la police et des couleurs — la
grille de caractères est une limite dure. Et sa syntaxe de configuration, le
`vimscript`, est reconnue comme obscure, y compris par ceux qui l'écrivent.

Ces limites ne sont pas des défauts d'exécution : ce sont les conditions de ce
qui précède. Un éditeur qui raisonnerait en pixels ne pourrait pas se
contenter de vingt-six commandes à une lettre, ni tourner inchangé sur une
liaison série.

---

## 3.8 Ce que le terminal nous apprend

Trois constats pour fermer le chapitre.

**La frontière tracée par nécessité tient toujours.** Le noyau s'occupe de la
ligne, l'application s'occupe de l'écran. Ce partage, décidé parce que les
téléimprimeurs du marché étaient incompatibles, a produit une architecture où
la discipline de ligne, les sessions et les signaux sont communs à toutes les
applications, et où l'affichage reste libre. Un éditeur plein écran n'a jamais
eu à réimplémenter le contrôle des tâches, et le noyau n'a jamais eu à savoir
ce qu'est une fenêtre.

Le passage des consoles à `kmscon` en est la démonstration la plus récente, et
la plus nette. On remplace l'émulateur de terminal du noyau par un programme
ordinaire, et rien au-dessus ne bouge : ni `termios`, ni la discipline de
ligne, ni les sessions, ni les signaux. Ce qui peut être retiré d'une couche
sans que les couches supérieures s'en aperçoivent n'avait pas sa place dans
cette couche. Une bonne frontière se reconnaît à ce qu'on peut déménager d'un
côté sans prévenir l'autre.

**Une grammaire pauvre a plus de portée qu'un protocole riche.** `ESC`, un
crochet, des nombres, une lettre : cet alphabet minimal commande l'affichage
*et* décrit l'entrée, dans les deux sens, depuis quarante-cinq ans. Ni
l'émetteur ni le récepteur n'ont eu besoin d'un accord préalable, d'une
négociation de version, ou d'un catalogue d'interfaces. Chacun produit et
consomme le même texte minimal. C'est la même économie que les flux d'octets
du chapitre 1 — et c'est la raison pour laquelle on peut encore écrire une
interface complète en bash, avec `printf` pour seul moteur graphique.

**La robustesse est le prix d'entrée dans le commun.** L'automate du terminal
n'a aucune sortie « erreur ». L'inconnu est ignoré, le malformé abandonné,
l'octet invalide remplacé. Ce n'est pas de la négligence : c'est ce qu'exige
une interface publique, sans version et sans contrat, où l'émetteur peut être
un programme de 1979 ou de l'an prochain. Les systèmes qui refusent la
surprise ne durent pas sur de telles interfaces.

Les trois constats disent la même chose sous trois angles. L'environnement
texte sous Linux n'est pas riche parce que ses programmes sont puissants ; il
est riche parce que ses **interfaces sont pauvres**, stables et partagées. Le
chapitre suivant le montrera sur les outils eux-mêmes.

---

## Pour aller plus loin

**L'article de référence.** Linus Åkesson, « The TTY demystified »,
<https://www.linusakesson.net/programming/tty/> (2008). Le texte qui a inspiré
la structure de ce chapitre. À lire en entier.

**Pages de manuel.** `tty(1)`, `stty(1)`, `termios(3)`, `tty_ioctl(4)`,
`pts(4)`, `ptsname(3)`, `openpty(3)`, `ldattach(8)`, `infocmp(1)`,
`terminfo(5)`, `tput(1)`, `console_codes(4)`. Et, pour le contrôle des tâches,
la section « Job Control » de la documentation de la glibc (`info libc`).

**Dans le noyau.** `drivers/tty/n_tty.c` pour la discipline de ligne,
`drivers/tty/tty_io.c` pour le pilote tty, `drivers/tty/vt/` pour les
terminaux virtuels. Jonathan Corbet, Alessandro Rubini et Greg Kroah-Hartman,
*Linux Device Drivers*, chapitre 18 (O'Reilly).

**La console en espace utilisateur.** La page de changement de Fedora,
<https://fedoraproject.org/wiki/Changes/UseKmsconVTConsole>, est la source de
référence sur la bascule : périmètre, incompatibilités, plan de repli. La
discussion associée, <https://discussion.fedoraproject.org/t/172602>, donne
les objections et les cas limites. Le projet lui-même est sur
<https://github.com/dvdhrm/kmscon>, avec `libtsm`, son automate d'émulation
VT100 à VT520, extrait en bibliothèque séparée. Et `kmscon(1)` pour les
options — `--vt`, `--login`, `--sb-size`, `--font-engine`, `--xkb-layout` —
ainsi que `kmscon.conf(5)` pour la configuration persistante.

**Séquences d'échappement.** La norme ECMA-48, 5ᵉ édition, pour le cadre
normatif. Les manuels DEC VT100, VT220 et VT510 pour l'héritage, consultables
sur <https://vt100.net/>. Et surtout « XTerm Control Sequences » de Thomas
Dickey, <https://invisible-island.net/xterm/ctlseqs/ctlseqs.html>, qui décrit
l'état réel d'un émulateur moderne. L'automate d'analyse est décrit par Paul
Williams sur <https://vt100.net/emu/dec_ansi_parser>. Le document interne
`tty/sequences-terminal-reference.md` du présent projet donne un tableau de
référence complet des séquences d'usage courant.

**Écrire une TUI.** Dylan Araps, « Writing a TUI in BASH »,
<https://github.com/dylanaraps/writing-a-tui-in-bash>. Pour les bibliothèques,
`ncurses` et sa documentation, et `textual` (<https://textual.textualize.io/>)
pour l'approche moderne. La liste *awesome-tuis*
(<https://github.com/rothgar/awesome-tuis>) recense les applications.

**`vi` et `ex`.** « Your problem with Vim is that you don't grok vi », sur
StackOverflow — la meilleure présentation de la grammaire de `vi` jamais
écrite. <https://vimregex.com/> pour les expressions régulières de `vi`. Et,
pour le clavier qui a tout décidé, les pages de Xah Lee sur le terminal
ADM-3A : <http://xahlee.info/kbd/history_of_vi_keys.html>.

---

> **Note de production.** Les illustrations de ce chapitre sont au format SVG
> dans `chapitres/03-terminal/tty/`. Le format SVG n'est pas pris en charge
> par groff `-mom` : avant la compilation, il faudra les convertir en PDF dans
> `chapitres/03-terminal/assets/`, par exemple avec
> `rsvg-convert -f pdf -o assets/nom.pdf tty/nom.svg` ou
> `inkscape --export-type=pdf`, puis les référencer par la macro
> `.ILLUSTRATION`. Les illustrations utilisées ici sont, dans l'ordre :
> `pile-tty-flux-octets.svg`, `trois_familles_de_tty_linux.svg`,
> `pile-tty-bash-tui.svg`, `ssh_sshd_pty_chain.svg`, `symetrie-sequences.svg`
> et `automate-terminal.svg`. Une septième illustration serait utile en 3.7 :
> la disposition du clavier ADM-3A, disponible en PNG dans
> `parking_lot/vim/adm-3d-keyboard-layout.png`, à convertir également.
