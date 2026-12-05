# Chapitre 13 — Emacs, ou le texte comme habitat

> Brouillon de rédaction. Ce fichier est la source de travail du chapitre ;
> la conversion vers `index.mom` (groff `-mom`) viendra ensuite.

Le chapitre précédent a soumis le point de vue de ce livre à une épreuve venue du
dehors : une machine qui lit et écrit du texte est arrivée dans un
environnement dont le texte est l'interface commune, et il a fallu regarder ce
qu'elle y gagnait et ce qu'elle y cassait. Ce chapitre fait l'inverse.
L'épreuve vient du dedans, et elle est portée par un programme qui applique le
même principe que ce livre défend — le texte comme matière et comme interface
— tout en renonçant à ce qui le rend possible : des processus séparés.

Emacs tient dans un seul processus. Il parle un seul langage. Tout ce qu'il
manipule est un tampon de texte, et presque tout ce qu'un utilisateur de Linux
fait avec une dizaine de programmes différents, Emacs sait le faire sans en
sortir : lire du courrier, naviguer sur le Web, tenir un dépôt Git, ouvrir un
fichier sur une machine distante, exécuter un shell, compiler, déboguer. Cela
devrait être un contre-exemple. C'est la question du chapitre : Emacs
réussit-il parce qu'il quitte le modèle de ce livre, ou parce qu'il l'applique
ailleurs ?

Trois choses que ce chapitre ne fera pas. Il ne comparera pas des éditeurs :
la question de savoir lequel est le meilleur n'a aucun rapport avec celle qui
est posée ici, et le chapitre *Codes de contrôle et interfaces texte* a déjà
pris `vi` comme preuve du modèle composé, dossier qu'on ne rouvrira pas. Il
n'expliquera pas comment configurer Emacs : il n'y aura pas une ligne de
fichier d'initialisation, parce que la configuration est un sujet
d'utilisateur et non d'architecture. Et il n'énumérera pas les modes : la
liste est longue, elle vieillit vite, et trois cas bien examinés disent plus
que cinquante cités.

Emacs est donc traité ici comme une architecture, au même titre que le shell
de la première partie ou que la chaîne de composition de la quatrième. On lui
demande ce qu'on a demandé aux autres : où est l'accord, qui le respecte, et
que coûte sa largeur.

Les mesures de ce chapitre ont été faites avec cette version :

```
GNU Emacs 30.2 (build 1, x86_64-redhat-linux-gnu, GTK+ Version 3.24.52,
cairo version 1.18.4)
```

et avec magit `4.2.0`. Les conditions exactes, et ce qui n'a pas pu être
vérifié, sont dans la note de production à la fin du chapitre.

---

## 13.1 Né du terminal, devenu graphique, contient un terminal en Lisp

L'histoire d'Emacs commence là où s'arrête la troisième partie de ce livre.
Les raccourcis que l'on tape encore aujourd'hui — `Ctrl-N` pour la ligne
suivante, `Ctrl-P` pour la précédente, `Ctrl-A` pour le début de ligne — ne
sont pas des choix de style : ce sont des caractères de contrôle, les mêmes
que ceux de la section consacrée aux codes de contrôle, choisis à une époque
où le clavier n'avait pas de flèches et où la seule chose qu'un éditeur
pouvait recevoir d'un terminal était un octet entre 0 et 31. Emacs est né dans
le tuyau décrit par le chapitre *Du télétype au pseudo-terminal*, et sa
surface visible en porte encore la trace.

Il en est sorti. L'Emacs de 2026 est une application graphique : la chaîne de
version ci-dessus nomme GTK et Cairo, c'est-à-dire exactement la pile que les
applications de bureau utilisent. Il affiche des images, des polices
proportionnelles, des caractères de plusieurs tailles dans le même tampon, du
SVG, et il fait défiler au pixel. Rien de tout cela n'est accessible à un
programme qui écrit sur un terminal.

Le point intéressant n'est pas qu'il soit devenu graphique. C'est qu'il l'est
devenu **sans changer de matière**. Une application graphique ordinaire
remplace le texte par des objets d'interface : un champ de saisie, une liste,
un arbre, chacun avec son propre modèle de données et sa propre manière d'être
piloté. Emacs a fait le contraire. Il a gardé le tampon de texte comme seule
structure, et il a ajouté une couche de rendu par-dessus. Un tampon reste une
suite de caractères ; les propriétés de texte disent comment la dessiner. Ce
que l'on voit peut être riche, ce que l'on manipule reste pauvre.

La conséquence se mesure. Dans un Emacs lancé sans configuration, en mode
non interactif, on peut demander le contenu de n'importe quelle vue, et ce
qui revient est du texte :

```bash
emacsclient -s livre --eval \
  '(progn (find-file "/home/me/workspace/chapitres/STRUCTURE.md")
          (buffer-substring-no-properties 1 40))'
# "# Structure du livre\n\nOrdre de lecture "
```

Il n'y a pas d'équivalent de cette commande pour une application de bureau
ordinaire : la question « que montres-tu en ce moment ? » n'y a pas de réponse
textuelle, parce que ce qui est montré n'a jamais été du texte. On y reviendra
dans la section *L'agent extérieur*, car c'est là que cette propriété devient
décisive.

