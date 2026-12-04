# Relecture attentive des treize chapitres

Relevé établi le 4 décembre 2026, après lecture intégrale de l'avant-propos, des
treize chapitres, des ouvertures de partie et de la conclusion, et après
exécution dans le conteneur de rédaction de tous les exemples exécutables.
Les outils manquants ont été installés pour cela : groff complet avec `-Tpdf`,
`ip`, `ss`, `dig`, `nc`, `strace`, `lsof`, `ps`, `mlr`, `strings`, `file`,
`script`, `man`, `info`, Emacs 30.2 et magit 4.2.0.

**Relecture terminée. Les sept groupes, A à G, sont corrigés — 4 décembre
2026.**

Ordre de traitement retenu : **A**, puis **D**, **C**, **B**, **F**, **E**, et
**G** en dernier parce qu'il demande des arbitrages de l'auteur.

État : cocher au fur et à mesure.

---

## Préalable — « vieilles bêtes en fonte »

L'image est celle de Linus Åkesson, non une affirmation sur le métal.
*The TTY demystified* écrit : « the legacy from the old **cast-iron** beasts is
still lurking beneath the surface ». « fonte » traduit `cast-iron` exactement.
Le défaut est donc typographique et non factuel : le chapitre reprend sa
métaphore sans la marquer.

- [x] ch08 L.84 — guillemets et attribution à Åkesson
- [x] ch08 L.88 — « petit fouillis tortueux de cas particuliers » est son
      « a twisty little mess of special cases », allusion à Colossal Cave :
      même traitement

---

## A. Erreurs factuelles

- [x] **A1** ch08 L.22 — « un code à sept bits qui deviendra l'ASCII » à propos
      du Télex. C'est du Baudot/ITA2 **à cinq bits** ; l'ASCII à sept bits date
      de 1963.
- [x] **A2** ch09 L.27 — « Les trente-trois premiers octets » sous le titre
      *Les caractères de contrôle C0*. C0 est l'ensemble des **trente-deux**
      premiers octets (`00`–`1F`) ; `DEL` (`7F`) est un trente-troisième
      caractère de contrôle, mais il n'est pas parmi les premiers.
- [x] **A3** ch09 L.509 — « 110 bauds » pour l'ADM-3A. Le récit de Bill Joy
      donne **300 bauds** ; 110 bauds est le débit du Teletype ASR-33.
- [x] **A4** ch09 L.421 — « quarante ans plus tôt » entre les codes de terminal
      et les balises HTML. ANSI X3.64 est de 1979, HTML de 1991 : **douze** ans.
- [x] **A5** ch10 L.651 — « un `.ft B` au milieu d'une phrase rompt la ligne »
      est faux : `.ft` ne rompt pas, le paragraphe se remplit normalement
      (mesuré). Prendre `.sp`, `.ce` ou `.br` pour l'exemple.
- [x] **A6** ch10 L.614 — `\~` glosé « cadratin » et `\ ` « fine » : les deux
      sont faux. Mesuré à 10 pt sur `-Tps` : espace normale 2500u, `\~` 2500u
      (insécable, ajustable), `\ ` 2500u (insécable, non ajustable), `\^` 833u
      soit 1/12 de cadratin — la vraie espace fine —, `\|` 1/6 de cadratin.
      **La même erreur figure dans `CLAUDE.md`** : les deux doivent être
      corrigés ensemble. La typographie française demande `\|` ou `\^` avant
      `; : ! ? »`.
