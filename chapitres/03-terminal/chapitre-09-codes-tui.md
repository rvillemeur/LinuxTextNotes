# Chapitre 9 — Codes de contrôle et interfaces texte

> Brouillon de rédaction. Ce fichier est la source de travail du chapitre ;
> la conversion vers `index.mom` (groff `-mom`) viendra ensuite.

Jusqu'ici le terminal empilait des lignes. Ce chapitre montre comment on
*place* le texte au lieu de l'empiler, ce que cela ouvre — les interfaces en
mode texte — et étudie le premier et le plus durable de ces programmes :
`vi`.

---

## 9.1 Les codes de contrôle : placer le texte

Reprenons la frontière tracée à la section *Le télétype, ou pourquoi tout cela
a cette forme*. Le noyau gère la ligne ; l'écran est l'affaire de
l'application. Il ne reste donc qu'un canal — le flux d'octets de sortie —
pour tout dire : le contenu *et* la mise en place.

La solution est d'une économie remarquable. Dans ce flux unique, certains
octets ne sont pas du texte mais des **ordres**. Il n'y a pas de canal de
contrôle séparé, pas de protocole annexe, pas de négociation. Un seul flux,
dans lequel les ordres sont reconnaissables.

### Les caractères de contrôle C0

Les trente-deux premiers octets d'ASCII, de `00` à `1F`, ne représentent pas
de glyphes. Ils sont exécutés immédiatement, sans former de séquence. `DEL`
(`7F`) est un caractère de contrôle de plus, mais il est rangé à l'autre bout
de la table. Les plus utiles :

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
les paramètres. C'est une grammaire minimale, et c'est justement ce qui lui
donne sa portée.

