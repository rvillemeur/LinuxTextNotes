# Chapitre 8 — Du télétype au pseudo-terminal

> Brouillon de rédaction. Ce fichier est la source de travail du chapitre ;
> la conversion vers `index.mom` (groff `-mom`) viendra ensuite.

On appuie sur `Ctrl-C`, et la commande en cours s'arrête. Entre la touche et
l'arrêt, l'octet `0x03` a traversé l'émulateur de terminal, un
pseudo-terminal, puis un module du noyau qui l'a reconnu et a envoyé un signal
à tout un groupe de processus. Ce trajet a été fixé pour des téléimprimeurs,
et c'est par cette histoire que commence le chapitre. Il décrit ensuite la
pile du noyau, faite de trois couches sous un seul nom, les trois façons
d'obtenir un tty sous Linux, et ce que cette pile ajoute aux octets : les
sessions, les groupes de processus, les signaux.

---

## 8.1 Le télétype et l'origine du terminal

### Le *ticker* de bourse de 1869

L'ancêtre du terminal n'est pas un ordinateur, mais le *ticker* de bourse de
1869 : une machine électromécanique faite d'une machine à écrire, d'une longue
paire de fils et d'une imprimante à bande de papier. Il servait à distribuer
les cours de la bourse à distance, en temps réel.

Le *ticker* a évolué vers une machine plus rapide, qui travaillait sur un code
à cinq bits (le Baudot, puis sa variante normalisée ITA2) : le
*téléimprimeur*, en anglais **teletype**, abrégé en **TTY**. L'ASCII, codé sur
sept bits, n'arrive qu'en 1963, bien après ces machines. Les téléimprimeurs
ont formé un réseau mondial, le Telex, utilisé pour les télégrammes
commerciaux. À ce stade, il n'y a toujours pas d'ordinateur : seulement des
machines à écrire qui se parlent par paires de fils.

Un téléimprimeur fonctionne par symétrie. D'un côté, il lit les touches,
encode chaque caractère et l'envoie sur le fil. De l'autre, il reçoit des
caractères sur le fil, les décode et les **imprime sur du papier**. Deux
canaux indépendants, un dans chaque sens, et aucune mémoire de ce qui est
passé. On retrouve cette structure, intacte, dans la fenêtre de terminal d'un
bureau actuel.

> **Note.** Dans ce chapitre, le mot *terminal* désigne l'appareil (ou le
> programme) qui affiche les caractères et transmet les frappes. Le mot *tty*
> désigne le périphérique du côté du système, c'est-à-dire ce que le noyau
> présente aux processus. Les deux mots sont souvent employés l'un pour
> l'autre ; ils sont distingués ici, parce que la suite repose sur cette
> séparation.

### Un choix d'opportunité

Dans les années 1960, les ordinateurs deviennent capables de multitâche et
d'interaction en temps réel. La ligne de commande remplace le traitement par
lots, et il faut un périphérique pour taper des commandes et lire des
réponses. On utilise les téléimprimeurs parce qu'ils sont **disponibles sur le
marché**, et non parce qu'ils sont le bon outil.

Ce choix explique la suite. Les modèles de téléimprimeurs étaient nombreux et
incompatibles : longueur de mot, débit, contrôle de flux, parité. Il a donc
fallu une couche logicielle de compatibilité. Unix l'a placée **dans le
noyau**, et y a mis précisément ceci :

- la longueur de mot, le débit, le contrôle de flux et la parité ;
- quelques codes de contrôle élémentaires pour l'édition de la ligne en cours.

Et d'y laisser *dehors* tout le reste : les déplacements fins du curseur, les
couleurs, les attributs d'affichage. Ceux-là sont l'affaire des applications.

Ce partage, fait pour des raisons pratiques il y a plus de cinquante ans,
organise encore l'environnement texte sous Linux : le noyau gère la *ligne*,
l'application gère l'*écran*.

### L'écran, puis le VT100

À la fin des années 1970 arrivent les terminaux vidéo, dont le plus célèbre
est le **VT100** de Digital Equipment Corporation. L'écran remplace le papier,
et apporte une possibilité nouvelle : *réécrire* un caractère déjà affiché. Le
curseur cesse d'être une position mécanique irréversible pour devenir une
adresse.

