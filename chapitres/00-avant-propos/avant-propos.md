# Avant-propos

> Brouillon de rédaction. Ce fichier est la source de travail de
> l'avant-propos ; la conversion vers `index.mom` (groff `-mom`) viendra
> ensuite.

---

Quand vous ouvrez un terminal, le programme qui vous répond est un programme
ordinaire. Il tourne avec vos droits, et il se contente de transformer les
lignes que vous tapez en processus. Autour de lui, quelques centaines d'autres
programmes, écrits sans se connaître, s'enchaînent en se passant des octets.
En dessous se trouve une pile de pilotes héritée des téléscripteurs des
années soixante. À côté, un système de composition typographique de 1973 met
encore des livres en page, celui-ci par exemple.

Les plus anciens de ces outils ont cinquante ans, et ils en portent les
traces : un espace dans un nom de fichier suffit à casser un script naïf, un
pipeline cache par défaut l'échec de ses premières commandes, et le terminal
garde des réglages conçus pour des machines électromécaniques. Ils restent
pourtant au cœur du travail quotidien sur Linux. De nouveaux outils
continuent d'y arriver, comme `jq` en 2012 ou les agents logiciels depuis
2024, et ils y entrent tous de la même façon : en lisant l'entrée standard et
en écrivant sur la sortie standard.

Personne n'a conçu tout cela de zéro. Cet environnement s'est formé en plus
de cinquante ans, par l'ajout de commandes écrites par des centaines
d'auteurs, sur des systèmes différents, sans plan d'ensemble. Il garde pourtant une cohérence
remarquable : une commande écrite en 2020 se combine avec une commande de
1979 sans que l'une sache rien de l'autre. Cette cohérence tient à quelques
principes adoptés dans les premières années d'Unix et respectés depuis : tout
est fichier, le texte sert de format commun, et de petits programmes se
combinent par des tubes. Chaque nouvelle commande a dû s'accorder avec celles
qui existaient déjà, et celles qui ne le faisaient pas sont restées à l'écart.

Ce livre explique comment fonctionne cet environnement, couche par couche, et
pourquoi il est toujours vivant.

## Pourquoi un livre de plus

Ce livre est né d'une curiosité. Je travaillais dans `vim` et `tmux`, et j'ai
voulu comprendre ce qui se passait en dessous : pourquoi `Ctrl-C` arrête une
commande, comment `tmux` garde une session en vie après une déconnexion, ce
que reçoit réellement un programme quand on tape une touche. En démontant le
terminal couche par couche, j'ai trouvé la cohérence décrite plus haut, et
j'ai voulu suivre ce fil à travers tout l'environnement.

J'aurais aimé lire ce livre il y a vingt-cinq ans, et je ne l'ai pas trouvé.
Les ouvrages sur le sujet existaient, mais chacun n'en couvrait qu'une
partie.

*The Unix Programming Environment*, de Brian Kernighan et Rob Pike (1984),
présente le shell, les filtres, `sed`, `awk` et la composition avec troff,
mais laisse de côté le terminal. *Unix Text Processing*, de Dale Dougherty et
Tim O'Reilly (1987), reste la référence sur la chaîne qui mène du texte au
document imprimé, sans s'intéresser au terminal non plus. *The Art of Unix
Programming*, d'Eric Raymond (2003), défend une idée proche de celle de ce
livre, mais avec peu de pratique. *Advanced Programming in the UNIX
Environment* (Stevens et Rago) et *The Linux Programming Interface* (Michael
Kerrisk) décrivent le terminal avec une grande précision, mais du point de vue
du programmeur C qui appelle `tcsetattr()`.

Les livres destinés aux utilisateurs s'arrêtent à « tapez `Ctrl-C` », et les
livres de programmation système commencent à `struct termios`. Il manque
entre les deux le niveau où `Ctrl-C` est un caractère reconnu par une
discipline de ligne, qui envoie un signal à un groupe de processus. C'est ce
niveau qui explique le contrôle des tâches, l'existence de `stty`, et le fait
qu'un même programme ne se comporte pas de la même façon selon qu'il écrit
dans un terminal ou dans un tube. J'ai essayé de combler ce manque, et de
montrer en plus ce que l'environnement est devenu depuis que des modèles de
langage pilotent des machines en ligne de commande, ce qu'aucun des ouvrages
cités ne pouvait encore traiter.

