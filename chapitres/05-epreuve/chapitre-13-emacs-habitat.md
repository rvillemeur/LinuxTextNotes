# Chapitre 13 — Emacs : tout faire dans un seul programme

> Brouillon de rédaction. Ce fichier est la source de travail du chapitre ;
> la conversion vers `index.mom` (groff `-mom`) viendra ensuite.

Le chapitre précédent portait sur les modèles de langage qui pilotent une
machine par la ligne de commande. Celui-ci porte sur Emacs, un programme qui
repose lui aussi entièrement sur le texte, mais qui fait tout dans un seul
processus au lieu d'enchaîner des programmes séparés.

Emacs tient dans un seul processus et n'utilise qu'un seul langage. Tout ce
qu'il manipule est un tampon de texte, et presque tout ce qu'un utilisateur de
Linux fait avec une dizaine de programmes différents, Emacs sait le faire sans
en sortir : lire son courrier, naviguer sur le Web, gérer un dépôt Git, ouvrir
un fichier sur une machine distante, lancer un shell, compiler, déboguer. Il
devrait donc être un contre-exemple. La question de ce chapitre est de savoir
si Emacs fonctionne bien parce qu'il s'écarte du modèle de ce livre, ou parce
qu'il l'applique à une autre échelle.

Nous ne comparerons pas les éditeurs entre eux : savoir lequel est le meilleur
n'a aucun rapport avec cette question, et le chapitre *Codes de contrôle et
interfaces texte* a déjà étudié `vi` comme exemple du modèle composé. Nous
n'expliquerons pas non plus comment configurer Emacs, car la configuration
relève de l'usage et non de l'architecture : ce chapitre ne contient aucune
ligne de fichier d'initialisation. Enfin, nous ne passerons pas en revue tous
les modes : la liste est longue et vieillit vite, et trois cas examinés en
détail en apprennent davantage que cinquante simplement cités.

Nous traitons donc Emacs comme une architecture, au même titre que le shell de
la première partie ou la chaîne de composition de la quatrième, et nous lui
posons les mêmes questions qu'aux autres : sur quelles conventions reposent
ses composants, qui les respecte, et ce que coûte leur étendue.

Les mesures de ce chapitre ont été faites avec la version suivante :

```
GNU Emacs 30.2 (build 1, x86_64-redhat-linux-gnu, GTK+ Version 3.24.52,
cairo version 1.18.4)
```

et avec magit `4.2.0`. Les conditions exactes de ces mesures, et ce qui n'a
pas pu être vérifié, figurent dans la note de production en fin de chapitre.

---

## 13.1 Du terminal à l'application graphique

L'histoire d'Emacs commence là où s'arrête la troisième partie de ce livre.
Les raccourcis qu'on tape encore aujourd'hui, `Ctrl-N` pour la ligne suivante,
`Ctrl-P` pour la précédente, `Ctrl-A` pour le début de ligne, ne sont pas des
choix arbitraires. Ce sont des caractères de contrôle, ceux de la section
consacrée aux codes de contrôle, choisis à une époque où les claviers
n'avaient pas de flèches et où un éditeur ne pouvait recevoir d'un terminal
qu'un octet compris entre 0 et 31. Emacs est né dans le dispositif décrit au
chapitre *Du télétype au pseudo-terminal*, et son interface en garde la trace.

Il en est ensuite sorti. L'Emacs de 2026 est une application graphique : la
chaîne de version ci-dessus mentionne GTK et Cairo, c'est-à-dire la pile
qu'utilisent les applications de bureau. Il affiche des images, des polices
proportionnelles, des caractères de plusieurs tailles dans le même tampon, du
SVG, et fait défiler le texte au pixel près. Rien de tout cela n'est
accessible à un programme qui écrit dans un terminal.

Ce qui compte ici, c'est qu'il est devenu graphique **sans changer de
matière**. Une application graphique ordinaire remplace le texte par des
composants d'interface (un champ de saisie, une liste, un arbre), chacun avec
son propre modèle de données et sa propre façon d'être piloté. Emacs a fait
l'inverse : il a gardé le tampon de texte comme seule structure et ajouté une
couche de rendu par-dessus. Un tampon reste une suite de caractères, et des
propriétés de texte indiquent comment l'afficher. L'affichage peut être riche,
mais ce qu'on manipule reste simple.

On peut le vérifier. Dans un Emacs lancé sans configuration et en mode non
interactif, on peut demander le contenu de n'importe quel tampon, et on
obtient du texte :