Le VT100 n'a pas inventé les séquences d'échappement, mais il les a imposées.
Son jeu de commandes, normalisé plus tard sous le nom ANSI, puis ECMA-48, est
devenu le dialecte commun. Près de cinquante ans plus tard, les émulateurs de
terminal comprennent encore ces séquences. La plupart, y compris sous Wayland,
se déclarent avec `TERM=xterm-256color` : le nom de l'émulateur de X Window (le
système de fenêtrage historique des Unix), qui imitait le VT100, est resté
celui de la langue que parlent les terminaux.

Les téléimprimeurs et les terminaux vidéo ont pratiquement disparu, mais ce
qui reste porte leur nom et leur forme. Dans « The TTY demystified »,
l'article qui a inspiré ce chapitre, Linus Åkesson rappelle que l'héritage de ces
lourdes machines est toujours là, juste sous la surface. Il reconnaît aussi
que le sous-système tty n'a rien d'élégant, qu'il est fait d'un enchevêtrement
de cas particuliers, et pourtant central dans la conception de Linux et d'Unix
en général.

---

## 8.2 Anatomie d'un tty : trois couches, un seul nom

Un tty sous Linux est un empilement de trois éléments, que le noyau assemble.
Il faut les nommer séparément pour comprendre les différences entre familles
de terminaux : chacune modifie une couche et laisse les deux autres intactes.