- [x] **A7** ch11 L.613 — « L'ordre canonique est donc : `soelim → preconv →
      refer → pic → tbl → eqn → groff` … C'est l'ordre que les options `-s -k
      -R -p -t -e` de groff appliquent ». Faux : `groff -V` donne
      `preconv | soelim | refer | pic | tbl | eqn`, et groff(1) précise que
      preconv passe avant tout autre préprocesseur. C'est exactement pourquoi
      le Makefile du projet appelle `soelim` lui-même.
- [x] **A8** ch11 L.619 — « une information qu'on retrouve dans `man groff` sous
      la forme d'une seule phrase ». Cette phrase n'existe pas, ni dans
      groff(1) ni dans le manuel info. Remplacer par la commande `groff -V`,
      qui, elle, montre la chaîne réelle.
- [x] **A9** ch11 L.505 — « `eqn` doit connaître le périphérique visé, sans quoi
      il se plaint ». Faux tel quel : `eqn fichier` seul est muet, code de
      retour 0. L'avertissement est émis par troff, au moyen d'un `.tm` qu'eqn
      injecte, et seulement en cas de désaccord entre les deux périphériques :
      `eqn f | groff -Tutf8` donne
      `warning: eqn should have been given a '-Tutf8' option`.
- [x] **A10** ch08 L.548 — « inventée pour les fenêtres graphiques en 1983 » à
      propos des pseudo-terminaux, qui sont venus aussi pour les connexions
      réseau. À nuancer.
- [x] **A11** ch01 L.366 — ssh et `~/.bashrc` : le mécanisme décrit est faux.
      bash teste `SSH_CLIENT` et `SSH2_CLIENT`, et seulement s'il a été compilé
      avec `SSH_SOURCE_BASHRC`.
- [x] **A12** ch03 L.302 — `[[ $(date) =~ ^ven\ ...\ 13 ]]` ne fonctionne dans
      aucune locale. Proposer `LC_ALL=C` avec `^Fri`, ou
      `[[ $(date +'%a %d') = "ven. 13" ]]`.
      *Fait* : la locale française a été construite dans le conteneur pour
      trancher, et l'ancienne forme échoue même en `fr_FR.utf8`, car `date` y
      écrit `ven. 13 nov. 2026` — le point après `ven` défait le motif
      `^ven\ `. La version retenue est indépendante de la locale,
      `[[ $(LC_ALL=C date +'%a %d') = "Fri 13" ]]`, avec un paragraphe qui
      explique pourquoi l'anglais est ici la seule valeur sûre.
- [x] **A13** ch07 L.461 — `kernel.unprivileged_userns_clone=1` est un correctif
      Debian ; Fedora et le noyau amont utilisent `user.max_user_namespaces`.
      Par ailleurs `unshare` ne fonctionne pas dans ce conteneur :
      `unshare: unshare failed: Operation not permitted`.

---

## B. Nombres, dates et décomptes

- [x] ch08 L.78 et ch09 L.827 — « quarante-cinq ans » depuis le VT100 (1978) :
      écrire « près de cinquante ans ».
- [x] ch01 L.134 — les tubes ont « soixante ans » : 1973, donc « plus de
      cinquante ans ».
- [x] ch05 L.390 — awk « écrit en 1977 … il n'a eu besoin d'aucune refonte
      depuis cinquante ans » : quarante-neuf ans, et il a été substantiellement
      refondu en 1985 (fonctions utilisateur, expressions rationnelles
      dynamiques), fonctions que le chapitre utilise lui-même. La phrase dit
      maintenant « une seule refonte, en 1985 » et nomme ce qu'elle a apporté,
      `getline` compris
- [x] ch10 L.259 — « dix ans avant que le mot *pipeline* devienne courant » :
      les tubes (1973) précèdent `eqn` (1974). Et « trente ans avant que les
      langages dédiés deviennent un sujet d'articles » : Jon Bentley,
      *Little Languages*, CACM 29(8), août 1986, pages 711 à 721, soit douze
      ans après. Le passage dit maintenant « un an après les tubes » et
      « douze ans » avec la référence nommée
- [x] ch10 L.863 et L.866 — `mom.tmac` est un talon de trois lignes
      (`.do mso om.tmac`) ; la source lisible est `om.tmac`, **24 571** lignes.
      `s.tmac` fait **2 177** lignes, non « quelques milliers ». Corrigé aussi
      dans le bloc « Les sources, à lire » du chapitre 11
- [x] ch11 L.630 — « Neuf commandes, toutes de la forme `\D'<lettre> …'` » suivi
      d'un tableau de **onze** lignes : neuf tracés plus deux réglages.
- [x] ch11 L.859 — « un script bash de huit cents lignes » : `install-font.sh`
      en compte **708**, confirmés sur la copie versionnée dans
      `chapitres/04-groff/groff/` ; écrit « sept cents lignes »
- [x] ch11 L.315 « Cette architecture date de 1971 » contre L.1174 « une
      photocomposeuse de 1973 » : incohérence interne, c'est troff 1973.
- [x] ch11 L.1189 — « posée dix ans plus tôt » entre groff et TeX : troff 1973
      contre TeX 1978 font cinq ans.
- [x] ch11 L.1086 — Typst « apparu en 2019 » : 2019 est le début du projet
      étudiant, la sortie publique est de 2023. Vérifié : le compilateur est
      publié en logiciel libre en mars 2023, version 0.1.0 le 4 avril 2023 ;
      le projet naît de deux mémoires de master. Quarkdown : mémoire de 2024
      à Bologne, premières versions publiées en 2025, pas en 2024. TeX Live
      complet : le schéma `full` est donné à un peu plus de 8 Go, donc
      « huit gigaoctets » et non sept. Le tableau des générations porte
      désormais 2023 et 2025
- [x] ch04 L.99 — « Vingt-cinq programmes » contre 24 lignes de tableau et une
      trentaine de noms cités : recompté, **31** noms distincts en **24**
      lignes, c'est ce que dit maintenant la phrase. ch07 L.66 — « Quinze
      domaines » contre **14** lignes ; et « plus de quatre-vingts commandes »
      est faux de peu : **81** entrées mais **79** noms distincts (`lsblk` et
      `qdbus6` figurent deux fois), d'où « près de quatre-vingts »
- [x] ch09 L.557 — « vingt-six registres nommés et vingt-six marques » contre le
      tableau L.631, qui donne `mx` avec `x` dans `[a-zA-Z]` : écrit
      cinquante-deux marques, avec la distinction minuscules/capitales
- [x] ch12 L.296 — « Six concessions d'affilée » : la section 12.2 en compte
      **sept**, la septième se nommant elle-même « dernière concession »
- [x] avant-propos L.133 — « Cinq parties, douze chapitres » : treize chapitres
      plus une conclusion. L.168, le paragraphe sur la partie V ne couvre que le
      chapitre 12 : deux phrases ajoutées pour le chapitre 13 et la conclusion.
      L.232, `wc -l avant-propos.md # 260` porté à **287**, valeur du fichier
      après ces ajouts — **à revérifier une dernière fois après les groupes F,
      E et G**, qui peuvent encore toucher ce fichier