```bash
emacsclient -s livre --eval \
  '(progn (find-file "/home/me/workspace/chapitres/STRUCTURE.md")
          (buffer-substring-no-properties 1 40))'
# "# Structure du livre\n\nOrdre de lecture "
```

Aucune commande équivalente n'existe pour une application de bureau ordinaire.
On ne peut pas lui demander sous forme de texte ce qu'elle affiche, parce que
ce qu'elle affiche n'a jamais été du texte. Nous y reviendrons dans la section
*Piloter Emacs de l'extérieur*, où cette propriété devient décisive.

### Un terminal dans l'éditeur

Emacs contient un émulateur de terminal écrit en Lisp. Le fichier qui
l'implémente compte 4774 lignes :

```bash
zcat /usr/share/emacs/30.2/lisp/term.el.gz | wc -l
# 4774
```

Ces 4774 lignes font exactement ce que décrit le chapitre *Codes de contrôle
et interfaces texte* : allouer un pseudo-terminal, lire le flux d'octets que
le programme fils y écrit, reconnaître les séquences d'échappement, déplacer
un curseur, gérer les couleurs et répondre aux requêtes du programme. On a
donc un émulateur de terminal, écrit dans le langage d'extension d'un éditeur,
qui tourne à l'intérieur d'une application graphique capable d'afficher des
polices proportionnelles.

Cet émulateur respecte le mécanisme jusqu'au bout. Un programme lancé dans ce
terminal interroge `terminfo` pour connaître les capacités de son terminal,
selon la procédure décrite dans la section consacrée aux bases de données de
capacités. Emacs lui répond :

```bash
emacs -Q --batch \
  --eval '(progn (require (quote term)) (princ term-term-name))'
# eterm-color
```

Il existe donc une entrée `terminfo` nommée `eterm-color`, fournie par Emacs
lui-même dans son répertoire de données :

```bash
ls /usr/share/emacs/30.2/etc/e/eterm-color
# /usr/share/emacs/30.2/etc/e/eterm-color
```

Emacs ne se fait pas passer pour un `xterm`. Il a écrit sa propre description
de terminal et l'a publiée par le mécanisme public que tout le monde utilise,
pour que les programmes qui tournent dedans découvrent ses capacités réelles
sans savoir qu'ils communiquent avec du Lisp. C'est l'affirmation 2 du
chapitre précédent (pas d'accès réservé), appliquée en sens inverse : cette
fois, c'est le nouveau venu qui se rend interrogeable par les anciens
programmes.

La boucle est ainsi bouclée. L'environnement texte (terminal, shell, ligne de
commande, interfaces en mode caractère) a produit une application qui traite
le texte mieux que lui, qui est devenue graphique, et qui reconstruit en
elle-même le terminal dont elle est issue, en se déclarant dans le même
registre public que lui.

---

## 13.2 Trois clients d'outils extérieurs : magit, dired, tramp

Trois composants d'Emacs comptent parmi les meilleurs clients des outils
qu'ils pilotent, et aucun des trois n'a demandé la moindre modification à ces
outils. Ce sont les meilleures illustrations de l'affirmation 1 du chapitre
précédent, la composition sans accord préalable, et elles ne viennent pas d'un
script de quinze lignes mais d'applications complètes que des milliers de
personnes utilisent chaque jour.

### magit et le programme git

`magit` est une interface complète pour Git : état du dépôt, index modifiable
ligne par ligne, historique, branches, remisage, rebasage interactif. Beaucoup
de ses utilisateurs ne tapent plus jamais de commande `git` à la main.
Pourtant, `magit` ne contient aucune bibliothèque Git. Il ne lit pas le format
des objets, ne connaît pas la structure du répertoire `.git` et n'est lié à
aucun code du projet Git. Il lance le programme `git` et lit ce que celui-ci
écrit sur sa sortie standard.

On peut le vérifier en remplaçant, dans l'Emacs de mesure, le chemin du
programme `git` par un script qui enregistre ses arguments avant de passer la
main au vrai `git` :

```bash
cat > /tmp/trace/git <<'EOF'
#!/bin/bash
printf '%s\n' "$*" >> /tmp/trace/calls.log
exec /usr/bin/git "$@"
EOF
chmod +x /tmp/trace/git
```

puis en demandant à `magit` deux informations simples sur le dépôt de ce livre
:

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
dépôt du livre, et les fichiers signalés comme modifiés sont bien les
chapitres en cours de relecture le jour de la mesure, le fichier non suivi
étant le plan de cette relecture. La seconde réponse change donc à chaque
exécution, puisqu'elle reflète l'état du répertoire de travail. Le journal du
script montre par où ces réponses sont passées :