![Pile tty, bash et application TUI : le flux d'octets dans les deux sens](assets/pile-tty-flux-octets.png)

### Le pilote matériel

En bas, le pilote du périphérique physique. Pour un terminal au bout d'un
câble série, c'est le pilote **UART** : il gère la transmission effective des
octets, les vérifications de parité, le contrôle de flux matériel. Il ne sait
rien du texte ; il transporte des octets.

Cette couche est la seule des trois qui change vraiment selon la famille de
terminal, et dans deux cas sur trois, elle n'existe pas.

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

On peut la voir comme « un `sed(1)` primitif au niveau du noyau » : c'est un
filtre, placé entre le périphérique et le
processus, qui transforme le flux dans les deux sens.

Il en découle un fait surprenant : **l'éditeur de ligne du terminal est dans
le noyau**. Quand on corrige une faute avec la touche de retour arrière, deux
choses très différentes peuvent se passer, selon le régime de la ligne.

#### Mode canonique et mode brut

La discipline de ligne a deux régimes principaux.

En **mode canonique** (on dit aussi *cooked*, « cuit »), la discipline
accumule les caractères dans un tampon et ne les livre au processus qu'au
retour chariot. Tant que la ligne n'est pas terminée, le processus ne voit
*rien*. Pendant ce temps, c'est le noyau qui fait l'écho des caractères et qui
applique les corrections. C'est le régime par défaut.

En **mode brut** (*raw*), la discipline ne retient rien : chaque octet est
livré au processus dès son arrivée, sans écho, sans édition, sans
interprétation. C'est le régime dont a besoin tout programme qui veut réagir à
une touche isolée.

Deux commandes suffisent pour le constater, avec un programme qui ne configure
rien lui-même :

```bash
stty -icanon      # on coupe le mode canonique
cat               # tapez du texte ; chaque caractère part immédiatement
```

Chaque caractère tapé est transmis à `cat` et réaffiché aussitôt. Supprimons
maintenant l'écho :

```bash
stty -echo
cat               # tapez : plus rien ne s'affiche à la frappe
```

Ce qui s'affiche encore est la sortie de `cat`, et non plus l'écho de la
frappe. Pour revenir à un état sain :

```bash
stty sane
```

> **Note.** L'expérience ne fonctionne ni avec bash ni avec `vim` : ces
> programmes configurent eux-mêmes, chaque fois qu'ils prennent la main, le
> régime dont ils ont besoin, et le réglage est aussitôt écrasé. Il faut un
> programme simple comme `cat` pour observer la discipline de ligne seule.

On comprend alors le fonctionnement de bash. Quand il permet de naviguer dans
l'historique avec les flèches, de compléter un nom de fichier avec la
tabulation ou de revenir au début de la ligne avec `Ctrl-A`, ce n'est pas la
discipline de ligne qui travaille : bash est passé en mode brut, et c'est
**readline**, dans l'espace utilisateur, qui réimplémente l'édition, en
beaucoup plus riche. L'éditeur du noyau ne sert qu'aux programmes qui ne font
pas mieux.

### Le pilote tty

En haut, le **pilote tty** (`drivers/tty/tty_io.c`). Il ne transforme pas les
octets. Il tient ce qui n'est pas de l'octet : la gestion de **session**, le
**contrôle des tâches** et la **génération des signaux**. La section *Session,
groupes de processus, terminal de contrôle* décrit cette couche.

Un point est à relever : le pilote tty est un objet **passif**, tout
comme la discipline de ligne. Aucun des deux ne décide quoi que ce soit : ils
tiennent un état que quelqu'un d'autre, en pratique le shell, doit mettre à
jour explicitement. Le noyau ne devine pas quel programme est au premier
plan ; on le lui dit.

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

### La configuration : `termios`

Toute cette configuration passe par l'appel système `ioctl(2)`, dont l'API
spécifique aux tty est documentée dans `tty_ioctl(4)`. Cette API n'est pas
portable, et mieux vaut passer par les enveloppes POSIX décrites dans
`termios(3)` (`tcgetattr()`, `tcsetattr()`). En ligne de commande,
l'équivalent est `stty(1)`, qui est une interface directe à `termios`.

La sortie de `stty -a` vaut d'être lue une fois en entier. Quelques champs
importants :

```
speed 38400 baud; rows 73; columns 238; line = 0;
intr = ^C; quit = ^\; erase = ^?; kill = ^U; eof = ^D; ... susp = ^Z ...
```

- **`speed`** : le débit. **Ignoré pour un pseudo-terminal**, puisqu'il n'y a
  plus de fil ; le champ survit par héritage.
- **`rows`, `columns`** : la taille du terminal. Ce sont « juste une paire de
  variables dans l'espace noyau ». Personne ne les mesure : l'émulateur les
  écrit, et les modifier envoie `SIGWINCH` au premier plan. Rien n'empêche d'y
  mettre des valeurs fausses.
- **`line`** : le numéro de discipline de ligne. `0` est N_TTY ; la liste des
  valeurs valides est dans `/proc/tty/ldiscs`.
- **`intr`, `quit`, `erase`, `kill`, `eof`, `susp`** : les caractères qui
  déclenchent une action au lieu d'être transmis. Ils sont
  **reconfigurables**, un par un.

L'ensemble tient du fourre-tout, et quelques expériences le montrent :

```bash
stty -F /dev/pts/3 rows 20      # redimensionne un AUTRE terminal
stty intr o                     # désormais la touche « o » envoie SIGINT
stty tostop; (sleep 5; echo bonjour) &   # le job s'arrêtera sur SIGTTOU
stty sane                       # remet tout d'aplomb
```

La troisième ligne s'explique par ce que décrit la section *Session, groupes
de processus, terminal de contrôle* : par défaut, un processus d'arrière-plan
peut écrire sur le terminal, et `tostop` supprime cette tolérance.

Enfin, le cas pratique le plus connu. Si la touche de retour arrière affiche
`^?` ou `^H` au lieu d'effacer, c'est que le terminal et la discipline de
ligne ne sont pas d'accord sur l'octet qu'elle envoie :

```bash
stty erase ^H      # ou
stty erase ^?
```

Les applications qui utilisent readline ne sont pas concernées : elles sont en
mode brut, et gèrent elles-mêmes la touche.

---

## 8.3 Les trois familles de terminaux

Il y a exactement trois façons d'obtenir un tty sous Linux. Elles diffèrent
par le bas de la pile, c'est-à-dire par ce qui fournit les octets, et elles
sont **rigoureusement identiques** par le haut : même `termios`, même
discipline N_TTY, même session, même terminal de contrôle, même `/dev/tty`.

Grâce à cette identité, un programme écrit pour un terminal fonctionne sur les
trois, sans une ligne de code spécifique.

![Les trois familles de terminaux sous Linux](assets/trois-familles-tty.png)

### Le terminal réel, au bout d'un câble

C'est le cas d'origine, et aujourd'hui le plus rare. Un appareil physique est
relié par une paire de fils à un UART de la machine. Le pilote UART remplit la
pile par le bas, et le fichier de périphérique s'appelle `/dev/ttyS0`,
`/dev/ttyS1`, et ainsi de suite.

Ce cas n'a pas tout à fait disparu. Il reste la console de secours des
serveurs, des routeurs et des cartes embarquées : avec un câble série et
`minicom` ou `screen /dev/ttyS0 115200` à l'autre bout, on parle à une machine
qui n'a plus de réseau. La commande `ldattach(8)` sert à attacher une
discipline de ligne particulière à une telle ligne.

La variante par modem ajoute une chose qui n'existe que là : la **détection de
raccrochage**. Quand la ligne tombe, le pilote UART envoie `SIGHUP` à la
session entière. C'est l'origine du nom de la commande `nohup(1)`, rencontrée
dans la première partie : « no hangup », immunité contre un raccrochage de
modem téléphonique.

### La console Linux

Dans la deuxième famille, il n'y a ni UART ni appareil. Le noyau lui-même
émule un terminal vidéo : il tient un tampon de caractères et d'attributs, et
le rend sur l'écran par le pilote graphique. Les périphériques s'appellent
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

Ce sous-système est plutôt rigide. Le nombre de consoles est
fixé, leur émulation est figée dans le noyau, leurs capacités sont celles que
le noyau implémente. D'où la troisième famille.

Cette description vaut depuis trente ans, et elle est en train de cesser
d'être exacte. Fedora est la première distribution majeure à faire passer ses
consoles à un émulateur en espace utilisateur, `kmscon`. Le mécanisme est
celui de la troisième famille, appliqué à la deuxième (voir la section
*`kmscon` : la console Linux rejoint les pseudo-terminaux*).

### Le pseudo-terminal

La troisième famille, de très loin la plus courante aujourd'hui, fait
**remonter l'émulation du terminal dans l'espace utilisateur**. Le noyau garde
tout le sous-système tty (sessions, contrôle des tâches, discipline de ligne),
et un programme ordinaire fournit les octets.

C'est pour cela que le **pseudo-terminal**, ou **pty**, a été inventé : pour
pouvoir déplacer l'émulation sans rien démonter de ce qui est au-dessus.

Un pseudo-terminal a deux extrémités, créées ensemble :

- l'extrémité tenue par l'émulateur, obtenue en ouvrant `/dev/ptmx` (le
  *pseudo-teletype multiplexor*), que le noyau appelle le **maître** ;
- l'extrémité côté processus, qui apparaît comme un fichier `/dev/pts/N` et
  que le noyau appelle l'**esclave**. C'est elle qui devient `stdin`, `stdout`
  et `stderr` du shell.

Les deux noms désignent une **position**, pas une hiérarchie. Le maître n'a
aucune autorité sur l'esclave : il est simplement du côté de l'écran, et
l'esclave du côté du programme. La fonction `ptsname(3)` donne, depuis le
descripteur du maître, le nom du fichier esclave correspondant. Les fonctions
`openpty(3)` et `forkpty(3)` font tout cela en un seul appel.

> **Note.** `man 4 pts` décrit ces fichiers : `/dev/ptmx` est de type
> caractère, majeur 5, mineur 2, en mode 0666, et les esclaves apparaissent
> dans un système de fichiers `devpts` monté sur `/dev/pts`. Le numéro `N`
> dans `/dev/pts/N` est attribué à la création et réutilisé après fermeture.

Ce que fait un émulateur de terminal, concrètement, tient en cinq étapes :

1. il dessine sa fenêtre, ses polices, sa barre de défilement : un travail
   purement graphique, qui ne concerne pas le tty ;
2. il demande au noyau un pseudo-terminal, et garde l'extrémité maître ;
3. il lance un shell ;
4. il raccorde les descripteurs 0, 1 et 2 du shell à l'extrémité esclave
   `/dev/pts/N` ;
5. il entre dans une boucle : lire les frappes de la fenêtre et les écrire sur
   le maître ; lire les octets qui ressortent du maître, les interpréter, et
   redessiner.

![Pile et flux de communication : tty, bash et application TUI](assets/pile-tty-bash-tui.png)

Le trajet complet d'une frappe comporte un détour surprenant. Appuyons sur `a`
dans la fenêtre :

1. l'émulateur encode l'octet `0x61` et l'écrit sur le maître ;
2. la discipline de ligne le reçoit. En mode canonique, elle le **range dans
   son tampon** et en fait l'écho, c'est-à-dire qu'elle le renvoie vers le
   maître, donc vers l'écran ;
3. l'émulateur lit cet écho et affiche `a`. **Le programme, lui, n'a encore
   rien vu** ;
4. on appuie sur `Entrée`. La discipline de ligne livre alors la ligne entière
   à qui lit sur `/dev/pts/N` ;
5. le programme travaille, et écrit sa réponse sur son descripteur 1 ;
6. la discipline de ligne traite la sortie : `\n` devient `\r\n` ;
7. les octets ressortent par le maître ;
8. l'émulateur les interprète et dessine.

En mode canonique, le caractère affiché pendant la frappe n'a donc jamais
atteint le programme : il a fait un aller-retour dans le noyau. En mode brut,
sous bash, `vim` ou `tmux`, l'écho du noyau est coupé, et c'est l'application
qui réaffiche la frappe par la voie de sortie normale, étapes 5 à 8.

Cela explique deux observations familières. D'abord, un mot de passe
n'apparaît pas à l'écran parce que le programme a simplement **désactivé
l'écho** le temps de la saisie. Ensuite, quand un programme plante en laissant
le terminal muet, il a été tué avant d'avoir rétabli le régime qu'il avait
changé. D'où `stty sane`, ou `reset`, qui en est la version complète.

### Le terminal ssh : deux pseudo-terminaux en série

Les terminaux `ssh` sont souvent présentés comme une quatrième famille. Il
s'agit en fait de **deux pseudo-terminaux chaînés**.

![Chaîne des terminaux dans une session ssh](assets/ssh-chaine-pty.png)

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

Ce schéma explique plusieurs comportements.

- L'écho visible en session distante est produit par la machine **distante**.
  C'est pourquoi on « sent » la latence du réseau à la frappe : chaque
  caractère fait l'aller-retour.
- `Ctrl-C` est transmis comme l'octet `0x03` ; c'est la discipline de ligne du
  pty **distant** qui le transforme en `SIGINT`. Le signal n'a pas traversé le
  réseau, seulement l'octet.
- Si `ssh` n'a pas de terminal sur son entrée standard, il n'en demande pas
  sur le serveur. C'est le message rencontré au chapitre *Redirections et
  tubes* avec les documents en place :

```
Pseudo-terminal will not be allocated because stdin is not a terminal
```

Ce message n'indique pas une erreur : `ssh` constate qu'il n'y a pas de
terminal à relayer, et n'en alloue donc pas à l'autre bout.

### `tmux` : des pseudo-terminaux qui survivent à la déconnexion

Le même mécanisme s'empile. Un multiplexeur comme `tmux` se compose de deux
programmes. Le serveur n'a pas de terminal : il tient le maître d'un
pseudo-terminal pour chaque panneau, et lance un shell sur chaque esclave. Le
client tourne dans le terminal de l'utilisateur, le met en mode brut, et
communique avec le serveur par une socket Unix rangée dans
`/tmp/tmux-UID/`. Le serveur fait donc le travail d'un émulateur de
terminal : il lit ce que les programmes écrivent dans chaque panneau, tient à
jour une grille de caractères par panneau, et redessine le tout dans le
terminal du client avec ses propres séquences. C'est pourquoi `TERM` vaut
`tmux-256color` à l'intérieur, et non le nom de l'émulateur.

La liste des processus montre cette organisation :

```
$ ps -eo pid,sid,tty,comm | grep -E 'tmux|pts/'
 4260  4260 ?        tmux: server
 4261  4261 pts/0    bash
 4366  4366 pts/2    tmux: client
```

Le serveur n'a pas de terminal de contrôle (le `?`). Le shell du panneau
dirige sa propre session, sur son propre pseudo-terminal `pts/0`. Seul le
client appartient au terminal de l'utilisateur, ici `pts/2`.

Quand la connexion `ssh` tombe, `sshd` ferme le maître du pseudo-terminal
distant, et le noyau envoie `SIGHUP` aux processus de la session qui en
dépend. Le client `tmux` en fait partie, et il meurt. Le serveur et les shells
des panneaux n'en font pas partie : ils ont leurs propres pseudo-terminaux,
toujours ouverts, et ne reçoivent rien. Il suffit de se reconnecter et de
lancer un nouveau client :

```bash
tmux new -s travail      # créer une session nommée
# déconnexion, panne de réseau, fermeture du portable…
tmux attach -t travail   # tout est là, inchangé
```

Rien de tout cela n'a demandé de modifier le noyau, `ssh` ou le shell :
`tmux` utilise les pseudo-terminaux comme n'importe quel émulateur, et les
sessions comme n'importe quel programme. `screen` procédait déjà ainsi en
1987.

Ce livre est né d'une curiosité de ce genre. L'auteur travaillait dans `vim`
et `tmux`, et a voulu comprendre ce qui se passait en dessous. En démontant
le terminal couche par couche, il a trouvé un ensemble cohérent, alors que
personne ne l'avait conçu d'un seul tenant : des pièces ajoutées sur
cinquante ans, qui s'emboîtent parce que chacune respecte les mêmes
conventions.

### `kmscon` : la console Linux rejoint les pseudo-terminaux

La deuxième famille est la seule des trois où l'émulation du terminal se fait
dans le noyau. Cette exception est reconnue depuis longtemps, et elle est en
train de disparaître. En 2026, Fedora 45 est la première distribution majeure
à remplacer la console du noyau par un programme ordinaire : **`kmscon`**.

#### Ce qui est remplacé, exactement

Dire que « le noyau n'émule plus de terminal » est presque exact, et la nuance
compte pour comprendre l'architecture.

Du côté du noyau, deux morceaux distincts se cachent derrière le mot
« console ». Le sous-système **VT** (`drivers/tty/vt/`) tient les terminaux
virtuels : il interprète les séquences d'échappement, maintient le tampon de
caractères et d'attributs, et gère la commutation entre consoles. Le pilote
**`fbcon`** est le dessinateur : il prend ce tampon et le rend en pixels sur
le tampon vidéo.

La proposition de changement de Fedora vise `fbcon` nommément (« replace the
kernel console fbcon with the userspace console kmscon ») et annonce comme
objectif de plus long terme de déprécier l'émulation `fbcon`/`fbdev` dans le
noyau, dont elle est « la première étape ». Le projet `kmscon`, lui, se décrit
depuis ses débuts comme une tentative de remplacer l'implémentation VT du
noyau par une console en espace utilisateur.

En pratique, aujourd'hui :

- `kmscon` ouvre directement le périphérique DRM/KMS de la carte graphique, et
  dessine lui-même les caractères. Il ne dépend d'aucune bibliothèque
  graphique, seulement de `libdrm` ;
- l'émulation de terminal proprement dite, c'est-à-dire l'automate VT100 à
  VT520 décrit au chapitre *Codes de contrôle et interfaces texte*, est
  assurée par la bibliothèque **`libtsm`**, en espace utilisateur ;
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
chaque nouveau terminal » ; dans l'unité `systemd` de Fedora, c'est `agetty` :

```
kmscon --vt=tty3 --seats=seat0 --no-switchvt --login -- /sbin/agetty …
```

Le programme fils a donc besoin d'un terminal, et ce terminal ne peut pas être
le VT lui-même : si c'était le cas, c'est encore l'émulateur du noyau qui
interpréterait les séquences, et `libtsm` ne servirait à rien. Le terminal du
fils est donc un **pseudo-terminal**, exactement comme sous `xterm` ou sous
`ssh`. `kmscon` tient le maître, `agetty` puis le shell tiennent l'esclave.

Un `tty` tapé dans une console le confirme : la réponse est `/dev/pts/1`,
comme dans une fenêtre Konsole, et non `/dev/tty3`.

Conséquence : **les trois familles deviennent deux**. Le terminal série reste
à part, parce que ses octets viennent d'un câble. Tout le reste (console
locale, fenêtre de bureau, session `ssh`, `tmux`) devient un programme en
espace utilisateur au-dessus d'un pseudo-terminal. La solution inventée au
début des années quatre-vingt pour les connexions réseau et les fenêtres
graphiques finit par absorber la console du noyau.