![La symétrie des séquences d'échappement : entrée et sortie](tty/symetrie-sequences.svg)

En pratique, on écrit `ESC` avec `\e` dans `printf` (ou `\033`, ou `\x1b`) :

```bash
printf '\e[31mTexte en rouge\e[0m\n'   # couleur, puis retour à la normale
printf '\e[5;10H'                      # curseur ligne 5, colonne 10
printf '\e[2K'                         # effacer la ligne courante
printf '\e[2J\e[H'                     # effacer l'écran, curseur en haut
```

La dernière ligne est presque ce que fait `clear`. Presque, parce que `clear`
ne choisit pas ses séquences : il les lit dans la fiche terminfo du terminal
courant. Sur un `xterm-256color` d'aujourd'hui, il envoie `\e[H\e[2J\e[3J` —
curseur en haut d'abord, puis effacement de l'écran, puis `\e[3J` qui vide
aussi l'historique de défilement. Sur la fiche `vt100`, il se réduit à
`\e[H\e[J`, car ce terminal n'avait pas d'historique à vider.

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

**Changer de mode.** `CSI Pm h` active, `CSI Pm l` désactive ; les modes
privés DEC et xterm portent un `?`. Ce sont eux que les applications plein
écran utilisent :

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
#!/usr/bin/env bash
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

Ce script est un condensé de la première partie et de ce chapitre : une
expansion de paramètre, un `read` en mode brut, une invite écrite sur la
sortie d'erreur, et une séquence de contrôle qui sert d'ordre *et* de
question.

Il réclame bash, et la ligne `#!` le dit. Les options `-s` et `-d` de `read`
ne sont pas dans POSIX, pas plus que la notation `$'…'`. Sous `dash`, qui est
le `/bin/sh` de Debian et d'Ubuntu, le script s'arrête à la première ligne
utile sur `read: Illegal option -s`.

Il réclame aussi un vrai terminal en face. Si l'entrée standard est un
fichier ou un tube, personne ne répond au `CSI 6 n`, et le `read` attend sans
fin. En production, on borne l'attente : `read -t 1` rend un code non nul au
bout d'une seconde, et le script peut alors se rabattre sur `stty size` ou
sur `$LINES` et `$COLUMNS`.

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

Trois lignes, et le programme suit le redimensionnement de la fenêtre. La
première partie avait introduit `trap` pour le nettoyage ; voici son autre
usage.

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
l'écarte pour deux raisons : chaque invocation de `tput` est un processus de
plus, dont le coût se voit dans une boucle de rafraîchissement, et `tput`
ajoute une dépendance à ncurses — ce qui annule l'intérêt d'écrire le
programme en bash. Le chiffre qu'il cite, dix à quinze millisecondes par
appel, date de son article ; mille appels mesurés pour ce livre ont donné
2,3 millisecondes chacun. L'ordre de grandeur a baissé, l'argument tient
toujours : trente appels par image, c'est déjà un dixième de seconde. Son
choix est d'émettre directement les séquences VT100 standard, en pariant
qu'elles sont universellement comprises.

Les deux positions se défendent. `tput` pour un script qui doit tourner
n'importe où, les séquences en dur pour un programme dont la boucle
d'affichage compte et qui ne vise que des terminaux modernes.

---

## 9.2 Du code de contrôle à l'interface : le TUI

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
erreur. C'est la règle d'idempotence du nettoyage vue à la section *Étape 8 —
Signaux et nettoyage*, appliquée à une ressource qui n'appartient pas au
processus.

Ensuite, l'écran alternatif. L'application ne détruit jamais ce qui était
affiché : elle travaille à côté, et rend la place en partant.

Puis la boucle de lecture, `read -rsn1`, un caractère à la fois. En mode brut,
une flèche arrive en trois octets (`ESC`, `[`, `A`) : un programme sérieux
doit donc reconnaître les séquences en entrée, avec la même grammaire qu'en
sortie. C'est la symétrie des codes de contrôle, vécue depuis le code.

Enfin le `trap … WINCH`, qui rend l'interface responsive au sens strict : elle
se recompose quand la fenêtre change de taille.

### Les contraintes et ce qu'elles donnent

Une TUI est plus contrainte qu'une interface graphique. La grille de
caractères est son unité indivisible : pas de demi-colonne, pas de pixel. Les
attributs sont fixes — un texte en gras reste un texte en gras, on ne peut pas
redéfinir son apparence comme on le ferait avec une feuille de style. Les
codes du terminal sont l'équivalent, douze ans plus tôt, des balises HTML, à
ceci près qu'il n'existe pas de CSS pour les reprendre.

En échange, trois propriétés que peu d'interfaces graphiques peuvent
revendiquer :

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

La plus petite interface en mode terminal est l'invite du shell. La première
partie a montré comment la composer avec `PS1` ; avec les séquences SGR, elle
devient un afficheur d'état : couleur selon le code de retour de la commande
précédente, branche Git courante, heure, répertoire tronqué.

C'est un bon exercice, et le rappel utile que la frontière entre « ligne de
commande » et « interface texte » est une pente continue, non une marche.

### Le paysage logiciel

Le multiplexeur de terminaux est l'outil de base de ce monde : `tmux` (licence
BSD) et `screen` (projet GNU) permettent d'afficher plusieurs environnements
shell dans une seule fenêtre, côte à côte — un éditeur, une exécution, une
surveillance. On a vu à la section *Les trois familles de terminaux* comment
ils fonctionnent, et pourquoi la session
survit à la déconnexion. Leur vocabulaire — *session*, *window*, *pane* — et
leurs raccourcis sont un sujet en soi.

Les bibliothèques ont suivi la même trajectoire. `ncurses`, l'historique,
abstrait terminfo et gère le rafraîchissement différentiel. Les alternatives
récentes raisonnent en termes de boîtes et de disposition, comme les
bibliothèques graphiques : `textual` en Python en est l'exemple le plus
abouti, avec un rendu qui se rapproche réellement d'une interface complète.

Quant aux applications, elles couvrent à peu près tous les usages : `weechat`
pour l'IRC, `mutt` pour le courriel, `htop` pour les processus, `ncdu` pour
l'espace disque, `lazygit` pour Git. Les listes communautaires —
*awesome-tuis* — en recensent des centaines. Et il existe même des tentatives
d'environnement de bureau complet en mode texte, comme `twin` : plus
démonstration que outil quotidien, mais la démonstration est éloquente.

Un dernier point, qui justifie le sujet dans ce livre. Ces outils sont
pilotables par programme. `tmux` a une bibliothèque Python (`libtmux`), `vim`
s'utilise en client-serveur, `textual` compose des interfaces. On peut donc
assembler des outils sur mesure à partir de briques existantes — ce qui est
exactement le propos de la première partie, transposé de la ligne de commande
à
l'écran.

---

## 9.3 Première étude de cas : `vi`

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