## À qui ce livre s'adresse

Ce livre s'adresse à un lecteur déjà à l'aise avec la ligne de commande, qui
veut rafraîchir ses connaissances, combler les trous d'un apprentissage fait
sur le tas, ou avoir une vue d'ensemble de ces outils et de la façon dont ils
s'articulent. Je suppose qu'il se sert déjà d'un shell et d'un éditeur de
texte. Il n'est pas nécessaire de connaître le C : les rares passages qui
descendent jusqu'aux appels système les expliquent sur place.

Le livre ne remplace pas les pages de manuel, qu'il apprend au contraire à
lire, et il ne liste pas toutes les options des commandes : je n'ai retenu
que les plus utiles et celles qui éclairent le fonctionnement. Ses tableaux
peuvent servir d'aide-mémoire. Ce n'est pas un guide d'administration
système, ni un cours sur une distribution particulière. Les exemples sont
faits pour être tapés, et je vous encourage à les essayer plutôt qu'à me
croire sur parole.

## Organisation du livre

Le livre compte cinq parties, treize chapitres, une conclusion et deux
annexes. Les parties suivent les couches de l'environnement, mais chaque
chapitre peut se lire seul.

**Partie I — Le shell.** *Le shell et la session* décrit ce qui précède
l'exécution d'une commande : la session, l'environnement, la ligne tapée, la
recherche du programme et les expansions. *Redirections et tubes* explique
comment se branchent les entrées et les sorties, le mécanisme sur lequel
repose tout le reste du livre, et pourquoi les pipelines sont fragiles.
*Processus, orchestration et signaux* décrit ce qui se passe une fois la
commande lancée, et ce que bash fait mal.

**Partie II — Les outils en ligne de commande.** *Le texte, les filtres et les
motifs* présente les conventions communes à ces programmes et les expressions
régulières. *`grep`, `sed` et `awk`* traite des trois outils qui font
l'essentiel du travail sur le texte. *Fichiers et formats* aborde les
données qui ne sont pas du texte et les outils qui lisent les formats
structurés. *Piloter le système* montre jusqu'où la ligne de commande
permet de commander la machine, et où elle s'arrête.

**Partie III — Le terminal.** *Du télétype au pseudo-terminal* retrace
l'histoire du terminal, puis décrit la pile du noyau et ce qu'elle ajoute aux
octets : sessions, groupes de processus, signaux. *Codes de contrôle et
interfaces texte* explique comment on positionne le texte à l'écran et étudie
`vi`.

**Partie IV — groff.** *Composer avec groff* montre ce que l'outil produit
aujourd'hui, d'où il vient et comment on s'en sert. *La chaîne de
composition autour de groff* décrit les préprocesseurs, le dessin et les
programmes qui produisent ce livre, puis compare groff aux autres outils de
composition en 2026.

**Partie V — Un environnement qui évolue.** *L'environnement texte
aujourd'hui* montre comment des outils conçus autrement (moteurs
colonnaires, outils déclaratifs, journal binaire) se branchent sur le tube,
suit sa diffusion au-delà de Linux, jusqu'à Windows, compare le flux d'octets aux objets typés de PowerShell, explique comment JSON
s'est ajouté aux formats de sortie, et pourquoi les agents
logiciels pilotent les machines en ligne de commande. *Concevoir de
nouvelles commandes* rassemble les conventions qui permettent à une commande
récente de trouver sa place à côté des anciennes, à commencer par ses trois
formes de sortie : le texte pour l'œil et pour les filtres, la mise en forme
pour le terminal, et JSON pour les programmes.

**Annexes.** Deux sujets qui sortent de la ligne du livre y sont traités à
part. *Emacs, un environnement texte à part* suit un éditeur né sur les mêmes
terminaux que `vi`, devenu application graphique, qui pilote toujours `git`,
`ls` et `ssh` en lisant leur sortie texte. *Les mécanismes internes de groff*
décrit les fonctions avancées pour qui veut écrire ses propres macros.

