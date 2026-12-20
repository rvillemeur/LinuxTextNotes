# Chapitre 9 — Codes de contrôle et interfaces texte

> Brouillon de rédaction. Ce fichier est la source de travail du chapitre ;
> la conversion vers `index.mom` (groff `-mom`) viendra ensuite.

Jusqu'ici, le terminal empilait des lignes. Ce chapitre montre comment on
*place* le texte au lieu de l'empiler, ce que cela permet, c'est-à-dire les
interfaces en mode texte, puis étudie le premier et le plus durable de ces
programmes : `vi`.

---

## 9.1 Les codes de contrôle : placer le texte

Reprenons le partage décrit à la section *Le télétype et l'origine du
terminal* : le noyau gère la ligne, l'écran est l'affaire de l'application.
L'application n'a donc qu'un canal, le flux d'octets de sortie, pour tout
transmettre : le contenu *et* sa mise en place.

Dans ce flux unique, certains octets ne sont pas du texte mais des **ordres**.
Il n'y a ni canal de contrôle séparé, ni protocole annexe, ni négociation :
les ordres sont simplement reconnaissables dans le flux.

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
introduite par `CSI` (*Control Sequence Introducer*), qui s'écrit `ESC [` :

```
ESC  [  n ; m  lettre
 │   │    │      └── l'octet final : l'ACTION
 │   │    └───────── les paramètres, séparés par « ; »
 │   └────────────── CSI
 └────────────────── l'introducteur, octet 0x1B
```

Toutes les séquences ont ce squelette ; seuls changent la lettre finale et les
paramètres.