L'architecture décrite à la section *Anatomie d'un tty : trois couches, un
seul nom* rend ce changement possible : rien au-dessus de la couche d'octets
ne bouge. Même `termios`, même discipline N_TTY, mêmes sessions, mêmes groupes
de processus, mêmes signaux. On change d'émulateur et `Ctrl-C` fonctionne
exactement comme avant, parce qu'il n'a jamais dépendu de l'émulateur.

#### Ce qu'on y gagne

Les arguments retenus par Fedora sont ceux qu'on attend d'un passage en espace
utilisateur, plus quelques-uns propres au cas.

**Clavier.** `kmscon` utilise `libxkbcommon`, c'est-à-dire le même moteur de
dispositions que X11 et Wayland, sans dépendre d'eux. Il gère plusieurs
dispositions à la fois, avec un raccourci configurable pour passer de l'une à
l'autre, ce que la console du noyau n'a jamais su faire.

**Unicode et polices.** Rendu par `freetype` ou `pango`, police choisie par
`fontconfig`, meilleure gestion des caractères à double chasse. Afficher du
japonais ou de l'arabe dans la console ne dépend plus d'une police de 256
glyphes chargée par `setfont`.

**Défilement.** Un tampon de défilement de 1000 lignes par défaut, réglable
par `--sb-size`, parcouru par `Maj+PageHaut` et `Maj+PageBas`.