C'est enfin un programme fait pour une liaison lente. Bill Joy a raconté
avoir écrit l'essentiel de `vi` sur une liaison à 300 bauds, soit une
trentaine de caractères par seconde — plus lent qu'un dactylographe rapide.
Une commande devait donc tenir en très peu de frappes. D'où une règle de
conception qui est restée : limiter le nombre de touches pour atteindre son
but, limiter les mouvements des doigts, et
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
dans le registre *a* ; `"ap` la recolle. Il y a vingt-six registres nommés, et
cinquante-deux marques : les minuscules sont locales au fichier, les capitales
valent d'un fichier à l'autre.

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
| `n\|` | caractère `n` de la ligne |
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
| `z<CR>` / `z.` / `z-` | amener la ligne courante en haut / au milieu / en bas |
| `zt` / `zz` / `zb` | idem, mais sans déplacer le curseur dans sa colonne |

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
> filtre de flux. Les outils de la deuxième partie sortent, littéralement, de
> cet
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

Tout ce que la deuxième partie a présenté — `sort`, `uniq`, `fmt`, `awk`,
`sed`,
`column`, `jq` — devient une commande d'édition disponible depuis `vi`, sans
qu'aucune ligne de code n'ait été écrite pour cela dans l'éditeur. La
convention « lire sur l'entrée standard, écrire sur la sortie standard »
suffit.

C'est la même propriété que dans la première partie, exprimée autrement : la
richesse ne vient pas de la taille du programme, elle vient de la
**composition**. Bash n'est riche que des outils installés ; `vi` n'est riche
que des filtres disponibles. Et dans les deux cas, la liste s'allonge sans que
le programme change.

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

## 9.4 Ce que le terminal nous apprend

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

**Une grammaire minimale a plus de portée qu'un protocole riche.** `ESC`, un
crochet, des nombres, une lettre : cet alphabet minimal commande l'affichage
*et* décrit l'entrée, dans les deux sens, depuis près de cinquante ans. Ni
l'émetteur ni le récepteur n'ont eu besoin d'une convention préalable, d'une
négociation de version, ou d'un catalogue d'interfaces. Chacun produit et
consomme le même texte minimal. C'est la même économie que les flux d'octets
de la première partie — et c'est la raison pour laquelle on peut encore écrire
une interface complète en bash, avec `printf` pour seul moteur graphique.

**La robustesse est le prix d'entrée dans le commun.** L'automate du terminal
n'a aucune sortie « erreur ». L'inconnu est ignoré, le malformé abandonné,
l'octet invalide remplacé. Ce n'est pas de la négligence : c'est ce qu'exige
une interface publique, sans version et sans contrat, où l'émetteur peut être
un programme de 1979 ou de l'an prochain. Les systèmes qui refusent la
surprise ne durent pas sur de telles interfaces.

Les trois constats disent la même chose sous trois angles. L'environnement
texte sous Linux n'est pas riche parce que ses programmes sont puissants ; il
est riche parce que ses **interfaces sont minimales**, stables et partagées. Le
chapitre suivant regarde ce qu'il en reste dans Emacs, un éditeur qui fait
entrer ces outils dans un seul programme.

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

> **Note de production.** Les deux illustrations de ce chapitre sont au
> format SVG dans `chapitres/03-terminal/tty/` : `symetrie-sequences.svg` et
> `automate-terminal.svg`. Les quatre autres SVG du répertoire appartiennent
> au chapitre *Du télétype au pseudo-terminal*, et sa propre note de
> production les liste. Le format SVG n'est pas pris en charge par
> groff `-mom` : avant la compilation, il faudra les convertir en PDF dans
> `chapitres/03-terminal/assets/`, par exemple avec
> `rsvg-convert -f pdf -o assets/nom.pdf tty/nom.svg` ou
> `inkscape --export-type=pdf`, puis les référencer par la macro
> `.ILLUSTRATION`. La conversion a été vérifiée avec rsvg-convert 2.62.4.
> Une troisième illustration serait utile à la section
> *Première étude de cas : `vi`* : la disposition du clavier ADM-3A,
> disponible en PNG dans `parking_lot/vim/adm-3d-keyboard-layout.png`, à
> convertir en EPS avec `magick`.
>
> Un piège pour la conversion : la table des déplacements de `vi` porte la
> commande `n\|`, où l'antislash n'est que l'échappement Markdown du tube
> dans une cellule de tableau. La commande `vi` s'écrit `n|`. L'antislash est
> à retirer en passant au `.mom`, où le tube ne gêne pas.
>
> À vérifier avant publication : les années de première publication des
> émulateurs cités dans l'ouverture de la partie — Alacritty, kitty, WezTerm,
> foot, Ghostty. Elles proviennent de sources secondaires et doivent être
> confirmées sur l'historique de chaque projet, car l'argument tient à leur
> concentration dans la dernière décennie.