```
--no-pager --literal-pathspecs -c core.preloadindex=true
  -c log.showSignature=false -c color.ui=false -c color.diff=false
  rev-parse --short HEAD
--no-pager --literal-pathspecs -c core.preloadindex=true
  -c log.showSignature=false -c color.ui=false -c color.diff=false
  status --porcelain
```

On voit deux exécutions du programme `git`, avec des arguments en clair, et
deux sorties lues comme du texte. Rien d'autre.

Les options méritent qu'on s'y arrête. `--no-pager` désactive la pagination,
`color.ui=false` et `color.diff=false` désactivent la couleur,
`--literal-pathspecs` désactive l'interprétation des caractères spéciaux dans
les chemins. Le client commence donc par demander à `git` une sortie **encore
plus simple** : sans mise en forme, sans couleur, sans interprétation des
arguments. Il demande ensuite `status --porcelain`, la variante de sortie que
Git garantit stable pour les programmes, contrairement à la sortie destinée
aux humains, qui peut changer d'une version à l'autre.

Chacun des deux côtés fait sa part. Git publie une sortie simple, stable et
documentée, et s'engage à ne pas la modifier. `magit` la demande explicitement
et refuse toute mise en forme. Les deux projets n'ont rien négocié entre eux :
ils s'appuient sur un format publié d'un côté et respecté de l'autre, sans
avoir besoin de se connaître. L'interface la plus utilisée de Git après la
ligne de commande est ainsi écrite dans le langage d'extension d'un éditeur,
par des gens extérieurs au projet Git, et elle n'a jamais exigé la moindre
modification de Git.

### dired et l'option `--dired` de ls

`dired` est le gestionnaire de fichiers d'Emacs : un tampon de texte qui
contient le listage d'un répertoire, dans lequel on peut se déplacer, marquer,
renommer, copier et supprimer des fichiers. Emacs dispose des fonctions
nécessaires pour lire lui-même le contenu d'un répertoire, mais sur un système
GNU, il ne s'en sert pas :

```bash
emacs -Q --batch --eval '(princ insert-directory-program)'
# ls
```

Le même procédé de traçage que pour `magit`, appliqué cette fois à `ls`,
montre ce que demande `dired` quand on lui fait ouvrir un répertoire :

```
--dired -N
--dired -N -al -- /home/me/workspace/chapitres/05-epreuve/
```

Le listage affiché dans le tampon est donc la sortie brute de `/usr/bin/ls`.
Les options sont celles présentées dans la deuxième partie de ce livre : `-al`
pour le format long avec les fichiers cachés, `-N` pour ne pas échapper les
noms, et `--` pour marquer la fin des options.

Reste l'option `--dired`, la seule exception relevée dans ce chapitre. Elle
ajoute à la fin du listage une ligne de commentaire qui donne la position
exacte de chaque nom de fichier dans le texte, pour qu'un programme n'ait pas
à les retrouver par analyse. Elle existe dans GNU `coreutils` pour Emacs,
comme son nom l'indique. C'est donc un cas où un outil de la chaîne a été
modifié pour un client, une entorse à l'affirmation 1.

Cette entorse reste modeste. Elle ajoute une ligne à la fin d'une sortie
existante sans rien changer au reste ; un programme qui ignore cette ligne
fonctionne comme avant ; et `dired` fonctionne aussi sans elle, moins vite et
moins sûrement avec des noms de fichiers inhabituels. Une interface typée
n'offre pas cette souplesse : on ne peut pas y ajouter un champ sans
recompiler les deux côtés. C'est toute la différence entre étendre un format
texte et faire évoluer un type public.

### tramp et les fichiers distants

`tramp` permet d'ouvrir, de modifier et d'enregistrer un fichier situé sur une
autre machine comme s'il était local, avec la complétion des chemins,
l'exécution de commandes distantes, `dired` et `magit` à distance. L'Emacs de
mesure connaît trente-sept méthodes d'accès :

```bash
emacs -Q --batch --eval \
  '(progn (require (quote tramp)) (princ (length tramp-methods)))'
# 37
```

parmi lesquelles `adb`, `davs`, `docker`, `ftp`, `kubernetes`, `mtp`,
`nextcloud`, `plink`, `rsync`, `scp`, `ssh` et `sudo`. Chacune est définie par
les programmes qu'elle lance :

| méthode | programme |
|---|---|
| `ssh` | `ssh` |
| `scp` | `scp` |
| `rsync` | `rsync` |