**Robustesse.** L'argument le plus parlant : « un plantage de `kmscon` fait
que le service `systemd` le redémarre ; un plantage de `fbcon` déclenche un
*kernel panic* ». Et un émulateur de terminal en espace utilisateur ne peut
plus servir de surface d'attaque contre le noyau.

**Repli.** Si `kmscon` ne démarre pas, Fedora revient à `getty` et `fbcon`.

#### Ce qu'on y perd

La liste des incompatibilités est courte et précise, et elle concerne surtout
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
> 2026. Des rapports d'anomalie postérieurs font état de consoles
> inutilisables sur certaines configurations, et d'un retour à `fbcon`. Le
> détail de ce qui a été livré dans la version finale, et sur quel matériel,
> est à vérifier avant publication. Quelle que soit l'issue, la direction est
> claire : l'émulation de terminal quitte le noyau, et la console locale
> rejoint la famille des pseudo-terminaux.

---

## 8.4 Session, groupes de processus, terminal de contrôle

Jusqu'ici le tty transportait des octets. Il porte aussi une structure de
contrôle, et c'est elle qui explique le comportement de `Ctrl-C`, de
`Ctrl-Z`, de `&`, et des commandes `jobs`, `fg` et `bg` vues au chapitre
*Processus, orchestration et signaux*.