### La mise en abîme

Emacs contient un émulateur de terminal, et cet émulateur est écrit en Lisp.
Le fichier qui l'implémente fait 4774 lignes :

```bash
zcat /usr/share/emacs/30.2/lisp/term.el.gz | wc -l
# 4774
```

Ce que ces 4774 lignes font est exactement ce que décrit le chapitre *Codes de
contrôle et interfaces texte* : allouer un pseudo-terminal, lire le flux
d'octets que le programme fils y écrit, reconnaître les séquences
d'échappement, déplacer un curseur, gérer les attributs de couleur, répondre
aux interrogations du programme. Un émulateur de terminal, écrit dans le
langage d'extension d'un éditeur, tournant à l'intérieur d'une application
graphique qui, elle, dessine des polices proportionnelles.

Et il va jusqu'au bout du mécanisme. Un programme lancé dans ce terminal
interroge `terminfo` pour savoir de quoi son terminal est capable — c'est la
procédure décrite dans la section consacrée aux bases de données de
capacités. Emacs lui répond :

```bash
emacs -Q --batch \
  --eval '(progn (require (quote term)) (princ term-term-name))'
# eterm-color
```

Il existe donc une entrée `terminfo` nommée `eterm-color`, et elle est fournie
par Emacs lui-même, dans son répertoire de données :

```bash
ls /usr/share/emacs/30.2/etc/e/eterm-color
# /usr/share/emacs/30.2/etc/e/eterm-color
```

Emacs ne s'est pas déguisé en `xterm`. Il a écrit sa propre description de
terminal et l'a publiée par le mécanisme public, celui que tout le monde
utilise, pour que les programmes qui tournent dedans découvrent ses capacités
réelles sans savoir qu'ils parlent à du Lisp. C'est l'affirmation 2 du
chapitre précédent — pas de porte réservée — appliquée dans le sens inverse de
l'habituel : ici, c'est le nouveau venu qui se rend interrogeable par les
anciens.

Voilà la mise en abîme complète. Un environnement texte (terminal, shell,
ligne de commande, interfaces en mode caractère) a produit une application qui
traite le texte mieux que lui, qui est devenue graphique, et qui reconstruit à
l'intérieur d'elle-même le terminal dont elle est sortie — en se déclarant
dans le même registre public que lui.

---

## 13.2 Ce qu'Emacs prouve : magit, dired, tramp

Trois composants d'Emacs sont parmi les meilleurs clients de leurs outils
respectifs, et aucun des trois n'a demandé la moindre coopération à l'outil
qu'il pilote. Ce sont les trois preuves les plus propres de l'affirmation 1 du
chapitre précédent — la composition sans accord préalable — et elles ne
viennent pas d'un script de quinze lignes, mais d'applications complètes que
des milliers de gens utilisent tous les jours.

### magit, ou git piloté par un tiers

`magit` est une interface complète pour Git : état du dépôt, zone d'index
manipulable ligne à ligne, historique, branches, remisage, rebasage
interactif. Beaucoup de gens qui l'utilisent n'ouvrent plus jamais `git` à la
main. Et pourtant `magit` ne contient aucune bibliothèque Git. Il ne lit pas
le format des objets, ne connaît pas la structure du répertoire `.git`, n'est
lié à aucun code écrit par le projet Git. Il lance le programme `git`, et il
lit ce que ce programme écrit sur sa sortie standard.

Cela se prouve. Il suffit de remplacer, dans l'Emacs de mesure, le chemin du
programme `git` par un script qui journalise ses arguments avant de passer la
main au vrai `git` :

```bash
cat > /tmp/trace/git <<'EOF'
#!/bin/bash
printf '%s\n' "$*" >> /tmp/trace/calls.log
exec /usr/bin/git "$@"
EOF
chmod +x /tmp/trace/git
```

puis de demander à `magit` deux renseignements élémentaires sur le dépôt de ce
livre :

```bash
emacs -Q --batch --eval '
(progn (require (quote magit))
       (setq magit-git-executable "/tmp/trace/git")
       (princ (magit-git-string "rev-parse" "--short" "HEAD"))
       (terpri)
       (princ (format "%S" (magit-git-lines "status" "--porcelain"))))'
# f0fd48f
# (" M chapitres/01-bash/chapitre-01-shell-session.md" …
#  "?? RELECTURE.md")
```

Les deux réponses sont justes : `f0fd48f` est bien la révision courante du
dépôt du livre, et les fichiers annoncés modifiés sont bien les chapitres en
cours de relecture le jour de la mesure, le fichier non suivi étant le plan de
cette relecture. La seconde réponse change donc à chaque exécution : c'est
l'état d'un répertoire de travail, pas une constante. Le journal du script
montre par où ces réponses sont passées :

```
--no-pager --literal-pathspecs -c core.preloadindex=true
  -c log.showSignature=false -c color.ui=false -c color.diff=false
  rev-parse --short HEAD
--no-pager --literal-pathspecs -c core.preloadindex=true
  -c log.showSignature=false -c color.ui=false -c color.diff=false
  status --porcelain
```