Il n'existe donc ni protocole propre à Emacs ni service à installer sur la
machine distante. `tramp` ouvre une session avec les outils présentés dans la
deuxième partie, puis pilote un shell POSIX à l'autre bout. La seule exigence
est que la machine distante dispose d'un shell et des commandes habituelles,
ce que la section consacrée aux filtres appelait l'interface commune.

L'affirmation 2 devient ici une fonctionnalité. Comme il n'existe pas d'accès
réservé, une machine accessible par `ssh` peut être entièrement pilotée, et un
éditeur peut présenter ses fichiers comme locaux sans qu'elle s'en aperçoive.
Il en va de même pour un conteneur, un pod Kubernetes ou un téléphone branché
en USB : chaque fois, un programme en ligne de commande existait déjà, et
`tramp` s'y est raccordé.

### Ce que les trois cas ont en commun

Les trois composants les plus réussis d'Emacs ont la même structure : un
client en Lisp, un programme extérieur lancé comme processus fils, et une
convention simple et publique entre les deux. Aucun ne réimplémente l'outil
qu'il pilote, et aucun n'a demandé la coopération de l'autre projet, à
l'exception d'une ligne de commentaire dans la sortie de `ls`. Ce sont
justement ceux qu'on dit meilleurs que l'outil d'origine.

---

## 13.3 Les réimplémentations : eshell, eww, gnus

L'autre moitié d'Emacs ne s'appuie sur aucun programme extérieur : elle
réimplémente.

### eshell, un shell écrit en Lisp

`eshell` n'est ni un émulateur de terminal, ni `bash` lancé dans un tampon.
C'est un interpréteur de commandes écrit en Lisp, avec ses propres commandes
internes. Dans l'Emacs de mesure, cinquante-six commandes portent un nom de la
forme `eshell/`*nom* : elles sont implémentées en Lisp au lieu d'être
déléguées au programme du même nom.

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

Le passage par `eshell-modules-list` a une raison : il charge exactement les
modules d'une session `eshell` réelle. Charger `eshell` seul ne donnerait que
six commandes, et charger tous les fichiers `em-*` du répertoire en donnerait
soixante-neuf, dont `sudo` et `doas`, que personne n'active par défaut. Le
chiffre dépend de ce qu'on charge, et la session réelle est la bonne
référence.

On y trouve `ls`, `cat`, `grep`, `cd`, `echo`, `rm`, `du`, `diff` et `time` :
les commandes des chapitres *Le texte, les filtres et les motifs* et *`grep`,
`sed` et `awk`*, réécrites en Lisp.

Ce choix a de bonnes raisons. Une commande en Lisp n'a pas besoin de processus
fils et s'exécute donc rapidement ; elle fonctionne de la même façon sur un
système qui n'a pas ces programmes ; surtout, elle peut produire autre chose
que des octets, car dans `eshell` la sortie d'une commande peut être une liste
Lisp. C'est exactement ce qu'examinait la section *Texte contre objets : la
comparaison honnête* : un tube typé, où la structure n'est pas perdue puis
reconstruite. `eshell` en est une réalisation complète, dans le seul cadre où
elle est possible : un seul processus et un seul langage.

Le coût est bien celui qu'annonçait cette section, et il est double. D'abord,
`eshell/ls` n'est pas `ls` : il prend en charge les options courantes mais pas
les autres, ne connaît pas `--dired`, et se comporte dans les cas limites
comme son auteur l'a décidé. Ce que le lecteur a appris sur `ls` dans la
deuxième partie ne vaut donc qu'approximativement dans `eshell`. Ensuite,
chaque réimplémentation oblige à suivre l'original : les options que
`coreutils` ajoutera et les comportements qu'il corrigera devront être repris
ici, faute de quoi l'écart se creusera. Cinquante-six commandes, cela fait
cinquante-six engagements de ce genre.

### eww et shr, un navigateur en Lisp

`eww` affiche des pages Web dans un tampon, et le rendu HTML proprement dit
est assuré par `shr`. Les deux fichiers comptent ensemble près de six mille
lignes :

```bash
zcat /usr/share/emacs/30.2/lisp/net/eww.el.gz | wc -l   # 2937
zcat /usr/share/emacs/30.2/lisp/net/shr.el.gz | wc -l   # 2861
```

Sur cette distribution, les sources Lisp sont livrées compressées, d'où le
`zcat` : `wc -l` sur le fichier `.el` échouerait, car il n'existe pas sous ce
nom.

Ces six mille lignes de Lisp donnent un navigateur qui ne gère ni l'ensemble
de CSS ni JavaScript, et qui n'affichera jamais une application Web. Pour lire
une page de documentation, il est excellent : le texte arrive dans un tampon,
et les outils de recherche, de copie et d'annotation d'Emacs s'y appliquent.
Pour le Web de 2026, il n'est pas utilisable, et l'écart avec un vrai moteur
de rendu ne se réduira pas.