Pour comprendre le fonctionnement sans entrer dans le détail des outils, on
peut lire la première partie, le chapitre *Le texte, les filtres et les
motifs*, puis la dernière partie. Pour aller directement à la typographie :
le chapitre *Redirections et tubes*, puis la partie consacrée à groff.

## Un livre composé avec groff

Ce livre est écrit en Markdown avec vim, dans un terminal, versionné avec
`git`, mis en page par groff avec le paquet de macros `mom`, et converti en
PDF par une seule commande. Les figures sont décrites en `pic`, un petit
langage de dessin de 1984. Aucun maillon de la chaîne n'a d'interface
graphique. La section *Tout piloter depuis la ligne de commande* détaille la
fabrication, et le chapitre *Composer avec groff* les difficultés
rencontrées.

Ce livre a été rédigé à partir de mes notes et recherches, accompagné d'un
modèle de langage pour assurer la cohérence de rédaction ainsi que la mise en
page.

## Conventions

Les commandes, les noms de programmes, les chemins et les sorties de commandes
sont composés en `police à largeur fixe`. Les termes techniques introduits
pour la première fois sont en *gras italique*. Les touches du clavier sont
notées `Ctrl-C` ou `Entrée`.

Les blocs de code sont en retrait et en police à largeur fixe. Un commentaire
indique ce que fait l'exemple ; le résultat, quand il est montré, apparaît en
commentaire à droite ou sous la commande :

```bash
# Combien de lignes dans ce fichier ?
wc -l avant-propos.md
# 287 avant-propos.md
```

Une invite `$` en début de ligne signale une commande à taper comme
utilisateur ordinaire, et `#` une commande à taper comme `root`. Les blocs qui
ne contiennent que des commandes n'ont pas d'invite, pour pouvoir être copiés
tels quels.

Les notes et apartés sont en retrait et en italique. On peut les sauter en
première lecture : ils contiennent un détail historique, une différence entre
versions ou une précision secondaire.

Les noms de fichiers de ce livre sont écrits sous la forme
`chemin/relatif/depuis/la/racine` du projet. Les adresses réseau utilisées
dans les exemples appartiennent aux plages réservées à la documentation (RFC
5737) et ne désignent aucune machine réelle.

Les exemples sont donnés à titre d'illustration, sans garantie. Ils ont été
écrits sur une distribution Linux récente, avec bash 5.3, les outils GNU et
groff 1.23 ; sur un
autre système ou avec d'autres versions, les options et les sorties peuvent
différer. Avant de lancer une commande qui modifie ou supprime des fichiers,
mieux vaut la lire et l'essayer sur une copie.

Bonne lecture.

---

## Note de production

**Vérifié pendant la rédaction.** Les versions citées à la fin de la section
*Conventions* ont été relevées sur la machine de
rédaction (`bash --version`, `groff -v`, `/usr/bin/grep --version`,
`sed --version`, `awk -W version`, `cat /etc/fedora-release`, `uname -r`). Le
compte de lignes de l'exemple de la section *Conventions* est à recalculer
avant publication.

**Documenté, non vérifié.** Ce qui est dit des cinq ouvrages cités dans la
section *Pourquoi un livre de plus* repose sur leurs tables des matières et
leurs descriptions d'éditeur, non sur une relecture intégrale. L'affirmation
qu'aucun ouvrage ne couvre à la fois le shell, les outils, le terminal et la
composition est la plus fragile du livre : à nuancer si un contre-exemple
apparaît.

**Décisions laissées à l'auteur.**

1. *La divulgation.* Ce livre a été rédigé avec l'aide d'un modèle de langage,
   et sa dernière partie traite de ce que ces modèles changent. Le dire ici
   serait cohérent avec le reste du livre ; ne pas le dire est un choix
   défendable, mais il faudra alors retirer la phrase correspondante du
   chapitre *L'environnement texte aujourd'hui*.
2. *La place des ouvrages cités.* La section *Pourquoi un livre de plus* peut
   rester ici, ou devenir une bibliographie commentée en fin de volume.
3. *Les remerciements.* Si une section de remerciements est ajoutée, sa place
   est après *Conventions* et avant « Bonne lecture ».