Deux exécutions du programme `git`, avec des arguments en clair, et deux
sorties lues comme du texte. Rien d'autre.

Le détail des options mérite une seconde de lecture, parce qu'il dit
exactement ce que ce livre défend. `--no-pager` coupe la pagination,
`color.ui=false` et `color.diff=false` coupent la couleur,
`--literal-pathspecs` coupe l'interprétation des caractères spéciaux dans les
chemins. Le premier geste du client est donc de demander à `git` d'être
**plus pauvre encore** : pas de présentation, pas de couleur, pas de magie sur
les arguments. Puis il demande `status --porcelain`, c'est-à-dire la variante
de sortie que Git garantit stable pour les programmes, par opposition à la
sortie lisible par un humain qui peut changer d'une version à l'autre.

Les deux côtés font donc leur part. Git a pris la peine de publier une sortie
pauvre, stable et documentée, et il s'engage à ne pas la casser. `magit` a
pris la peine de la demander explicitement, et de refuser tout ce qui est de
l'habillage. Ce n'est pas un accord négocié entre les deux projets : c'est un
accord sur un format, publié d'un côté, respecté de l'autre, sans qu'aucun des
deux n'ait eu besoin de connaître l'existence de l'autre. L'interface la plus
utilisée de Git après la ligne de commande est écrite dans le langage
d'extension d'un éditeur, par des gens extérieurs au projet Git, et elle n'a
jamais exigé qu'une ligne de Git soit modifiée pour elle.

### dired, ou la seule concession

`dired` est le gestionnaire de fichiers d'Emacs : un tampon de texte qui
contient un listage de répertoire, dans lequel on navigue, marque, renomme,
copie, supprime. Là encore, Emacs pourrait lire le répertoire lui-même — il a
les primitives pour le faire. Sur un système GNU, il ne le fait pas :

```bash
emacs -Q --batch --eval '(princ insert-directory-program)'
# ls
```

Le même procédé de traçage que pour `magit`, appliqué cette fois à `ls`,
montre ce que `dired` demande quand on lui fait ouvrir un répertoire :

```
--dired -N
--dired -N -al -- /home/me/workspace/chapitres/05-epreuve/
```

Le listage affiché dans le tampon est donc la sortie de `/usr/bin/ls`, telle
quelle. Les options sont celles de la deuxième partie de ce livre : `-al` pour
le format long avec les fichiers cachés, `-N` pour ne pas échapper les noms,
et `--` pour fermer la liste des options.

Reste `--dired`, et c'est honnêtement la seule concession qu'on trouvera dans
ce chapitre. Cette option de `ls` ajoute, après le listage, une ligne de
commentaire donnant les positions exactes des noms de fichiers dans le texte
produit, pour qu'un programme n'ait pas à les retrouver par analyse. Elle
existe dans GNU `coreutils` pour Emacs, et son nom le dit. C'est donc bien un
cas où l'outil de la chaîne a été modifié pour un client : une entorse à
l'affirmation 1.

Il vaut la peine de mesurer la taille de l'entorse. Elle ajoute une ligne de
texte à la fin d'une sortie existante, sans rien changer au reste ; un
programme qui ignore cette ligne continue de fonctionner comme avant ; et
`dired` fonctionne aussi sans elle, moins vite et moins sûrement sur les noms
exotiques. Une interface typée n'offre pas cette marge : on n'y ajoute pas un
champ sans que les deux côtés recompilent. C'est la différence entre étendre
un format de texte et faire évoluer un type public.

### tramp, ou le dehors sans rien installer dedans

`tramp` permet d'ouvrir, de modifier et d'enregistrer un fichier qui se trouve
sur une autre machine, comme s'il était local : complétion des chemins,
exécution de commandes distantes, `dired` distant, `magit` distant. L'Emacs de
mesure en connaît trente-sept méthodes d'accès :

```bash
emacs -Q --batch --eval \
  '(progn (require (quote tramp)) (princ (length tramp-methods)))'
# 37
```

dont `adb`, `davs`, `docker`, `ftp`, `kubernetes`, `mtp`, `nextcloud`,
`plink`, `rsync`, `scp`, `ssh`, `sudo`. Chacune est décrite par les programmes
qu'elle lance :

| méthode | programme |
|---|---|
| `ssh` | `ssh` |
| `scp` | `scp` |
| `rsync` | `rsync` |

Il n'y a donc pas de protocole propre à Emacs, ni de service à installer sur
la machine distante. `tramp` ouvre une session avec les outils de la deuxième
partie de ce livre, puis pilote un shell POSIX à l'autre bout. La seule
exigence sur la machine distante est qu'elle ait un shell et les commandes
habituelles — ce que la section consacrée aux filtres appelait l'interface
commune.

C'est la propriété de l'affirmation 2 transformée en fonctionnalité. Parce
qu'il n'existe pas de porte réservée, une machine à laquelle on accède par
`ssh` est intégralement pilotable, et un éditeur peut faire semblant que ses
fichiers sont locaux sans qu'elle en sache rien. Le même raisonnement vaut
pour un conteneur, pour un pod Kubernetes, pour un téléphone branché en USB :
à chaque fois, un programme en ligne de commande existait déjà, et `tramp` s'y
est raccordé.