### gnus et org

`gnus` lit le courrier et les forums. `org` est un format de notes, de plans,
de listes de tâches et de documents, avec son propre langage de balisage et
ses propres outils d'export. Ce sont deux logiciels importants, et `org` est
sans doute la raison la plus souvent citée d'utiliser Emacs.

`org` est un cas particulier, car il relève des deux catégories. C'est une
réimplémentation : un format de balisage et un moteur d'export de plus, alors
que la quatrième partie de ce livre présente une chaîne de composition qui
existait déjà. Mais ce qu'il produit est un fichier texte, lisible ligne par
ligne, versionnable, et qu'on peut traiter avec `grep`, `sed` et `awk` comme
n'importe quel autre. Un fichier `org` reste compréhensible sans Emacs, et les
outils de la chaîne peuvent le lire. Emacs a donc produit un format qui
appartient à la chaîne, et c'est pour cette raison que `org` s'est diffusé
hors d'Emacs, dans des outils qui n'ont aucun lien avec lui.

Une réimplémentation se juge donc moins à ce qu'elle remplace qu'à ce qu'elle
laisse à l'extérieur. `org` laisse un fichier texte ; `eshell` produit une
liste Lisp qui ne sort pas du processus.

### Les dimensions de l'intérieur

Un dernier chiffre donne la taille de l'ensemble. Dans un Emacs lancé sans
configuration, avant le chargement de tout paquet, on compte déjà huit mille
sept cent soixante-dix-neuf fonctions définies et trois mille quarante-neuf
commandes nommées :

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

Ce chiffre fait la force d'Emacs, mais c'est aussi de lui que vient le
problème examiné dans la section suivante.

---

## 13.4 Deux modèles : la chaîne d'outils et le programme unique

Les deux sections précédentes ont décrit deux façons de travailler sur du
texte, qu'il faut maintenant distinguer précisément.

**La chaîne** est le modèle des quatre premières parties de ce livre : des
processus séparés, qui ne partagent pas de mémoire, ne connaissent pas les
noms internes les uns des autres et communiquent par des octets. Les
conventions entre deux programmes de la chaîne sont minimales : des lignes de
texte sur la sortie standard, un code de retour, quelques règles sur les
séparateurs. Tout le reste est privé, et un programme peut être entièrement
réécrit dans un autre langage sans que ses voisins s'en aperçoivent.

**Le programme unique** est le modèle d'Emacs : un seul processus, un seul
langage, une mémoire partagée par tout le code chargé. Les conventions y sont
très étendues : elles couvrent les tampons, les marqueurs, les propriétés de
texte, les tables d'association des touches, les crochets (*hooks*), les
variables locales, et les quelque neuf mille fonctions comptées plus haut.
Tout code chargé voit tout et peut tout modifier pendant l'exécution.

Ces conventions étendues apportent des avantages réels, et ce sont eux qui
expliquent les réimplémentations : une seule façon de se déplacer dans
n'importe quel tampon, une seule recherche, qui fonctionne dans le courrier
comme dans le code, une seule commande d'annulation. On peut aussi inspecter
et modifier l'état du programme pendant qu'il tourne, sans le redémarrer, et
écrire en trois lignes une fonction qui combine deux fonctionnalités que
personne n'avait prévu de combiner. La chaîne n'offre rien de tel : deux
processus n'ont aucune raison de se comporter de la même façon, et chaque
outil a sa propre idée de la recherche.

Ces avantages ont toutefois une condition, que l'on peut énoncer ainsi :

> Plus une convention concerne de participants, plus elle doit être minimale.

Une convention riche, qui suppose de connaître les noms, les structures et
l'état interne, n'est tenable qu'au sein d'un ensemble restreint et cohérent :
un seul programme, un seul langage, une communauté qui lit le même code et
accepte de le suivre quand il change. Dès que cet ensemble s'élargit à
plusieurs langages, plusieurs époques et des auteurs qui ne se parlent pas, la
convention doit se simplifier, parce que plus personne ne peut garantir qu'une
structure partagée restera valable. À l'échelle d'un système entier, la seule
convention durable est celle qui ne suppose presque rien : des octets, des
lignes, un code de retour.

Emacs ne contredit pas cette règle, il l'illustre de deux façons.

D'abord dans ses échanges avec l'extérieur. Là où il dépend d'autres
programmes (`magit`, `dired`, `tramp`), il choisit la convention la plus
simple disponible, et va jusqu'à demander à `git` une sortie encore plus
simple. Ce sont ses composants les plus solides, et les seuls qui n'ont aucun
travail de mise à jour à faire quand l'outil qu'ils pilotent évolue.