### Processus, groupe, session

Un processus Unix appartient à trois ensembles emboîtés.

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
contrôle, et le **groupe de processus de premier plan**. Il les retient de
façon **passive**. Le noyau ne devine pas qui est au premier plan : c'est le
meneur de session qui s'y installe, par un appel `ioctl`. La taille du
terminal fonctionne de la même façon : l'émulateur l'écrit, personne ne la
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
| `Z` | zombie : terminé, mais pas encore récolté par son parent |

### Les signaux du terminal

Le tableau suivant rassemble les signaux que le sous-système tty produit ou
qui le concernent directement. L'action indiquée est l'action par défaut, en
l'absence de gestionnaire ; la section *Étape 8 : les signaux et le nettoyage*
montre comment en installer un avec `trap`.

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

Quelques remarques sur ce tableau.

`SIGINT` et `SIGTSTP` sont envoyés au **groupe de premier plan**, pas au
processus. C'est pourquoi `Ctrl-C` dans un pipeline interrompt le pipeline
entier : le pipeline est un groupe.

`SIGSTOP` ne peut pas être intercepté, et c'est pour cela que le contrôle des
tâches n'en envoie pas. `^Z` déclenche `SIGTSTP`, que l'application *peut*
intercepter, ce qui lui laisse l'occasion de ranger l'écran avant de
s'arrêter, comme le montre l'exemple ci-dessous.