- [x] ch07 L.1196 — *The AWK Programming Language*, deuxième édition donnée
      pour 2024 : parue en septembre 2023 (Addison-Wesley ; le copyright porte
      2024, d'où la confusion).
- [x] ch06 L.386 — curl « écrit en 1996 » : sous ce nom, 1998 ; httpget est de
      1996, urlget de 1997, et curl 4.0 du 20 mars 1998. Écrit « publié sous
      ce nom en 1998 », aux deux endroits (ch06 et ch07 L.1130).

---

## C. Chapitre 13 — mesures à refaire

Trois chiffres ne se reproduisent plus, avec le code exact imprimé dans le
chapitre, sur le même Emacs 30.2 :

| Affirmation du chapitre | Mesuré | Verdict |
|---|---|---|
| commandes `eshell/` : 52 | **56** | faux |
| commandes, `-Q --batch` : 3438 | **3049** | faux |
| fonctions, `-Q --batch` : 12699 | **8779** | faux |
| `tramp-methods` : 37 | 37 | exact |
| `eglot-server-programs` : 52 | 52 | exact |
| `term.el` 4774, `eww.el` 2937, `shr.el` 2861 | identiques | exact |
| `term-term-name` = `eterm-color`, fichier terminfo présent | identique | exact |

Le 52 d'`eshell` est selon toute vraisemblance le 52 d'`eglot`, recopié.

Le décompte `eshell/` dépend entièrement des modules chargés, ce que le
chapitre ne disait pas. Trois mesures sur le même Emacs : `eshell` seul en
donne **6**, les modules de `eshell-modules-list`, c'est-à-dire ceux qu'une
session réelle charge, en donnent **56**, et tous les fichiers `em-*` du
répertoire en donnent **69**. Le chargement partiel imprimé dans le chapitre
en donnait 47. La bonne référence est la session réelle, donc 56.

Le chargement par `eshell-modules-list` demande un détour : les noms y sont de
la forme `eshell-alias` alors que les fichiers et les fonctionnalités sont de
la forme `em-alias`, correspondance que fait `esh-module.el`. Un
`(require 'eshell-alias)` échoue sans bruit.

- [x] corriger le décompte `eshell/` et les formules qui le reprennent
      (L.366 « cinquante-deux commandes, cinquante-deux promesses »,
      L.638 « cinquante-deux commandes à suivre »)
- [x] ~~retirer `cd` de la liste~~ — **cette entrée du plan était fausse.**
      `cd` est bien une commande `eshell/`, fournie par `em-dirs`, et les neuf
      noms cités par le chapitre — `ls`, `cat`, `grep`, `cd`, `echo`, `rm`,
      `du`, `diff`, `time` — sont tous présents sous le chargement par défaut.
      La liste de quarante-sept noms relevée plus haut était celle du
      chargement partiel, pas celle d'une session
- [x] corriger les décomptes de commandes et de fonctions
- [x] L.366 — espace parasite dans le nombre composé « Cinquante- deux »
- [x] L.190 et note de production L.699 — la trace magit (`0117cc4`,
      `("?? .claude/")`) est périmée : HEAD est à `f0fd48f`, et `.claude/`
      étant désormais dans `.gitignore`, `git status --porcelain` rend l'état
      du répertoire de travail du jour. Le chapitre dit maintenant que cette
      seconde réponse change à chaque exécution. La trace des options passées
      à `git`, elle, se reproduit à l'identique
- [x] L.423 donne 3438 commandes et L.526 en donne 3106 par `emacsclient`,
      sans expliquer l'écart : une demi-phrase suffit. Chiffres refaits :
      3049 en `-Q --batch` contre 3055 par `emacsclient` contre un service,
      soit six de plus, `server.el` étant chargé
- [x] remplacer `wc -l /usr/share/emacs/30.2/lisp/term.el` par
      `zcat …/term.el.gz | wc -l` : sur Fedora les sources sont livrées
      comprimées, la commande imprimée échoue. Fait aussi pour `eww.el` et
      `shr.el`
- [x] reprendre la note de production avec les chiffres corrigés

---

## D. Sorties d'exemples fausses

- [x] ch12 L.194 — « le grep échoue sur un fichier comprimé … le pipeline
      affiche 0 et rend 0 ». Mesuré : `grep` n'échoue pas, il ne trouve rien et
      rend 1, en silence ; et `awk '{s+=$2} END{print s}'` sur un flux vide
      affiche une ligne vide, non `0` (il faudrait `print s+0`). L'exemple
      reste bon, c'est le diagnostic qui est à réécrire.
- [x] ch01 L.792 — `echo {0..20..5}` commenté « (pas de 5) » : la sortie est
      `0 5 10 15 20` ; dire qu'elle s'arrête avant 25.
- [x] ch01 L.873 — `echo "${s^}"` commenté `# École` : la sortie réelle est
      `École normale`.
- [x] ch02 L.128 — la transcription de l'écrasement ne se reproduit pas : GNU
      grep préfixe `fichier2:`, et la queue survivante dépend de la longueur du
      message d'erreur. À recalculer, ou à marquer comme une exécution unique.
- [x] ch02 L.749 — `commande 2>&1 | moins` : `less` a été traduit en français.
- [x] ch04 L.749 — `grep -oP '<.*?>' | head -2` commenté `# <b>  </b>` : la
      sortie réelle tient sur deux lignes, `<b>` puis `</b>`.
- [x] ch10 L.451 — la démonstration d'encodage décrit le symptôme d'un autre
      périphérique. Mesuré, `tbl t.tr | groff -Tutf8` n'émet aucun
      avertissement et rend `RÃ´le` ; les trois
      `warning: character with input code …` et les trous `Rle` et `schmas`
      apparaissent avec `-Tascii`.
- [x] ch10 L.598 — « Appeler une macro de paquet sans charger le paquet produit
      `macro 'PP' not defined` » : groff est muet par défaut, il faut `-ww`.
      La phrase suivante contredit déjà celle-là.
- [x] ch10 L.179 et le tableau `tbl` du ch11 — la sortie attendue est donnée en
      texte brut alors que `grotty` pose des attributs SGR. Mentionner
      `| col -b` ou `GROFF_NO_SGR=1`.
- [x] ch11 L.1261 — `ls /usr/share/groff/1.23.0/examples/` n'existe pas sur
      Fedora : les exemples sont dans `/usr/share/doc/groff/examples/`, paquet
      `groff-doc`.
- [x] ch11 L.1246 — le `sed 's/\x1b\[[0-9;]*m//g'` sur un fichier `info` ne sert
      à rien : ces fichiers ne portent pas d'échappements ANSI, le bruit est
      fait des séparateurs de nœud `^_`. `zcat` seul suffit.
- [x] ch09 L.74 — « littéralement ce que fait la commande `clear` » : mesuré,
      `clear` émet `\e[H\e[2J\e[3J`, curseur d'abord, plus l'effacement du
      défilement. L'exemple du livre est proche, non littéral.
- [x] ch09 L.240 — le script de sonde porte `#!/bin/sh` et utilise `read -s -d
      -p` et `$'…'`, propres à bash. Et si rien ne répond, `read` bloque
      indéfiniment (reproduit sous `script(1)`) : un `read -t 1` mérite une
      phrase.
- [x] ch09 L.331 — Dylan Araps est cité fidèlement (son README dit `10-15 ms`),
      mais 200 invocations mesurées ici prennent 0,429 s, soit environ 2,1 ms
      chacune. Ajouter l'ordre de grandeur mesuré.
- [x] ch09 L.610 — « `z` / `z.` / `z-` » : la première forme est `z<CR>` ; `z`
      seul n'est pas une commande.

---

## E. Notes de production périmées ou absentes

- [x] ch06 L.264 et L.497 — `strings` et `mlr` sont installés et leurs exemples
      vérifiés ; seul `nu` reste absent. Les deux notes sont réécrites ; celle
      de `mlr` porte en plus le détail mesuré en D : `--icsv` ne fixe que
      l'entrée, il faut `--c2c` pour avoir du CSV en sortie.
- [x] ch07 L.1073 et L.1246 — la note affirme encore que le conteneur « n'a ni
      `ip`, ni `ss` » : tous installés et vérifiés. À l'inverse, l'affirmation
      que `unshare` fonctionne est à corriger, voir A13. Les deux notes sont
      refaites, avec la liste des formes de lecture exécutées et la raison
      pour laquelle les formes qui écrivent ne l'ont pas été. Deux points de
      la liste « à vérifier » tombaient en même temps :
      `kernel.unprivileged_userns_clone`, qui n'existe pas sur Fedora, et la
      collation française, maintenant vérifiable.
- [x] ch11 — aucune réserve sur les outils de la chaîne absents du conteneur :
      `inotifywait`, `rsvg-convert`, `convert`, `m4`, `fontforge`. En revanche
      `chem`, `refer`, `soelim`, `preconv` et `gropdf` sont présents. Tous
      installés pour la relecture, et la note de production dit lesquels et
      dans quelle version. Deux défauts du chapitre en sont sortis, corrigés
      dans le texte :
  - **les citations `m4` doivent faire deux caractères.** Les cinq exemples de
    la section *`m4`, le préprocesseur oublié* ouvraient par
    `changequote([, ])`. Avec des crochets simples, `m4` prend pour des
    citations les crochets des séquences d'échappement de groff et les mange :
    la macro `LIEN` du chapitre rendait `\Xpdf: pdfhref …` au lieu de
    `\X[pdf: pdfhref …]`, et `(\fCBhttps://…\f)` au lieu de
    `(\f[CB]https://…\f[])`. `changequote([[, ]])` règle les cinq exemples,
    vérifié avec GNU M4 1.4.21 ; la chaîne vide s'écrit alors `[[]]`, un `[]`
    nu ressortant littéralement.
  - **`convert` est déprécié depuis ImageMagick 7.** Il marche encore, mais il
    avertit sur la sortie d'erreur à chaque appel. Le tableau de la chaîne, la
    conversion du PNG de l'ADM-3A et la boucle de recadrage du ch12 disent
    maintenant `magick`.
- [x] ch04 L.99 — « Aucun de ces programmes n'est à installer » alors que
      `hunspell` et `patch` sont absents, et que `hunspell` n'est jamais
      installé par défaut. La phrase nomme les deux exceptions, et dit que
      `hunspell` demande en plus un dictionnaire.
- [x] ch04, deux notes rendues vérifiables par l'installation de la locale
      française, et l'une d'elles fausse :
  - la note sur la collation disait « à vérifier sur une machine disposant de
    la locale `fr_FR.UTF-8` ». Vérifié : `sort` y place bien `Avion` avant
    `banane`, et `École` et `évier` à leur place alphabétique au lieu de les
    rejeter après `zèbre` comme le fait la locale `C`.
  - **la note sur `[a-z]` affirmait le contraire de ce qui se mesure.** Elle
    disait que la plage « n'inclut jamais `é`, `ç` ni `ü` ». Avec GNU grep
    3.12, en `fr_FR.UTF-8`, `[a-z]` retient précisément `é`, `è`, `ç` et `ü`,
    que la collation française classe avec leur lettre de base, et ne retient
    ni `A` ni `É` ; en `C.utf8` elle se réduit aux vingt-six lettres sans
    accent alors que `[[:lower:]]` y garde les accentuées ; en locale `C` les
    deux formes valent les vingt-six lettres. La conclusion du livre —
    `[[:alpha:]]` est la seule forme correcte — ne change pas, mais son motif
    est l'inverse de celui qui était imprimé.
- [x] ch08 n'a pas de note de production, alors qu'il porte quatre des six
      illustrations listées dans celle du ch09 (L.897). À scinder. Le fichier
      ADM-3A est à `chapitres/03-terminal/parking_lot/vim/adm-3d-keyboard-layout.png`
      — le nom de fichier porte `adm-3d`. ch08 a sa note, qui porte ses quatre
      SVG ; celle du ch09 est réduite à ses deux et renvoie à l'autre.
- [x] ch10 n'a ni section *Pour aller plus loin* ni note de production,
      contrairement à ses voisins. La note de production est ajoutée. Pour
      *Pour aller plus loin*, le constat du plan était faux : la section ne
      figure pas dans tous les chapitres mais dans le dernier de chaque
      partie — ch03, ch07, ch09, ch11 — plus ch12 et ch13. ch10 n'est pas le
      dernier de la partie IV, donc ne pas l'ajouter : ch01, ch02, ch04,
      ch05, ch06 et ch08 n'en ont pas non plus.
- [x] ch10 L.56 — l'arbre de la « mise en abyme » ne liste que quatre
      répertoires de chapitres : périmé. Remplacé par les sept répertoires
      réels, chacun annoté de ce qu'il contient. La nouvelle note de
      production dit que les chapitres sont encore des brouillons Markdown et
      que la conversion en `.mom` reste à faire.

---

## F. Deux défauts systématiques

### F1 — Ponctuation haute en début de ligne

Le retour à la ligne à 78 colonnes coupe devant `: ; ? »` parce qu'aucune
espace insécable ne les retient. Occurrences en prose : ch02 L.250, ch04 L.606,
ch05 L.294, ch06 L.222, ch07 L.575, ch08 L.784, ch10 L.852, L.858 et L.995,
ch11 L.1098 et L.1190, ch12 L.261, ch13 L.511, L.546, L.678 et L.706,
partie-5 L.11, avant-propos L.146, conclusion L.100. Cinq d'entre elles sont un
`:` seul sur sa ligne. La correction se fait au retour à la ligne, et rejoint
A6 : à la conversion, ces marques demandent `\|` devant.

- [x] reprendre les dix-neuf occurrences — **dix-huit** restaient, la
      dix-neuvième (ch11, l'« en moins / bien ») ayant été rebouclée en
      passant pendant le groupe B. Chacune est corrigée en rebouclant le
      paragraphe à 78 colonnes avec la ponctuation haute collée au mot qui
      la précède, donc sans toucher au texte. Cinq étaient un `:` seul sur
      sa ligne (ch04, ch05, ch06, ch07, ch10), une un `?` seul (ch13).
      Vérifié ensuite sur les fichiers entiers, et non sur le seul diff :
      zéro occurrence.

### F2 — Renvois numériques interdits

Exactement quatre, le reste des motifs `N.N` étant des numéros de version.

- [x] ch04 L.640 — « Retenons-le pour 2.8 », et la cible est fausse : il s'agit
      du chapitre *Fichiers, formats et objets*. Écrit « la section *Texte
      contre objets : la comparaison honnête*, au chapitre *Fichiers, formats
      et objets* » — c'est là que se discute ce qu'un flux d'octets ne porte
      pas
- [x] ch07 L.644 — « elle rejoint 2.8 » : même cible que le renvoi du ch04,
      la comparaison honnête texte contre objets, et le passage dit
      exactement cela de `dconf` contre le `.ini` de KDE
- [x] ch08 L.511 — « décrit en 3.5 » : l'automate VT100 à VT520 est décrit au
      chapitre *Codes de contrôle et interfaces texte*, c'est ce que dit
      maintenant la puce `libtsm`
- [x] ch12 L.548 — « celle des sections 2.5 et 2.7 » : le `1` est tombé, il
      s'agit de 12.5 et 12.7 — les cinq puces de la discipline reprennent
      une à une la règle de vérification de l'une et les propriétés d'essai
      à blanc et d'idempotence de l'autre. Écrit avec les deux titres

### Points isolés de même nature

- [x] ch08 L.199 — « la couche dont la section … est entièrement consacrée » :
      « à laquelle … est consacrée »
- [x] ch09 L.288 — « Le première partie » (désormais L.305, le `Le` finissant
      sa ligne, ce qui explique que la faute ait survécu aux relectures)
- [x] ch04 L.588 — « quelque dizaines de milliers » : « quelques dizaines »
- [x] quatre lignes `---` fermantes sans ligne blanche avant : ch04 L.791,
      ch05 L.857, ch06 L.500, ch07 L.683. Ce n'était pas une coquette : en
      Markdown, un paragraphe suivi immédiatement de `---` fait de sa
      dernière ligne un titre setext de niveau 2. Une ligne blanche insérée
      aux quatre endroits ; vérifié qu'il n'en reste aucun dans le livre

---

## G. À trancher par l'auteur

- [x] ch07 L.286 et L.1227 — deux références à Pharo et Iceberg ont survécu à
      la suppression demandée. **Décision de l'auteur : supprimer les deux.**
      Les deux endroits ne gardent que *Pro Git* de Scott Chacon. Il n'y a
      plus aucune mention de Pharo, d'Iceberg ni de Smalltalk dans le livre.
- [x] ch12 L.684 — « La page « ARGV-fail » » : référence non identifiable,
      probablement parasite. Recherche web infructueuse : le terme n'apparaît
      ni dans le *Unix-Haters Handbook* ni dans les archives POSIX, et aucune
      page de ce nom n'existe. **Décision de l'auteur : supprimer la
      mention.** Le paragraphe ne garde que les archives des listes POSIX.
      Une piste écartée, si la place d'une telle référence se rouvre : la page
      d'archéologie de Sven Mascheck sur `ARG_MAX`
      (`in-ulm.de/~mascheck/various/argmax`), qui retrace une limite jamais
      supprimée, et que le ch04 rencontre déjà sous la forme « liste
      d'arguments trop longue ».
- [x] ch09 L.590 — `n¦` à barre brisée, qui protège le tableau Markdown du
      caractère `|`. À restaurer à la conversion ; mérite une ligne de note de
      production. **Décision de l'auteur : échapper le tube.** La cellule
      porte `` `n\|` ``, l'échappement standard du Markdown GitHub, qui
      s'affiche `n|`. Le brouillon est donc juste tel quel ; la note de
      production du chapitre dit que l'antislash est à retirer au passage au
      `.mom`, où le tube ne gêne pas. C'est le seul échappement de ce genre
      dans le livre.
- [x] ch12 L.6 — « Les quatre chapitres précédents » énumère en fait les quatre
      parties. **Décision de l'auteur : « Les quatre parties précédentes ».**
      La page d'ouverture de la partie V commence par les mêmes quatre mots ;
      l'auteur assume la reprise.

---

## Vérifié et conforme

Pour mémoire, afin de ne pas y revenir. Les dix-sept groupes d'exemples du
ch05 à la lettre près. Tout le ch06 : `cmp`, `od`, `xxd`, `stat`, le piège
`-size -1k` contre `-1024c`, le défaut de parenthèses de `find -o`, `jq @csv`,
`mlr`, `tar --zstd`. Les mesures `rpm` du ch07. Le squelette TUI du ch09 dans
un pty de 24 lignes sur 80 colonnes, et la sonde de curseur contre un
émulateur répondant `\e[40;120R`. `infocmp -1 | wc -l` à 199. Les six macros de
`style.mom` citées mot pour mot. Le défaut `ENCADRE` à simple contre-oblique
(treize avertissements) et son correctif (aucun). Les onze lignes `\D` et `\h`
du ch11, caractère par caractère. `house.eps` à 49 Mo. Le Makefile à quatorze
lignes non vides.

La revendication sur kmscon du ch12 L.666 et de la conclusion L.50 est juste et
vivante : Fedora 45 l'utilise par défaut, KDE Linux et GNOME OS également,
KMSCON 10.1 est la version stable, et un correctif noyau de janvier 2026
propose une option `vt.enable`. Le livre peut dater l'affirmation au lieu de la
laisser au présent indéterminé.

---

## Environnement de vérification

Conteneur Fedora 44, noyau 7.3.3-300.fc45, bash 5.3.9, gawk 5.3.2, GNU sed 4.9,
GNU grep 3.12, jq 1.8.1, mlr 6.13.0, groff 1.23.0, vim 9.2, perl 5.42.3,
Emacs 30.2, magit 4.2.0, GNU M4 1.4.21, rsvg-convert 2.62.4,
ImageMagick 7.1.2, inotifywait 4.23.9, fontforge 20251009, hunspell 1.7.6
avec le dictionnaire `fr_FR`, patch 2.8, xmlstarlet 1.7.0, ipcalc.
Les outils absents de l'image ont été installés sans privilèges, par
`dnf download --resolve --alldeps` puis `rpm2archive -n | tar xf -` dans un
préfixe privé.

La locale `fr_FR.utf8` a été ajoutée de la même façon, par
`glibc-langpack-fr`, ce qui permet enfin de vérifier les exemples sensibles à
la langue : date, casse, collation. Un détail à retenir pour la refaire — les
fichiers de la langue pointent par lien symbolique vers `../C.utf8/LC_CTYPE`,
qui vient d'un autre paquet ; il faut donc lier le `C.utf8` du système dans le
préfixe privé avant que `LOCPATH` ne fonctionne.