Ensuite à l'intérieur. Les neuf mille fonctions ne forment pas un ensemble
désordonné : Emacs a lui-même une interface interne simple, et c'est elle qui
le rend extensible. Tout ce qu'on manipule est un tampon de texte, et toute
action est une commande nommée, qu'on peut appeler par son nom. Ces deux
règles sont de même nature que « tout est un fichier » et « tout communique
par des octets » : une matière unique et une façon unique d'appeler. Une
commande qui trie des lignes trie aussi bien celles d'un listage de répertoire
que celles d'un courrier, parce que les deux sont des tampons. Emacs applique
donc le principe de ce livre à un niveau supérieur, avec d'autres briques :
des tampons au lieu de fichiers, des appels de fonction au lieu de processus.

C'est pourquoi Emacs n'est pas le contre-exemple qu'il paraît être. Ce n'est
pas un modèle concurrent du modèle Unix, mais le même principe appliqué à un
ensemble plus petit, où une convention plus riche reste tenable. Les deux
modèles s'articulent bien quand la séparation entre l'intérieur et l'extérieur
est respectée, et se gênent quand Emacs réécrit ce qui existait déjà à
l'extérieur.

Il reste à examiner cette règle depuis l'extérieur d'Emacs.

---

## 13.5 Piloter Emacs de l'extérieur

Un programme extérieur peut-il piloter Emacs ?

Oui, et le mécanisme est public. Un Emacs lancé en mode serveur écoute sur une
socket, et le programme `emacsclient` lui envoie des expressions à évaluer.
L'Emacs de mesure a été lancé ainsi, puis interrogé depuis un shell ordinaire
:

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

La première réponse montre que le canal fonctionne, la deuxième que l'état
interne peut être interrogé de l'extérieur. La troisième indique que trois
mille cinquante-cinq commandes de ce processus ont un nom : on peut donc les
lister et les appeler par leur nom depuis l'extérieur, sans souris, sans
fenêtre et sans écran.

C'est six de plus que les trois mille quarante-neuf comptées plus haut, car un
Emacs lancé en mode serveur charge `server.el` et ses dépendances. L'écart
mesure ce que coûte le fait d'être joignable.

C'est beaucoup plus que ce qu'offre une application de bureau ordinaire, et
cela vient directement du choix de la matière : comme tout est du texte dans
un tampon, l'état est lisible ; comme toute action est une commande nommée,
elle peut être déclenchée. Un agent logiciel qui travaille dans Emacs peut
donc voir ce que voit l'utilisateur et faire ce qu'il ferait. Pour le lecteur
du chapitre précédent, c'est la propriété qui compte : ce qui se passe peut
être inspecté et tracé, et un humain peut relire ce qu'une machine a fait.

Il faut cependant regarder la nature de ce canal, car la règle de la section
précédente s'y applique pleinement. Le point d'entrée d'Emacs n'a rien de
simple : il consiste à « évaluer une expression Lisp dans le processus ». Pour
s'en servir utilement, il faut connaître le langage, le nom des fonctions, la
forme de l'état interne, et savoir dans quel tampon on se trouve. La
convention est aussi étendue que le programme lui-même.

Pour piloter `git`, en revanche, il suffit de savoir écrire des arguments et
lire des lignes ; la sortie `--porcelain` est documentée et garantie stable,
si bien que la convention est restreinte, publique et versionnée. Pour piloter
Emacs, il faut connaître son fonctionnement interne. N'importe qui peut
respecter la première convention, y compris un programme écrit vingt ans plus
tard ; seul un habitué d'Emacs peut respecter le second.

Il n'existe pas de solution intermédiaire. Emacs ne propose pas, à côté de
`emacsclient --eval`, un petit jeu d'opérations simples et stables qu'un outil
extérieur pourrait apprendre en une page. Le seul point d'entrée donne accès à
tout : évaluer du code arbitraire dans le processus. C'est ce qui le rend si
puissant pour qui sait s'en servir, et si difficile à traiter comme une
dépendance. Un programme qui pilote Emacs à partir de son fonctionnement
interne vieillit au rythme de ce fonctionnement, et aucune garantie de
stabilité ne le protège.