`SIGTTOU` explique le réglage `tostop` essayé plus haut. Par défaut, un job
d'arrière-plan peut écrire sur le terminal, d'où les sorties qui s'intercalent
dans l'invite. Avec `stty tostop`, il est suspendu à sa première écriture.
On peut d'ailleurs s'interroger sur l'intérêt de `SIGTTIN` et `SIGTTOU` plutôt
que d'un blocage d'entrée-sortie ordinaire, et relever l'asymétrie : écrire sur
un terminal **arrêté par le contrôle de flux** bloque le processus, alors
qu'écrire depuis un job **d'arrière-plan** produit un `SIGTTOU`.
L'explication : le pilote tty raisonne sur des jobs entiers, non sur des
processus individuels.

Enfin, le **contrôle de flux** par caractères survit : `^S` (ASCII 19) suspend
l'affichage, `^Q` (ASCII 17) le reprend. C'est l'explication la plus fréquente
d'un terminal « gelé » sans raison apparente. Quand le tampon du noyau est
plein, `write(2)` bloque, ou échoue avec `EAGAIN` en entrée-sortie non
bloquante.

### Le trajet d'un `Ctrl-Z`, étape par étape

Voici un exemple qui fait travailler ensemble toutes les pièces.
Un éditeur plein écran est ouvert, une longue substitution est en cours, et on
appuie sur `Ctrl-Z`.