### Ce que les trois cas ont en commun

Les trois composants les mieux réussis d'Emacs ont la même forme : un client
en Lisp, un programme extérieur lancé comme processus fils, un accord pauvre
et public entre les deux. Aucun des trois ne réimplémente ce qu'il pilote.
Aucun des trois n'a demandé la coopération de l'autre projet, à l'exception
d'une ligne de commentaire dans la sortie de `ls`. Et ce sont justement ceux
dont on dit qu'ils sont meilleurs que l'outil d'origine.

---

## 13.3 Ce qu'il coûte : eshell, eww, gnus

L'autre moitié d'Emacs ne se raccorde à rien. Elle réimplémente.

### eshell, un shell écrit en Lisp

`eshell` n'est pas un émulateur de terminal, et ce n'est pas `bash` lancé dans
un tampon. C'est un interpréteur de ligne de commande écrit en Lisp, avec ses
propres commandes internes. Dans l'Emacs de mesure, cinquante-six commandes
portent un nom de la forme `eshell/`*nom*, c'est-à-dire sont implémentées en
Lisp et non déléguées au programme du même nom :

```bash
emacs -Q --batch --eval '
(progn (require (quote eshell)) (require (quote esh-module))
       (dolist (m eshell-modules-list)
         (require (intern (concat "em-" (substring (symbol-name m) 7)))))
       (let ((n 0))
         (mapatoms (lambda (s)
           (when (and (fboundp s)
                      (string-prefix-p "eshell/" (symbol-name s)))
             (setq n (1+ n)))))
         (princ n)))'
# 56
```

Le détour par `eshell-modules-list` n'est pas une coquetterie : il charge
exactement les modules qu'une session `eshell` charge. Charger `eshell` seul
n'en donnerait que six, et charger tous les fichiers `em-*` du répertoire en
donnerait soixante-neuf, dont `sudo` et `doas` que personne n'active par
défaut. Le chiffre dépend de ce qu'on charge, et c'est la session réelle qui
est la bonne référence.

Parmi elles : `ls`, `cat`, `grep`, `cd`, `echo`, `rm`, `du`, `diff`, `time`.
Ce sont les commandes des chapitres *Le texte, les filtres et les motifs* et
*`grep`, `sed` et `awk`*, réécrites.

Les raisons sont bonnes. Une commande en Lisp n'a pas besoin de processus
fils, donc elle est rapide ; elle fonctionne à l'identique sur un système qui
n'a pas ces programmes ; et surtout elle peut produire autre chose que des
octets, parce que dans `eshell` la sortie d'une commande peut être une liste
Lisp. C'est précisément ce que la section *Texte contre objets : la
comparaison honnête* examinait : un tube typé, où la structure n'est pas
perdue puis reconstruite. `eshell` en est une réalisation complète, dans un
cas où elle est possible — un seul processus, un seul langage.

Le coût est exactement celui que cette section annonçait, et il est de deux
sortes. D'abord `eshell/ls` n'est pas `ls` : il en couvre les options
courantes et pas les autres, il ne connaît pas `--dired`, et son comportement
sur les cas limites est celui que son auteur a choisi. Ce qu'un lecteur a
appris de `ls` dans la deuxième partie de ce livre n'est donc valable
là-dedans qu'approximativement. Ensuite chaque réimplémentation est une
promesse de suivre l'original : les options que `coreutils` ajoutera, les
comportements qu'il corrigera, il faudra les refaire ici, ou vivre avec
l'écart. Cinquante-six commandes, cinquante-six promesses.

### eww et shr, un navigateur en Lisp

`eww` affiche des pages Web dans un tampon. Le rendu HTML proprement dit est
fait par `shr`. Les deux fichiers ensemble font près de six mille lignes :

```bash
zcat /usr/share/emacs/30.2/lisp/net/eww.el.gz | wc -l   # 2937
zcat /usr/share/emacs/30.2/lisp/net/shr.el.gz | wc -l   # 2861
```

Les sources Lisp sont livrées comprimées sur cette distribution, d'où le
`zcat` : `wc -l` sur le `.el` échouerait, le fichier n'existe pas sous ce nom.

Six mille lignes de Lisp pour obtenir un navigateur qui ne lit ni CSS complet
ni JavaScript, et qui n'affichera jamais une application Web. Pour lire une
page de documentation, c'est excellent : le texte arrive dans un tampon, donc
les outils de recherche, de copie et d'annotation d'Emacs s'y appliquent. Pour
le Web réel de 2026, c'est hors jeu, et la distance avec un moteur de rendu ne
se réduira pas.

### gnus, org, et le cas honnête

`gnus` lit le courrier et les forums. `org` est un format de notes, de plan,
de tâches et de documents, avec son propre langage de balisage et ses propres
exportateurs. Les deux sont de grands logiciels, et `org` est probablement la
raison la plus citée d'utiliser Emacs.