On retrouve donc, vue de l'extérieur, la même asymétrie qu'à l'intérieur.
Emacs donne un pouvoir maximal à qui accepte d'apprendre sa langue, et un
pouvoir limité aux autres. La chaîne donne un pouvoir modeste mais immédiat à
tout le monde, sans rien exiger d'autre que de savoir écrire des octets. Les
deux interfaces ne se distinguent pas par leur qualité mais par l'étendue des
conventions qu'elles supposent, et chacune convient à son propre cadre.

---

## 13.6 eglot et les serveurs de langage

Un dernier fait est le plus parlant, car il concerne la fonctionnalité la plus
importante ajoutée à Emacs depuis dix ans.

Comprendre un langage de programmation, c'est-à-dire compléter un nom, trouver
une définition, renommer une variable partout ou signaler une erreur de type,
a longtemps été dans Emacs le travail des modes majeurs, donc du Lisp. C'était
l'approche interne : réimplémenter l'analyse dans Emacs, langage par langage.
Elle a donné des résultats honorables, mais au prix d'un énorme travail de
maintenance, car un analyseur doit suivre l'évolution de son langage.

Ce n'est plus l'approche suivie. Emacs 30 contient `eglot`, un client du
*Language Server Protocol*, et c'est désormais par lui que passe l'analyse du
code. `eglot` connaît cinquante-deux définitions de serveurs :

```bash
emacs -Q --batch --eval \
  '(progn (require (quote eglot)) (princ (length eglot-server-programs)))'
# 52
```

Chaque définition désigne un **programme extérieur**. Pour Rust, c'est
`rust-analyzer` ; pour Python, le premier exécutable trouvé parmi `pylsp`,
`basedpyright-langserver --stdio`, `pyright-langserver --stdio` et `ruff
server`. Emacs lance ce programme comme processus fils, lui écrit sur son
entrée standard et lit ses réponses sur sa sortie standard. Les messages sont
au format JSON-RPC.

Le nom de l'option est explicite : `--stdio`. Le serveur de langage propose
une option pour communiquer par les descripteurs 0 et 1, et c'est celle
qu'utilise le client.

Face à un besoin vraiment nouveau et coûteux, Emacs n'a donc pas réimplémenté
une fois de plus. Il a ouvert un tube vers un processus fils, exactement comme
le shell de la première partie, et utilise avec lui une convention simple,
publique et écrite, que des dizaines d'éditeurs différents respectent. La
fonctionnalité la plus riche est passée par le canal le plus simple.

C'est aussi le canal que le chapitre précédent décrivait pour les agents : un
processus enfant, des tubes, des messages structurés. Et c'est la forme que la
section *Texte contre objets : la comparaison honnête* constatait avec
l'arrivée de JSON : quand une structure doit circuler, elle passe par le tube,
sous forme de texte. Trois besoins sans rapport entre eux (un éditeur qui veut
comprendre du code, un outil en ligne de commande qui veut transmettre un
objet au suivant, un agent qui veut appeler des outils) ont abouti à la même
solution, sans qu'aucun ait eu besoin d'un nouveau mécanisme du système
d'exploitation.

### Bilan

La question posée au début du chapitre était de savoir si Emacs fonctionne
bien parce qu'il s'écarte du modèle de ce livre, ou parce qu'il l'applique à
une autre échelle. Les mesures donnent une réponse assez nette.

Emacs est solide là où il garde des conventions simples avec l'extérieur.
`magit`, `dired` et `tramp` sont ses composants les plus fiables, ils ne
réimplémentent rien, et l'un d'eux est devenu la meilleure interface de
l'outil qu'il pilote sans que cet outil ait eu à changer.

Emacs coûte cher là où il remplace l'extérieur par du Lisp. `eshell` et `eww`
fonctionnent bien à l'intérieur mais imposent un suivi permanent :
cinquante-six commandes à maintenir, six mille lignes pour un rendu qui ne
rattrapera pas le Web. Ce qu'on gagne en cohérence à l'intérieur se paie en
maintenance dans les échanges avec l'extérieur.

À l'intérieur, Emacs applique le principe de ce livre avec d'autres briques :
une matière unique, le tampon de texte, et une façon unique d'appeler, la
commande nommée. C'est le même principe dans un ensemble plus petit, où une
convention plus riche reste tenable.

Et quand il a eu besoin de quelque chose de vraiment nouveau, il a ouvert un
tube.

Ce chapitre ne remet donc pas en cause le point de vue de ce livre, il le
précise : ce qui compte n'est pas la séparation des processus, mais la
simplicité des conventions, rapportée au nombre de participants qui doivent
les respecter. Emacs est l'environnement le plus complet que le monde du texte
ait produit, et il obéit à la même règle.

---

## Pour aller plus loin