![La symétrie des séquences d'échappement : entrée et sortie](assets/symetrie-sequences.png)

En pratique, on écrit `ESC` avec `\e` dans `printf` (ou `\033`, ou `\x1b`) :

```bash
printf '\e[31mTexte en rouge\e[0m\n'   # couleur, puis retour à la normale
printf '\e[5;10H'                      # curseur ligne 5, colonne 10
printf '\e[2K'                         # effacer la ligne courante
printf '\e[2J\e[H'                     # effacer l'écran, curseur en haut
```

La dernière ligne est presque ce que fait `clear`. Presque, parce que `clear`
ne choisit pas ses séquences : il les lit dans la fiche terminfo du terminal
courant. Sur un `xterm-256color` d'aujourd'hui, il envoie `\e[H\e[2J\e[3J` :
le curseur en haut d'abord, puis l'effacement de l'écran, puis `\e[3J`, qui
vide aussi l'historique de défilement. Sur la fiche `vt100`, il se réduit à
`\e[H\e[J`, car ce terminal n'avait pas d'historique à vider.

> **Note.** La touche `Échap` et la combinaison `Ctrl-[` envoient le même
> octet, `0x1B`. La norme ASCII place les 32 codes de contrôle en face des
> lettres et de quelques signes, mais elle ne dit rien du clavier. Ce sont
> les terminaux, depuis le Teletype, qui ont fait de `Ctrl` une touche qui
> ne garde que les cinq bits de poids faible du caractère. `C` vaut 67
> (`0x43`) ; avec `Ctrl`, il reste 3, le code ETX, que la discipline de
> ligne traduit en `SIGINT`. De même, `Ctrl-D` donne 4, `Ctrl-Z` 26, et `[`
> (`0x5B`) donne `0x1B`. Les émulateurs actuels reproduisent ce
> comportement, et la conséquence se voit encore : `Ctrl-I` et `Tab`,
> `Ctrl-M` et `Entrée`, `Ctrl-[` et `Échap` envoient le même octet, et le
> programme qui le lit ne peut pas savoir quelle touche a été frappée. Des
> extensions récentes, `modifyOtherKeys` de xterm et le protocole clavier
> de kitty, codent ces combinaisons en séquences d'échappement distinctes,
> quand le programme le demande au terminal.

### Le répertoire utile

Les séquences se comptent par centaines ; celles qu'on rencontre réellement
tiennent dans les quatre tableaux qui suivent.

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
sortant. L'invite réapparaît exactement comme on l'avait laissée.

Au-delà de `CSI`, deux autres familles sont utiles à connaître. `OSC` (`ESC
]`) porte les chaînes système : titre de fenêtre, palette, hyperliens,
presse-papiers. `DCS` (`ESC P`) porte les charges utiles longues, dont les
graphismes Sixel.

```bash
printf '\e]0;mon titre\a'              # titre de la fenêtre (OSC 0)
printf '\e]8;;https://exemple.org\e\\cliquez\e]8;;\e\\\n'   # hyperlien
```

### L'automate : il n'existe aucune sortie « erreur »

Comment un terminal fait-il le tri entre texte et commandes dans ce flux
unique ? Il fait tourner une machine à états : l'automate que Paul Williams a
dégagé des terminaux DEC, et que presque tous les émulateurs modernes
implémentent.

![L'automate d'analyse du terminal : aucune sortie « erreur »](assets/automate-terminal.png)

Les états sont peu nombreux : **Sol** (*ground*, l'état de repos),
**Échappement** (on a vu `ESC`), **CSI entrée**, **CSI paramètres**, **CSI
intermédiaires**, **CSI ignore**, **Chaîne** (pour `OSC` et `DCS`). Et les
dispositions ne sont que trois : **imprimer**, **exécuter**, **collecter**.

Chaque octet provoque une transition **définie**, et aucune transition ne mène
à une erreur :

- au Sol, un octet `20`–`7E` est imprimé, un octet `00`–`1F` est exécuté ;
- dans une séquence, un octet final `40`–`7E` exécute la commande (ou la
  **laisse tomber** si elle est inconnue), et tout retombe au Sol ;
- une séquence malformée est **abandonnée sans effet**, et retombe au Sol ;
- `ESC` (`1B`) depuis n'importe quel état recommence une séquence ;
- `CAN` (`18`) et `SUB` (`1A`) annulent la séquence en cours et ramènent au
  Sol ;
- en UTF-8, un octet invalide est remplacé par le caractère de remplacement
  U+FFFD.

Ce choix est nécessaire. Un récepteur qui planterait à la première surprise ne
survivrait pas sur une interface publique, où l'émetteur n'est ni connu ni
versionné : les émulateurs doivent interpréter des flux produits par n'importe
quel programme écrit depuis près de cinquante ans, et réciproquement.

C'est aussi pourquoi un `cat` sur un fichier binaire dérègle l'affichage sans
jamais faire tomber le terminal : les octets ont été interprétés comme des
ordres, parfois absurdes, mais chacun avait une transition.

### La symétrie : une grammaire, deux sens

La même grammaire sert dans l'autre sens. Les touches spéciales (flèches,
fonctions, `Suppr`) n'ont pas d'octet ASCII. Le terminal les encode donc en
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
les rapports deviennent des séquences. La paire suivante le montre bien :

```
ESC [ 6 ; 10 H     ordre   : place le curseur en (6,10)
ESC [ 6 ; 10 R     constat : le curseur EST en (6,10)
```

Même syntaxe, mêmes paramètres ; seule la lettre finale change. Vers l'écran,
le registre est impératif (« fais ceci ») ; vers le programme, il est
constatif (« ceci vient d'arriver »).

D'où la possibilité du **sondage dans le flux** : l'application écrit une
question dans son flux de sortie, et lit la réponse dans son flux d'entrée,
comme si l'utilisateur l'avait tapée.

### Mesurer le terminal

C'est par ce sondage qu'un programme peut apprendre la taille réelle de
l'écran. La méthode la plus directe consiste à envoyer le curseur dans le coin
inférieur droit, où il s'arrêtera au bord, puis à demander sa position.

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

Deux méthodes plus courtes existent ; les trois échouent dans des cas
différents.

```bash
# 1. Par le noyau, qui tient rows et columns dans termios (POSIX, partout).
read -r LIGNES COLONNES < <(stty size)

# 2. Par bash lui-même (bash 4+). checkwinsize peuple LINES et COLUMNS
#    à chaque commande ; (:;:) sert de commande factice.
shopt -s checkwinsize; (:;:)
echo "$LINES x $COLUMNS"
```

Le sondage par curseur fonctionne même quand `termios` donne des valeurs
fausses : `rows` et `columns` ne sont que deux variables que personne ne
vérifie. `stty size` est portable et instantané. `checkwinsize` ne coûte rien,
mais il est propre à bash.

Reste à réagir aux changements. C'est le rôle de `SIGWINCH` :

```bash
taille() { read -r LIGNES COLONNES < <(stty size); }
trap taille WINCH
taille
```

Avec ces trois lignes, le programme suit le redimensionnement de la fenêtre.
La première partie avait présenté `trap` pour le nettoyage ; c'en est un autre
usage.

### Le catalogue des dialectes : `terminfo`

Tous les terminaux ne parlent pas exactement le même dialecte. Les émulateurs
modernes convergent largement vers xterm, mais leurs capacités diffèrent
encore : nombre de couleurs, séquences des touches de fonction, écran
alternatif disponible ou non.

La base **terminfo** est le catalogue de ces différences. Elle vit sous
`/usr/share/terminfo`, et la variable d'environnement `TERM` indique quelle
fiche s'applique au terminal courant.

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
le moyen de rester portable.

> **Note.** `$TERM` doit décrire le terminal **réel**. Une erreur sur ce point
> produit des défauts d'affichage classiques : une session `ssh` qui exporte
> `TERM=xterm-256color` vers une machine dont la base terminfo ne connaît pas
> cette entrée, ou un `tmux` qui annonce `screen` alors que l'émulateur
> extérieur fait bien mieux. Les symptômes sont des couleurs absentes, des
> touches de fonction inopérantes, des restes à l'écran.

La valeur `linux` de cette liste est un bon exemple de fiche décrivant un
émulateur contraint : seize couleurs, pas d'écran alternatif, un jeu de
séquences réduit à ce que le noyau implémente. Cette fiche perd son sens quand
la console passe à un émulateur en espace utilisateur, dont les capacités sont
bien plus larges. Sur une console qui s'affiche mal, le premier réflexe est de
vérifier `$TERM` et de le comparer à ce qu'indique `infocmp`.

Faut-il toujours passer par `tput` ? Pas nécessairement, et l'argument
contraire est intéressant. On peut s'en passer pour deux raisons : chaque
invocation de `tput` est un processus de plus, dont le coût se voit dans une
boucle de rafraîchissement, et `tput` ajoute une dépendance à ncurses, ce qui
annule l'intérêt d'écrire le programme en bash. Le guide d'écriture de TUI en
bash cité en fin de chapitre compte dix à quinze millisecondes par appel ;
mille appels mesurés pour ce livre ont donné 2,3 millisecondes chacun. L'ordre
de grandeur a baissé, mais l'argument tient toujours : trente appels par
image, c'est déjà 70 millisecondes, assez pour que l'affichage saccade. On émet alors directement les
séquences VT100 standard, en pariant que tous les terminaux les comprennent.

Les deux choix se défendent : `tput` pour un script qui doit tourner n'importe
où, les séquences en dur pour un programme dont la boucle d'affichage compte
et qui ne vise que des terminaux modernes.

---

## 9.2 Du code de contrôle à l'interface : le TUI

### Ce que les primitives permettent

Rassemblons ce qui précède. On sait placer le curseur n'importe où, effacer
une ligne ou l'écran, poser des couleurs et des attributs, masquer le curseur,
restreindre le défilement, passer sur un écran vierge et le rendre, couper
l'écho et l'édition pour lire les touches une par une, connaître la taille de
l'écran et suivre ses changements.

De quoi écrire une **interface en mode terminal**, ou **TUI**, à distinguer
d'une interface graphique.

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

Plusieurs éléments de ce squelette reviennent dans tous les programmes du genre.

D'abord, le `trap restaurer EXIT`. Un programme qui change le régime du
terminal **doit** le rendre, sur toutes les sorties, y compris les sorties en
erreur. C'est la règle d'idempotence du nettoyage vue à la section *Étape 8 : les
signaux et le nettoyage*, appliquée à une ressource qui n'appartient pas au
processus.

Ensuite, l'écran alternatif. L'application ne détruit jamais ce qui était
affiché : elle travaille à côté, et rend la place en partant.

Puis la boucle de lecture, `read -rsn1`, un caractère à la fois. En mode brut,
une flèche arrive en trois octets (`ESC`, `[`, `A`) : un programme sérieux
doit donc reconnaître les séquences en entrée, avec la même grammaire qu'en
sortie. On retrouve la symétrie des codes de contrôle, côté programme.

Enfin, le `trap … WINCH` recompose l'interface quand la fenêtre change de
taille.

### Les contraintes et ce qu'elles donnent

Une TUI est plus contrainte qu'une interface graphique. La grille de
caractères est son unité indivisible : pas de demi-colonne, pas de pixel. Les
attributs sont fixes : un texte en gras reste un texte en gras, sans qu'on
puisse redéfinir son apparence comme avec une feuille de style. Les codes du
terminal sont l'équivalent, plus de dix ans plus tôt, des balises HTML, à ceci près
qu'il n'existe pas de CSS pour les reprendre.

En échange, elle s'affiche sur n'importe quel terminal compatible, local,
série ou distant, sans portage ; elle se contente de quelques kilo-octets de
trafic et de presque aucune mémoire ; et, à travers `tmux`, elle survit à la
déconnexion de celui qui la regarde.

L'accessibilité mérite une remarque à part, car elle ne joue pas dans le même
sens pour la ligne de commande et pour les interfaces plein écran. Une
commande qui écrit des lignes, l'une après l'autre, produit exactement ce
qu'un lecteur d'écran ou une plage braille savent restituer : du texte, dans
l'ordre où il arrive, sans image à décrire ni bouton à nommer. Pour une
personne aveugle, un terminal et un shell restent l'une des interfaces les
plus utilisables d'un ordinateur. Une TUI, en revanche, redessine des cases
dispersées sur la grille : le lecteur d'écran voit changer des caractères à
divers endroits sans savoir lequel compte. Un agent logiciel qui lit la
sortie d'une commande est dans la même situation : il comprend des lignes,
beaucoup moins une grille redessinée par morceaux. Les programmes qui offrent
un mode ligne à ligne, ou une sortie sans mise en page quand on la demande,
restent utilisables dans tous ces cas.

Historiquement, les fenêtres des applications textuelles étaient dessinées
avec les glyphes de la table *Box Drawing* d'Unicode (`─ │ ┌ ┐ └ ┘ ├ ┤`) ou,
avant Unicode, avec le jeu semi-graphique DEC qu'on activait par `ESC ( 0`.
Les terminaux récents vont bien au-delà : polices à ligatures, jeux de glyphes
techniques comme *Caskaydia*, émojis en couleur, et accélération matérielle
pour le rendu du texte. Le cadre s'est considérablement élargi sans changer de
nature.

La grille garde pourtant une limite de structure : elle suppose qu'un
caractère occupe une case, ou deux pour les idéogrammes et les émojis. Cette
hypothèse convient à l'alphabet latin, mais pas aux écritures dites complexes,
comme le devanagari, l'arabe, le bengali ou le thaï, où la forme et la
position d'un signe dépendent de ses voisins. En devanagari, une voyelle
s'écrit avant la consonne qu'elle suit dans le texte, et deux consonnes
peuvent fusionner en une seule ligature ; en arabe, une lettre change de forme
selon sa place dans le mot. Le programme calcule la largeur de chaque
caractère avec `wcwidth`, l'émulateur dessine de son côté, et les deux ne
s'entendent plus sur la position du curseur.

Si l'on essaie de taper de l'hindoustani dans la plupart des émulateurs
actuels, Ptyxis, Konsole, Ghostty, le terminal de VS Code et ceux de macOS
déforment le texte, perdent le curseur ou laissent des caractères qu'on ne
peut plus effacer ; seul ConEmu, sous Windows, donne un résultat à peu près
correct. Le
« mode 2027 », proposé par l'auteur du terminal Contour, permet à un programme
de demander au terminal un découpage correct en graphèmes, mais seuls Ghostty,
Contour et Foot le reconnaissent, et il ne suffit pas pour le devanagari.
Emacs, qui dessine lui-même son texte au lieu de le confier à une grille de
terminal, affiche ces écritures correctement, y compris dans son terminal
intégré (voir l'annexe *Emacs, un environnement texte à part*).

### Le prompt, TUI minimal

La plus petite interface en mode terminal est l'invite du shell. La première
partie a montré comment la composer avec `PS1` ; avec les séquences SGR, elle
devient un afficheur d'état : couleur selon le code de retour de la commande
précédente, branche Git courante, heure, répertoire tronqué.

C'est un bon exercice, qui montre qu'on passe de la ligne de commande à
l'interface texte progressivement, sans rupture.

### Le paysage logiciel

Le multiplexeur de terminaux est l'outil de base de ce domaine. `tmux`
(licence BSD) et `screen` (projet GNU) affichent plusieurs environnements
shell dans une seule fenêtre, côte à côte : un éditeur, une exécution, une
surveillance. La section *`tmux` : des pseudo-terminaux qui survivent à la
déconnexion* explique comment
ils fonctionnent, et pourquoi la session survit à la déconnexion. Leur
vocabulaire (*session*, *window*, *pane*) et leurs raccourcis sont un sujet en
soi.

Les bibliothèques ont suivi la même trajectoire. `ncurses`, l'historique,
abstrait terminfo et gère le rafraîchissement différentiel. Les alternatives
récentes raisonnent en termes de boîtes et de disposition, comme les
bibliothèques graphiques : `textual` en Python en est l'exemple le plus
abouti, avec un rendu qui se rapproche réellement d'une interface complète.

Quant aux applications, elles couvrent à peu près tous les usages : `weechat`
pour l'IRC, `mutt` pour le courriel, `htop` pour les processus, `ncdu` pour
l'espace disque, `lazygit` pour Git. Les listes communautaires, comme
*awesome-tuis*, en recensent des centaines. Il existe même des tentatives
d'environnement de bureau complet en mode texte, comme `twin`, qui tient plus
de la démonstration que de l'outil quotidien.

Ces outils sont aussi pilotables par programme : `tmux` a une bibliothèque
Python (`libtmux`), `vim` s'utilise en client-serveur, `textual` compose des
interfaces. On peut donc assembler des outils sur mesure à partir de briques
existantes, comme dans la première partie, mais à l'écran plutôt qu'à la ligne
de commande.

---

## 9.3 Étude de cas : `vi`

### Pourquoi `vi`

`vi` est d'abord la première TUI largement diffusée, et son nom le dit : `vi`
signifie *visual*, parce que c'est l'**interface visuelle** d'un éditeur de
lignes antérieur, `ex`. La lignée est `ed` → `ex` → `vi` : un éditeur
travaillant une ligne à la fois sur du papier, puis un éditeur de lignes
étendu, puis la version qui exploite enfin l'écran. Chaque couche est encore
là, et `vi` est le seul programme courant où l'on peut observer les trois.

C'est ensuite un programme **façonné par les contraintes de ce chapitre**. Il
a été conçu avec, pour référence, le clavier du terminal ADM-3A. Sur ce
clavier, les touches `h`, `j`, `k` et `l` portent les flèches imprimées ; la
touche `Échap` est là où se trouve aujourd'hui la tabulation ; le tilde `~`
partage sa touche avec `Home`, ce qui explique le `~` qui désigne le
répertoire personnel dans le shell. Le choix des touches de `vi` correspond à
l'ergonomie d'un clavier qui n'existe plus.

![Le clavier de l'ADM-3A, d'après le schéma de Wikimedia Commons : en gris, les touches qui ont fixé celles de `vi`](assets/clavier-adm3a.png)

C'est enfin un programme fait pour une liaison lente. Bill Joy a raconté avoir
écrit l'essentiel de `vi` sur une liaison à 300 bauds, soit une trentaine de
caractères par seconde : redessiner un écran de 24 lignes de 80 colonnes
prenait plus d'une minute. L'éditeur devait donc mettre à jour le moins
d'écran possible, et une commande tenir en très peu de frappes. D'où une règle de conception qui est
restée : limiter le nombre de touches pour atteindre son but, limiter les
mouvements des doigts, et s'appuyer sur des moyens mnémotechniques
anglophones (`d` pour *delete*, `y` pour *yank*, `c` pour *change*, `w` pour
*word*).

### Les modes

`vi` est **modal**. En mode normal, les touches sont des commandes ; en mode
insertion, elles produisent du texte. `h` déplace le curseur d'un caractère à
gauche en mode normal, et insère la lettre « h » en mode insertion.

Les modes déroutent tous les débutants, mais ce sont eux qui rendent le reste
possible. Un éditeur non modal doit réserver des combinaisons avec `Ctrl` ou
`Alt` pour ses commandes, et il n'y en a pas assez. Un éditeur modal a **tout
l'alphabet** disponible, deux fois, en minuscules et en capitales.

Les modes de `vi` historique sont trois : normal, insertion, et le mode `ex`
(la ligne de commande, introduite par `:`). Vim en ajoute (visuel, visuel par
blocs, remplacement, terminal), mais les trois premiers suffisent à tout.

### Une grammaire de commandes

La différence entre connaître `vi` et savoir s'en servir tient à une idée,
bien formulée dans un message célèbre de StackOverflow intitulé « Votre
problème avec Vim, c'est que vous ne comprenez pas vi » :

> Tout l'esprit de `vi` est là : on y parle une langue.

Les commandes forment une grammaire à combiner, plutôt qu'une liste à
mémoriser. Elle a des verbes, des sujets, des objets, des adjectifs.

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
vingt-six marques, locales au fichier ; `vim` y ajoute vingt-six marques en
capitales, valables d'un fichier à l'autre.

Les **adjectifs** sont les comptes. `3J` joint trois lignes, la ligne courante et les deux suivantes ;
`d5}` supprime d'ici à la fin du cinquième paragraphe.

Le modèle général de la commande est donc :

```
[registre] [compte] VERBE [compte] SUJET
```

Le doublement d'un verbe signifie « sur la ligne entière » : `dd` supprime la
ligne, `yy` la copie, `cc` la change. `yy` est un synonyme commode de `y_`.

Une fois cette grammaire comprise, on apprend des mots, et les combinaisons
viennent seules. Bash fonctionne de la même façon avec les commandes : un
petit vocabulaire, une règle de composition, et une expressivité qui dépasse
la somme des parties.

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
| `zt` / `zz` / `zb` | idem dans `vim`, sans déplacer le curseur dans sa colonne |

`Ctrl-L` vient des liaisons bruitées : un caractère perdu désynchronisait
l'écran, et il fallait tout redemander. La commande a survécu à cette raison,
et reste utile le jour où un programme d'arrière-plan écrit par-dessus
l'écran.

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

L'**adresse** est une ligne ou un intervalle de lignes, et toutes les
commandes l'acceptent :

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
| `:s/motif/remplacement/cgp` | substituer : `c` confirmer, `g` global, `p` afficher |
| `:&` / `:~` | répéter la substitution |
| `:d` / `:m` / `:co` ou `:t` / `:j` | supprimer / déplacer / copier / joindre des lignes |
| `:g/motif/cmd` | appliquer `cmd` à **toutes** les lignes correspondant au motif |
| `:v/motif/cmd` | appliquer `cmd` à toutes les lignes **ne** correspondant **pas** |
| `:set option` | régler une option |
| `:map` / `:ab` | définir un raccourci / une abréviation |
| `:so fichier` | évaluer les commandes `ex` contenues dans un fichier |
| `:!commande` | exécuter une commande du système |
| `:n` / `:args` / `:e fichier` | tampon suivant / liste / ouvrir |

Les deux commandes les plus utiles sont `:g` et `:v`. Elles appliquent une
commande à toutes les lignes qui satisfont (ou ne satisfont pas) une
expression régulière. Le `v` vient de *conVerse*.

```vim
:%s/foo/bar/g           " la substitution globale classique
:.,$v/bar/d             " d'ici à la fin, supprimer les lignes SANS « bar »
:%g/foo/m$              " déplacer toutes les lignes contenant « foo » à la fin
:%g/^ /-1j              " joindre chaque ligne commençant par un blanc à la précédente
:%g/foo/s/bar/zzz/g     " sur les lignes contenant « foo », remplacer bar par zzz
```

La dernière montre l'intérêt de séparer la **sélection** de la
**transformation** : on évite les expressions régulières à captures et à
rétro-références, qui ne fonctionnent qu'à moitié. C'est la logique d'un
pipeline : un outil sélectionne, un autre transforme.

> **Note.** `grep` doit son nom à l'une de ces commandes, `:g/re/p` (voir la
> section *Garder ou jeter des lignes : `grep`*). De même, `sed` est l'éditeur
> `ed` transformé en filtre de flux. Les outils de la deuxième partie sortent, littéralement, de
> cet éditeur.

### L'éditeur dans le pipeline

C'est ce qui justifie la place de `vi` dans ce livre : l'éditeur fonctionne
comme un **nœud dans le pipeline**.

La forme générale est :

```
:intervalle ! commande
```

Elle fait passer les lignes de l'intervalle à travers la commande, quelle
qu'elle soit, pipeline compris, et les remplace par sa sortie.

```vim
:%!sort                        " trier tout le fichier
:%!fmt                         " reformater les paragraphes
:%!sort | uniq -c | sort -n    " fréquence des lignes, triée
:'a,'b!column -t               " aligner en colonnes la zone entre deux marques
:r !ls -l | grep bin           " insérer le résultat d'un pipeline
:r !date                       " insérer la date
```

Tout ce que la deuxième partie a présenté (`sort`, `uniq`, `fmt`, `awk`,
`sed`, `column`, `jq`) devient une commande d'édition disponible depuis `vi`,
sans qu'aucune ligne de code n'ait été écrite pour cela dans l'éditeur. La
convention « lire sur l'entrée standard, écrire sur la sortie standard »
suffit.

On retrouve la propriété décrite dans la première partie : les possibilités
viennent de la **composition** plus que de la taille du programme. Bash
dispose des outils installés, `vi` des filtres disponibles, et dans les deux
cas la liste s'allonge sans que le programme change.

### Forces et limites

Une étude de cas doit aussi dire ce que `vi` ne fait pas.

Ce qu'il fait remarquablement bien : une grammaire d'édition dense et
composable, une personnalisation profonde par programmation (dans `vim`), et une interface
claire, entièrement centrée sur le texte.

Ce qu'il ne fait pas : il ne traite pas les images, et il n'offre aucune
personnalisation graphique au-delà du choix de la police et des couleurs, car
la grille de caractères est une limite dure. Et le langage de configuration
de `vim`, le `vimscript`, est réputé obscur, y compris auprès de ceux qui
l'écrivent.

Ces limites sont la contrepartie de ce qui précède : un éditeur qui
raisonnerait en pixels ne pourrait pas se contenter de vingt-six commandes à
une lettre, ni tourner inchangé sur une liaison série.

---

## 9.4 Ce que le terminal nous apprend

La séparation des responsabilités tient toujours. Le noyau s'occupe de
la ligne, l'application s'occupe de l'écran. Cette séparation, décidée parce
que les téléimprimeurs du marché étaient incompatibles, a produit une architecture où
la discipline de ligne, les sessions et les signaux sont communs à toutes les
applications, et où l'affichage reste libre. Un éditeur plein écran n'a jamais
eu à réimplémenter le contrôle des tâches, et le noyau n'a jamais eu à savoir
ce qu'est une fenêtre.

Le passage des consoles en espace utilisateur le montre encore : on remplace l'émulateur
de terminal du noyau par un programme ordinaire, et rien au-dessus ne bouge,
ni `termios`, ni la discipline de ligne, ni les sessions, ni les signaux.
L'émulation pouvait sortir du noyau sans que les couches supérieures s'en
aperçoivent.

La grammaire des séquences d'échappement est minimale : `ESC`, un crochet,
des nombres, une lettre. Cet alphabet commande l'affichage *et* décrit
l'entrée, dans les deux sens, depuis près de cinquante ans, sans négociation de
version ni catalogue d'interfaces. C'est la même économie que celle des flux
d'octets de la première partie, et c'est pourquoi on peut encore écrire une
interface complète en bash, avec `printf` pour seul moteur graphique.

L'automate du terminal, enfin, n'a aucune sortie « erreur » : l'inconnu est
ignoré, le malformé abandonné, l'octet invalide remplacé. Une interface
publique et sans version, dont l'émetteur peut être un programme de 1979 ou de
l'an prochain, ne peut pas fonctionner autrement.

Ces qualités ont une contrepartie : la grille conçue pour l'alphabet latin n'a
jamais su afficher les écritures complexes, et la compatibilité qui assure sa
durée empêche de la changer.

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

**La console en espace utilisateur.** Le projet `kmscon`,
<https://github.com/dvdhrm/kmscon>, avec `libtsm`, son automate d'émulation
VT100 à VT520, extrait en bibliothèque séparée.

**La pseudo-console de Windows.** L'article qui l'a présentée, « Windows
Command-Line: Introducing the Windows Pseudo Console (ConPTY) », sur le blog
*Windows Command Line* de Microsoft (août 2018), et la série d'articles qui le
précède sur l'histoire de la console Windows.

**Séquences d'échappement.** La norme ECMA-48, 5ᵉ édition, pour le cadre
normatif. Les manuels DEC VT100, VT220 et VT510 pour l'héritage, consultables
sur <https://vt100.net/>. Et surtout « XTerm Control Sequences » de Thomas
Dickey, <https://invisible-island.net/xterm/ctlseqs/ctlseqs.html>, qui décrit
l'état réel d'un émulateur moderne. L'automate d'analyse est décrit par Paul
Williams sur <https://vt100.net/emu/dec_ansi_parser>.

**Écrire une TUI.** Dylan Araps, « Writing a TUI in BASH »,
<https://github.com/dylanaraps/writing-a-tui-in-bash>. Pour les bibliothèques,
`ncurses` et sa documentation, et `textual` (<https://textual.textualize.io/>)
pour l'approche moderne. La liste *awesome-tuis*
(<https://github.com/rothgar/awesome-tuis>) recense les applications.

**Les écritures complexes.** Ankur Sethi, « I can't type Hindustani into my
terminal emulator, and that makes me very sad »,
<https://ankursethi.com/blog/terminal-emulators-complex-scripts/>
(décembre 2026), avec des captures de la plupart des émulateurs actuels.

**`vi` et `ex`.** « Your problem with Vim is that you don't grok vi », sur
StackOverflow, une très bonne présentation de la grammaire de `vi`. <https://vimregex.com/> pour les expressions régulières de `vi`. Et,
pour le clavier qui a tout décidé, les pages de Xah Lee sur le terminal
ADM-3A : <http://xahlee.info/kbd/history_of_vi_keys.html>.

---

> **Note de production.** Les trois illustrations de ce chapitre sont dessinées
> en `pic` dans `chapitres/03-terminal/assets/` : `symetrie-sequences.pic`,
> `automate-terminal.pic` et `clavier-adm3a.pic`, avec un aperçu `.png` pour
> le brouillon Markdown. Au passage en `.mom`, elles s'insèrent avec `.so` et
> passent par `pic` comme le reste du document. Les anciens SVG restent dans
> `tty/` comme archive. Le clavier est redessiné d'après le schéma
> `KB_Terminal_ADM3A.svg` de Wikimedia Commons, dont la licence est à
> vérifier et à créditer avant publication.
>
> Un piège pour la conversion : la table des déplacements de `vi` porte la
> commande `n\|`, où l'antislash n'est que l'échappement Markdown du tube
> dans une cellule de tableau. La commande `vi` s'écrit `n|`. L'antislash est
> à retirer en passant au `.mom`, où le tube ne gêne pas.
>
> À vérifier avant publication : les années de première publication des
> émulateurs cités dans l'ouverture de la partie : Alacritty, kitty, WezTerm,
> foot, Ghostty. Elles proviennent de sources secondaires et doivent être
> confirmées sur l'historique de chaque projet, car l'argument tient à leur
> concentration dans la dernière décennie.