`org` mérite d'être traité à part, parce qu'il penche des deux côtés. C'est
une réimplémentation : un format de balisage de plus, un moteur d'export de
plus, là où la quatrième partie de ce livre montre une chaîne de composition
qui existait déjà. Mais ce qu'il produit est un fichier texte, lisible ligne à
ligne, versionnable, traitable par `grep`, `sed` et `awk` comme n'importe quel
autre. Un fichier `org` survit à Emacs : il reste compréhensible sans lui, et
la chaîne peut le lire. L'habitat a donc produit un artefact qui appartient à
la chaîne — et c'est pour cela qu'il a essaimé hors d'Emacs, dans des outils
qui n'ont rien à voir avec lui.

C'est la bonne manière de mesurer une réimplémentation : non pas à ce qu'elle
remplace, mais à ce qu'elle laisse dehors. `org` laisse un fichier texte.
`eshell` laisse une liste Lisp qui ne sort pas du processus.

### La taille du dedans

Un dernier chiffre pour mesurer l'habitat. Dans un Emacs lancé sans
configuration, avant qu'aucun paquet ne soit chargé, il y a déjà
huit mille sept cent soixante-dix-neuf fonctions définies et
trois mille quarante-neuf commandes nommées :

```bash
emacs -Q --batch --eval '
(progn (let ((n 0)) (mapatoms (lambda (s) (when (commandp s)
                                            (setq n (1+ n)))))
         (princ (format "commandes : %d\n" n)))
       (let ((n 0)) (mapatoms (lambda (s) (when (fboundp s)
                                            (setq n (1+ n)))))
         (princ (format "fonctions : %d\n" n))))'
# commandes : 3049
# fonctions : 8779
```

Ce sont les dimensions de l'intérieur. Et comme on va le voir, ce chiffre est
à la fois la force de l'habitat et le cœur du problème qu'il pose.

---

## 13.4 La chaîne et l'habitat : la loi de l'accord

Les deux sections précédentes ont décrit deux manières d'obtenir du pouvoir
sur du texte. Il faut maintenant les nommer et dire ce qui les sépare.

**La chaîne** est le modèle des quatre premières parties de ce livre. Des
processus séparés, qui ne partagent pas de mémoire, qui ne connaissent pas les
noms internes les uns des autres, et qui communiquent par des octets. L'accord
entre deux programmes de la chaîne est minuscule : des lignes de texte sur la
sortie standard, un code de retour, quelques conventions sur les séparateurs.
Tout le reste est privé. Un programme peut être réécrit entièrement dans un
autre langage sans que ses voisins s'en aperçoivent.

**L'habitat** est le modèle d'Emacs. Un seul processus, un seul langage, une
mémoire partagée par tout le code chargé. L'accord y est immense : les
tampons, les marqueurs, les propriétés de texte, les tables de correspondance
de touches, les crochets, les variables locales, les douze mille fonctions
comptées plus haut. Tout code chargé voit tout, et peut tout changer en cours
de route.

Ce que l'habitat achète avec cet accord est réel, et il faut le dire sans
réserve, parce que c'est ce qui explique les réimplémentations. Une seule
manière de se déplacer dans n'importe quelle vue. Une seule recherche, qui
marche dans le courrier comme dans le code. Une seule annulation. La
possibilité d'inspecter et de modifier l'état du programme pendant qu'il
tourne, sans le redémarrer. Et la possibilité d'écrire en trois lignes une
fonction qui compose deux fonctionnalités que personne n'avait prévu de
composer. La chaîne n'offre rien de tout cela : entre deux processus, il n'y a
aucune uniformité à espérer, et chaque outil a sa propre idée de la recherche.

Mais ce pouvoir a une condition, et c'est la loi que ce chapitre veut poser :

> Plus l'accord est large, plus il doit être pauvre.

Un accord riche — connaître les noms, les structures, l'état interne — n'est
tenable que dans une population restreinte et cohérente : un seul programme,
un seul langage, une communauté qui lit le même code et accepte de le suivre
quand il change. Dès que la population s'élargit — plusieurs langages,
plusieurs époques, des auteurs qui ne se parlent pas — l'accord doit
s'appauvrir, parce qu'il n'y a plus personne pour garantir qu'une structure
partagée restera valable. À l'échelle d'un système entier, le seul accord
soutenable est celui qui ne suppose presque rien : des octets, des lignes, un
code de retour.

Emacs ne contredit pas cette loi. Il l'illustre deux fois.

D'abord à ses frontières. Là où il traite avec le dehors — `magit`, `dired`,
`tramp` — il prend l'accord le plus pauvre disponible, et il va jusqu'à
demander à `git` d'être plus pauvre encore. Ce sont ses composants les plus
solides, et les seuls qui n'ont aucune dette de maintenance envers l'outil
qu'ils pilotent.