1. La discipline de ligne est configurée pour intercepter `^Z` (ASCII 26).
   Elle **n'attend pas** que l'éditeur lise quoi que ce soit : elle envoie
   instantanément `SIGTSTP` au groupe de processus de premier plan, qui
   contient l'éditeur et ses enfants.
2. L'éditeur a installé un gestionnaire pour `SIGTSTP`. Le noyau l'exécute.
   Le gestionnaire ramène le curseur sur la dernière ligne de l'écran, en
   écrivant des séquences de contrôle sur le terminal, ce qui fonctionne,
   puisque l'éditeur est encore au premier plan. Puis l'éditeur envoie
   `SIGSTOP` à son propre groupe de processus.
3. L'arrêt est rapporté au meneur de session par `SIGCHLD`, qui porte le PID
   suspendu. Quand tous les processus de premier plan sont suspendus, le shell
   **lit la configuration du terminal et la met de côté**, s'installe lui-même
   comme groupe de premier plan par un appel `ioctl`, et affiche quelque chose
   comme `[1]+ Stopped`.
4. `ps(1)` montre alors l'état `T`. Si l'on réveille l'éditeur avec `bg`, ou
   avec un `kill` qui envoie `SIGCONT`, son gestionnaire tente de redessiner
   l'écran, donc d'écrire sur le terminal. Comme il est maintenant un job
   d'arrière-plan, il reçoit `SIGTTOU` et s'arrête de nouveau. Le shell
   réaffiche `[1]+ Stopped`.
5. Avec `fg`, le shell procède dans le bon ordre : il **restaure d'abord** la
   configuration de discipline de ligne qu'il avait mise de côté, puis il fait
   du job le groupe de premier plan, puis il envoie `SIGCONT` au groupe. Le
   redessin réussit, parce que cette fois l'éditeur est bien au premier plan.

Cet enchaînement illustre la remarque faite plus haut : le pilote tty est
passif. Rien dans ces cinq étapes n'est décidé par le noyau. Le shell
sauvegarde, restaure, s'installe, signale ; l'éditeur intercepte, range,
s'arrête, redessine. Le noyau ne fait que transporter les octets et produire
les signaux qu'on lui demande.

Cette organisation est celle des premiers Unix, et un noyau Linux de 2026 la
garde presque telle quelle ; le passage des consoles à `kmscon` n'y change
rien. Reste à voir ce que les programmes écrivent dans ce flux d'octets pour
placer le texte à l'écran au lieu de l'empiler : c'est le sujet du chapitre
suivant.

---

> **Note de production.** Les quatre illustrations de ce chapitre sont
> dessinées en `pic` dans `chapitres/03-terminal/assets/`, dans l'ordre où
> elles apparaissent : `pile-tty-flux-octets.pic`, `trois-familles-tty.pic`,
> `pile-tty-bash-tui.pic` et `ssh-chaine-pty.pic`. Les fichiers `.png` du même
> nom ne sont que des aperçus pour le brouillon Markdown. Au passage en
> `.mom`, chaque figure s'insère avec `.so` et passe par `pic` comme le reste
> du document. Les anciens SVG restent dans `tty/` comme archive.