**Les manuels livrés avec le programme.** Le manuel d'Emacs et l'*Emacs Lisp
Reference Manual* sont installés avec lui et se lisent dans Emacs (`C-h i`).
Le second décrit précisément ce que recouvre « tout est un tampon » : tampons,
marqueurs, propriétés de texte, commandes interactives. Les manuels de `tramp`
et d'`eglot` sont livrés de la même façon.

**Le manuel de magit.** Écrit par Jonas Bernoulli et livré avec le paquet.
Lire en particulier ce qu'il dit du dialogue avec le programme `git` : c'est
la documentation d'un client qui n'a aucun privilège sur l'outil qu'il pilote.

**L'article d'origine.** Richard Stallman, « EMACS : The Extensible,
Customizable Self-Documenting Display Editor », AI Memo 519a, MIT, 1981,
disponible librement. Il présente l'extensibilité comme un choix
d'architecture, à une époque où l'éditeur ne tournait que sur des terminaux.

**La spécification du *Language Server Protocol*.** Sur
`microsoft.github.io/language-server-protocol`. Elle montre à quoi ressemble
une convention conçue pour être respectée par des éditeurs concurrents, et son
transport par défaut est l'entrée et la sortie standard d'un processus fils.

**Du côté de la chaîne.** La documentation de `git status --porcelain`, dans
`git-status(1)`, qui précise que ce format est destiné aux programmes et
restera stable ; et la description de l'option `--dired` dans le manuel `info`
de `coreutils`, seul cas de ce chapitre où un outil de la chaîne a été modifié
pour un client.

---

## Note de production

Ce chapitre est un brouillon. Comme le précédent, il argumente, mais il
s'appuie sur des mesures plutôt que sur des références, et ces mesures ont été
faites dans des conditions qu'il faut préciser.

**Exécutés et vérifiés** dans l'environnement de rédaction : la chaîne de
version d'Emacs ; la trace des appels à `git` par `magit`, obtenue en pointant
`magit-git-executable` sur un script de journalisation, avec les deux réponses
citées, `f0fd48f` et la liste des chapitres en cours de relecture ; la valeur de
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
rendu graphique de la première section : images, polices proportionnelles,
tailles multiples, SVG, défilement au pixel. L'environnement de rédaction n'a
ni X ni Wayland, et Emacs n'y a tourné qu'en mode non interactif. Aucune capture
d'écran n'a été produite, et aucune interaction clavier n'a été exercée :
`eshell`, `eww`, `gnus`, `org` et `magit` ont été chargés, non utilisés.

**Points à vérifier** avant publication :

- que `magit` n'a plus aucun chemin d'accès à Git autre que le programme
  `git` : il a existé un support expérimental de `libgit2`, et
  l'affirmation du chapitre doit être exacte sur la version citée ;
- l'histoire de l'option `--dired` de GNU `ls` : la formulation « elle existe
  pour Emacs » est celle du manuel `coreutils`, à citer exactement ;
- le nombre de méthodes `tramp` et le nombre d'entrées de
  `eglot-server-programs`, qui varient d'une version à l'autre : reprendre les
  chiffres sur la version qui sera citée dans le livre. Tous deux revérifiés
  sur Emacs 30.2 au moment de la relecture : trente-sept et cinquante-deux,
  inchangés ;
- la sortie `git status --porcelain` citée dans la section *magit et le
  programme git*, qui est l'état d'un répertoire de travail à un instant donné :
  la refaire juste avant publication, ou la remplacer par un dépôt d'exemple
  créé sur place ;
- la référence de l'AI Memo 519a de Stallman, titre et numéro exacts ;
- la date et l'état de la spécification du *Language Server Protocol*,
  pour les mêmes raisons que dans le chapitre précédent ; le modèle qui a
  aidé à la rédaction a une connaissance arrêtée à mai 2026.

**Illustrations à produire :**

1. l'emboîtement décrit dans la première section : un cadre « application
   graphique GTK », dedans un cadre « tampon de texte », dedans un cadre «
   émulateur de terminal en Lisp », dedans un `bash` qui interroge `terminfo`
   et reçoit `eterm-color` ;
2. les deux moitiés d'Emacs côte à côte : à gauche les clients qui lancent un
   processus (`magit` → `git`, `dired` → `ls`, `tramp` → `ssh`, `eglot` →
   serveur de langage), à droite les réimplémentations (`eshell`, `eww`,
   `gnus`), avec la limite du processus tracée au milieu ;
3. la règle des conventions : un axe horizontal « largeur de la population »,
   un axe vertical « richesse de la convention tenable », et les points placés
   : l'intérieur d'Emacs, le protocole de langage, le tube de texte.