Ensuite à l'intérieur. L'habitat n'est pas un désordre de douze mille
fonctions : il a lui-même une interface pauvre, et c'est elle qui explique
qu'il soit extensible. Tout ce qui est manipulable est un tampon de texte, et
toute action est une commande nommée, appelable par son nom. Ces deux règles
sont exactement de la même nature que « tout est un fichier » et « tout
communique par des octets » : une matière unique et une manière unique
d'appeler. Un mode qui sait trier des lignes trie aussi bien les lignes d'un
listage de répertoire que celles d'un courrier, parce que les deux sont le
même genre d'objet. Emacs applique donc le principe de ce livre un étage plus
haut, avec un substrat différent — des tampons au lieu de fichiers, des appels
de fonction au lieu de processus.

C'est pourquoi Emacs n'est pas le contre-exemple qu'il semble être. Ce n'est
pas un modèle rival du modèle Unix : c'est le même geste, répété dans un
espace plus petit, où un accord plus riche est soutenable. Les deux ordres se
raccordent proprement là où la frontière est respectée, et se gênent là où
l'habitat redéveloppe ce qui existait dehors.

Reste à savoir ce que la loi donne quand on la regarde depuis le dehors, et
non depuis l'intérieur de l'habitat. C'est l'objet des deux dernières
sections.

---

## 13.5 L'agent extérieur

La question est simple : quelque chose d'extérieur à Emacs peut-il le
piloter ?

La réponse est oui, et le mécanisme est public. Un Emacs lancé en service
écoute sur une socket, et le programme `emacsclient` lui envoie des
expressions à évaluer. L'Emacs de mesure a été lancé ainsi, puis interrogé
depuis un shell ordinaire :

```bash
emacs -Q --daemon=livre
emacsclient -s livre --eval '(+ 1 2)'
# 3
emacsclient -s livre --eval '(length (buffer-list))'
# 5
emacsclient -s livre \
  --eval '(length (all-completions "" obarray (quote commandp)))'
# 3055
```

Ces trois réponses disent trois choses. La première, que le canal fonctionne.
La deuxième, que l'état interne est interrogeable du dehors. La troisième, que
trois mille cinquante-cinq commandes de ce processus sont nommées, donc
listables, donc appelables par leur nom depuis l'extérieur — sans souris, sans
fenêtre, sans écran.

Six de plus que les trois mille quarante-neuf comptées plus haut : un Emacs
lancé en service charge `server.el` et ce qui va avec. L'écart est la mesure
de ce que coûte le fait d'être joignable.

C'est beaucoup plus que ce qu'offre une application de bureau ordinaire, et
cela découle directement de la matière choisie : parce que tout est du texte
dans un tampon, l'état est lisible ; parce que toute action est une commande
nommée, l'action est déclenchable. Un agent logiciel qui travaille dans Emacs
peut donc voir ce que voit l'utilisateur et faire ce que ferait
l'utilisateur. Pour un lecteur du chapitre précédent, c'est exactement la
propriété qui compte : ce qui se passe est inspectable et traçable, et un
humain peut relire ce qu'une machine a fait.

Mais il faut regarder la nature de ce canal, parce que la loi de la section
précédente s'y applique sans pitié. Le port d'entrée d'Emacs n'est pas
pauvre : c'est « évalue cette expression Lisp dans mon processus ». Pour
l'utiliser utilement, il faut connaître le langage, les noms des fonctions, la
forme de l'état interne, et savoir dans quel tampon on se trouve. L'accord est
aussi large que le programme tout entier.

Comparons avec le dehors. Pour piloter `git`, il suffit de savoir écrire des
arguments et de lire des lignes ; la sortie `--porcelain` est documentée et
garantie stable, c'est-à-dire que l'accord est petit, public et daté. Pour
piloter Emacs, il faut avoir appris l'intérieur d'Emacs. Le premier accord est
tenable par n'importe qui, y compris par un programme écrit vingt ans plus
tard. Le second n'est tenable que par quelqu'un qui habite là.

Et il n'y a pas d'intermédiaire. Emacs n'offre pas, à côté de `emacsclient
--eval`, un petit jeu d'opérations pauvres et stables qu'un outil extérieur
pourrait apprendre en une page. Le seul port est le port total : évaluer du
code arbitraire dans le processus. C'est ce qui le rend si puissant quand on
sait s'en servir, et c'est ce qui le rend si difficile à traiter comme une
dépendance. Un pilotage écrit contre l'intérieur d'un habitat vieillit comme
vieillit cet intérieur, et aucune promesse de stabilité ne le protège.

On retrouve donc, vue du dehors, la même asymétrie que vue du dedans.
L'habitat offre un pouvoir maximal à qui accepte d'en apprendre la langue, et
un pouvoir étroit à qui ne la parle pas. La chaîne offre un pouvoir modeste
mais immédiat à tout le monde, sans rien demander d'autre que de savoir écrire
des octets. Ce ne sont pas deux qualités d'interface : ce sont deux largeurs
d'accord, et chacune est juste dans son périmètre.

---

## 13.6 eglot, LSP, et le retour de la structure par un tube

Il reste un fait à verser au dossier, et c'est le plus intéressant, parce
qu'il concerne la fonctionnalité la plus importante ajoutée à Emacs depuis une
décennie.

Comprendre un langage de programmation — compléter un nom, trouver une
définition, renommer une variable partout, signaler une erreur de type — a
longtemps été, dans Emacs, le travail des modes majeurs, c'est-à-dire du Lisp.
C'était la voie de l'habitat : réimplémenter l'analyse à l'intérieur,
langage par langage. Elle a donné des résultats honorables et une dette
immense, parce qu'un analyseur de langage doit suivre ce langage.

Ce n'est plus la voie suivie. Emacs 30 contient `eglot`, un client du
*Language Server Protocol*, et c'est par là que passe désormais l'analyse.
`eglot` connaît cinquante-deux entrées de serveurs :

```bash
emacs -Q --batch --eval \
  '(progn (require (quote eglot)) (princ (length eglot-server-programs)))'
# 52
```

Chaque entrée nomme un **programme extérieur**. Pour Rust, c'est
`rust-analyzer` ; pour Python, le premier des exécutables trouvés parmi
`pylsp`, `basedpyright-langserver --stdio`, `pyright-langserver --stdio` ou
`ruff server`. Emacs lance ce programme comme processus fils, lui écrit sur
son entrée standard et lit ses réponses sur sa sortie standard. Le format des
messages est JSON-RPC.

Le nom de l'option le dit tout seul : `--stdio`. Le serveur de langage a une
option pour dire « parle-moi par les descripteurs 0 et 1 », et c'est celle que
le client utilise.

Prenons la mesure de ce que cela signifie. L'habitat, placé devant un besoin
réellement nouveau et réellement coûteux, n'a pas réimplémenté une fois de
plus. Il a ouvert un tube vers un processus fils, exactement comme le shell de
la première partie de ce livre, et il a négocié avec lui un accord pauvre,
public, écrit, que des dizaines d'éditeurs différents respectent. La
fonctionnalité la plus riche est arrivée par le canal le plus pauvre.

Et le canal est celui que le chapitre précédent décrivait pour les agents : un
processus enfant, des tubes, des messages structurés. C'est aussi la forme que
la section *Texte contre objets : la comparaison honnête* observait avec la
vague JSON : quand la structure doit circuler, elle circule dans le tube, et
elle y circule en texte. Trois besoins sans rapport entre eux — un éditeur qui
veut comprendre du code, un outil en ligne de commande qui veut passer un
objet au suivant, un agent qui veut appeler des outils — ont abouti à la même
articulation, et aucun des trois n'a eu besoin d'inventer un mécanisme de
système d'exploitation pour y arriver.

### Le verdict

La question d'ouverture était : Emacs réussit-il parce qu'il quitte le modèle
de ce livre, ou parce qu'il l'applique ailleurs ? Les mesures répondent de
façon assez nette.

Emacs réussit là où il garde un accord pauvre avec le dehors. `magit`, `dired`
et `tramp` sont ses composants les plus solides, ils ne réimplémentent rien,
et l'un d'eux est devenu la meilleure interface de l'outil qu'il pilote sans
que cet outil change.

Emacs coûte là où il remplace le dehors par du Lisp. `eshell` et `eww` sont
des réussites internes et des dettes externes : cinquante-six commandes à
suivre, six mille lignes pour un rendu qui ne rattrapera pas le Web. Le prix
est toujours le même — ce qui est gagné en uniformité à l'intérieur est perdu
en maintenance à la frontière.

Emacs applique le principe de ce livre à l'intérieur de lui-même, avec un
autre substrat : une matière unique, le tampon de texte, et une manière unique
d'appeler, la commande nommée. C'est le même geste dans un espace plus petit,
où un accord plus riche est soutenable.

Et quand il a eu besoin de quelque chose de vraiment neuf, il a rouvert un
tube.

Le point de vue de ce livre ne sort donc pas affaibli de
cette seconde épreuve. Il sort précisé : ce n'est pas la séparation des processus qui compte, c'est la
pauvreté de l'accord rapportée à la largeur de la population qui doit s'y
tenir. Emacs est l'habitat le plus abouti que l'environnement texte ait
produit, et il obéit à la même règle que lui.

---

## Pour aller plus loin

**Les manuels livrés avec le programme.** Le manuel d'Emacs et le *Emacs Lisp
Reference Manual* sont installés avec lui et se lisent dans Emacs
(`C-h i`). Le second est l'endroit où « tout est un tampon » devient précis :
tampons, marqueurs, propriétés de texte, commandes interactives. Les manuels
de `tramp` et de `eglot` sont livrés de la même façon.

**Le manuel de magit.** Écrit par Jonas Bernoulli, livré avec le paquet. Lire
en particulier ce qu'il dit du dialogue avec le programme `git` : c'est la
documentation d'un client qui n'a aucun privilège sur ce qu'il pilote.

**L'article d'origine.** Richard Stallman, « EMACS : The Extensible,
Customizable Self-Documenting Display Editor », AI Memo 519a, MIT, 1981,
librement disponible. Il énonce l'extensibilité comme choix d'architecture, à
une date où l'éditeur ne tournait que sur des terminaux.

**La spécification du *Language Server Protocol*.** Sur
`microsoft.github.io/language-server-protocol`. À lire pour une raison
précise : voir à quoi ressemble un accord conçu pour être respecté par des
éditeurs rivaux, et constater que son transport par défaut est l'entrée et la
sortie standard d'un processus fils.

**Du côté de la chaîne.** La documentation de `git status --porcelain`, dans
`git-status(1)`, qui dit explicitement que ce format est destiné aux
programmes et restera stable ; et la description de l'option `--dired` dans le
manuel `info` de `coreutils`, qui est le seul endroit de ce chapitre où un
outil de la chaîne a bougé pour un client.

---

## Note de production

Ce chapitre est un brouillon. Il argumente, comme le précédent, mais il
s'appuie sur des mesures plutôt que sur des références, et ces mesures ont été
faites dans des conditions qu'il faut dire.

**Exécutés et vérifiés** dans l'environnement de rédaction : la chaîne de
version d'Emacs ; la trace des appels à `git` par `magit`, obtenue en pointant
`magit-git-executable` sur un script de journalisation, avec les deux réponses
citées, `f0fd48f` et la liste des chapitres en cours de relecture ; la
valeur de
`insert-directory-program` et la trace des appels à `ls` par `dired` ; le
nombre de méthodes `tramp` et les trois programmes cités ; le décompte des
cinquante-six commandes `eshell/` et la présence de `ls`, `cat`, `grep`,
`cd`, `echo`, `rm`, `du`, `diff` et `time` parmi elles ; les décomptes de
lignes de `term.el`, `eww.el` et `shr.el` ; la valeur de `term-term-name` et
l'existence du fichier `terminfo` `eterm-color` dans le répertoire de
données ; les décomptes de commandes et de fonctions ; le chargement de
`term`, `eshell`, `eww`, `dired`, `tramp`, `eglot`, `gnus` et `org` ; le
nombre d'entrées de `eglot-server-programs` et le contenu de l'entrée Rust ;
et les trois appels `emacsclient --eval` contre un Emacs lancé en service.

**Condition à déclarer, ou à corriger avant publication.** L'Emacs de mesure
n'est pas une installation ordinaire : le conteneur de rédaction n'a pas les
droits d'administration, et les paquets ont été téléchargés puis extraits dans
un préfixe privé, l'exécutable étant lancé avec `EMACSLOADPATH`, `EMACSDATA`,
`EMACSPATH` et `--dump-file` pointés sur ce préfixe. Les chiffres ne devraient
pas en dépendre, mais les chemins cités dans le chapitre ont été réécrits en
`/usr/share/emacs/30.2/…` pour la lecture. Soit on refait la série sur une
installation normale, soit on l'indique au lecteur.

**Donnés d'après la documentation**, non exécutés : tout ce qui concerne le
rendu graphique de la première section — images, polices proportionnelles,
tailles multiples, SVG, défilement au pixel. L'environnement de rédaction n'a
ni X ni Wayland, et Emacs n'y a tourné qu'en mode non interactif. Aucune copie
d'écran n'a été produite, et aucune interaction clavier n'a été exercée :
`eshell`, `eww`, `gnus`, `org` et `magit` ont été chargés, non utilisés.

**Points à vérifier** avant publication :

- que `magit` n'a plus aucun chemin d'accès à Git autre que le programme
  `git` — il a existé un support expérimental de `libgit2`, et
  l'affirmation du chapitre doit être exacte sur la version citée ;
- l'histoire de l'option `--dired` de GNU `ls` : la formulation « elle existe
  pour Emacs » est celle du manuel `coreutils`, à citer exactement ;
- le nombre de méthodes `tramp` et le nombre d'entrées de
  `eglot-server-programs`, qui varient d'une version à l'autre : reprendre les
  chiffres sur la version qui sera citée dans le livre. Tous deux revérifiés
  sur Emacs 30.2 au moment de la relecture : trente-sept et cinquante-deux,
  inchangés ;
- la sortie `git status --porcelain` citée dans la section *L'agent
  extérieur*, qui est l'état d'un répertoire de travail à un instant donné :
  la refaire juste avant publication, ou la remplacer par un dépôt d'exemple
  créé sur place ;
- la référence de l'AI Memo 519a de Stallman, titre et numéro exacts ;
- la date et l'état de la spécification du *Language Server Protocol*,
  pour les mêmes raisons que dans le chapitre précédent — le modèle qui a
  aidé à la rédaction a une connaissance arrêtée à mai 2026.

**Illustrations à produire :**

1. la mise en abîme de la première section : un cadre « application graphique
   GTK », dedans un cadre « tampon de texte », dedans un cadre « émulateur de
   terminal en Lisp », dedans un `bash` qui interroge `terminfo` et reçoit
   `eterm-color` ;
2. les deux moitiés d'Emacs côte à côte : à gauche les clients qui lancent un
   processus (`magit` → `git`, `dired` → `ls`, `tramp` → `ssh`, `eglot` →
   serveur de langage), à droite les réimplémentations (`eshell`, `eww`,
   `gnus`), avec la frontière du processus tracée au milieu ;
3. la loi de l'accord : un axe horizontal « largeur de la population », un axe
   vertical « richesse de l'accord soutenable », et les points placés —
   l'intérieur d'Emacs, le protocole de langage, le tube de texte.
