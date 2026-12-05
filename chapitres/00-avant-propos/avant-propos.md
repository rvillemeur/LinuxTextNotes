# Avant-propos

> Brouillon de rédaction. Ce fichier est la source de travail de
> l'avant-propos ; la conversion vers `index.mom` (groff `-mom`) viendra
> ensuite.

---

## Ce que ce livre défend

Ouvrez un terminal. Ce qui vous répond est un programme ordinaire, qui tourne
avec vos droits, et dont le seul métier est de transformer les lignes que vous
tapez en processus qui s'exécutent. Autour de lui, quelques centaines d'autres
programmes, dont aucun ne connaît les autres, s'enchaînent en se passant des
octets. Au-dessous, une pile de pilotes héritée des machines à écrire des
années soixante. À côté, un système de composition typographique de 1973 qui
met encore en page des livres — celui-ci, par exemple.

Cet assemblage n'est pas un musée. C'est l'un des environnements de travail
les plus expressifs et les plus durables que l'informatique ait produits, et
ce livre essaie d'expliquer pourquoi. La réponse qu'il propose tient en une
phrase : **ces outils composent parce qu'ils se sont mis d'accord sur une
interface pauvre — des octets organisés en lignes — et parce qu'aucun d'eux ne
dispose d'une porte d'entrée réservée que les autres n'auraient pas.**

Trois conséquences, que le livre cherche à établir plutôt qu'à affirmer.

**La composition ne demande aucun accord préalable.** Un programme écrit cette
année se branche derrière un programme écrit en 1979, sans bibliothèque
commune, sans schéma, sans version de protocole à négocier. Ce n'est pas une
politesse entre auteurs : c'est une propriété du mécanisme.

**Il n'y a pas de voie privilégiée.** L'outil en ligne de commande et
l'interface graphique passent par la même porte, et c'est la seule. Ce qu'un
programme sait faire, un autre programme peut le déclencher, l'observer et
l'enchaîner.

**La durabilité suit.** Une interface qui ne promet presque rien est une
interface qu'on ne casse presque jamais. Cinquante ans plus tard, les mêmes
commandes fonctionnent, sur un matériel qui n'existait pas.

Un point de vue qui n'a été défendu que par ses partisans ne vaut pas grand-chose.
La dernière partie du livre essaie donc de le casser — les défaites réelles,
les endroits où le texte perd franchement, et ce que l'arrivée des modèles de
langage change à l'affaire. Le lecteur trouvera là des concessions, pas une
conclusion triomphale. C'est volontaire : un argument qui ne survit qu'en
omettant ses contre-exemples n'est pas un argument.

## Pourquoi un livre de plus

L'essentiel de ce livre aurait pu être écrit en 1999. Son auteur aurait aimé
le lire à cette époque, et ne l'a pas trouvé. La raison n'est pas que le sujet
manquait d'ouvrages : c'est qu'il était partagé entre plusieurs, dont aucun ne
tenait les deux bouts.

*The Unix Programming Environment*, de Brian Kernighan et Rob Pike (1984), est
l'ancêtre direct de ce livre : le shell, les filtres, `sed` et `awk`, puis un
chapitre de composition avec troff. Son point de vue est partout, mais toujours
implicite — c'est un manuel, pas un plaidoyer — et le terminal lui-même reste
hors champ.

*Unix Text Processing*, de Dale Dougherty et Tim O'Reilly (1987), couvre la
chaîne du texte jusqu'au document imprimé : `vi`, `sed`, `awk`, puis troff,
les paquets de macros et les préprocesseurs. Il reste la référence la plus
complète sur cette moitié du sujet. Son but est de produire un document, non
d'expliquer une architecture, et la pile du terminal n'y figure pas.

*The Art of Unix Programming*, d'Eric Raymond (2003), est le seul des quatre à
défendre explicitement l'argument, et ses chapitres sur la textualité et sur
les petits langages disent une bonne partie de ce que ce livre dit. Mais il
pratique peu, ne descend pas dans le noyau, et ne se laisse jamais contredire.

*Advanced Programming in the UNIX Environment* (Stevens et Rago) et *The Linux
Programming Interface* (Michael Kerrisk) décrivent la couche du terminal avec
une précision que ce livre n'atteindra pas. Ils l'abordent du point de vue du
programmeur en C qui appelle `tcsetattr()`, sur plus de mille pages, sans
shell ni outils ni typographie.

Ce partage n'est pas un accident de catalogue : c'est une fente entre deux
genres. Les livres d'utilisateur s'arrêtent à « tapez `Ctrl-C` ». Les livres
système commencent à `struct termios`. Entre les deux manque l'étage où
`Ctrl-C` est un caractère reconnu par une discipline de ligne, laquelle envoie
un signal à un groupe de processus — l'étage qui explique le contrôle des
tâches, l'existence de `stty`, et pourquoi un même programme ne se comporte
pas de la même façon selon qu'il parle à un terminal ou à un tube. Cet étage
n'est pas inconnu : il est dans les pages de manuel, dans le code du noyau, et
dans quelques textes en ligne dont la troisième partie cite le meilleur. Il
n'a simplement jamais eu de livre, parce qu'aucun des deux genres ne le
réclamait.

Reste donc une place vide, et c'est celle qu'occupe ce livre : la pile du
terminal expliquée à qui s'en sert plutôt qu'à qui la programme, la
composition typographique traitée comme la preuve de l'argument et non comme
une annexe, et un point de vue énoncé de façon qu'on puisse le contredire. Le
dernier chapitre, en particulier, n'a pas d'équivalent connu : les livres
cités s'arrêtent avant que des modèles de langage ne se mettent à piloter des
machines en ligne de commande, ce qui est la première épreuve réellement
nouvelle que ces outils subissent depuis l'arrivée des interfaces graphiques.

Reste la question que l'auteur s'est posée en écrivant : si l'essentiel
pouvait être écrit en 1999, pourquoi l'écrire maintenant ? Parce qu'en 1999,
l'argument n'était pas démontrable. Il était soit un lieu commun que personne
ne discutait, soit une position en train de perdre — l'interface graphique
emportait tout, et un plaidoyer pour le texte se lisait comme un refus du
progrès. Dans les deux cas, il manquait la seule chose qui tranche : le
résultat. Ce résultat existe maintenant. L'interface n'a pas été remplacée,
ses couches ont été réécrites sous un nom stable, et un entrant que personne
n'avait prévu est entré par la même porte pauvre sans qu'on lui en perce une
autre. Ce livre n'est donc pas celui de 1999 avec près de trente ans de
retard : c'est le même livre avec près de trente ans de résultats.

## À qui ce livre s'adresse

Au lecteur technique débutant ou intermédiaire qui veut comprendre ce qui se
passe réellement quand il tape une commande. Savoir se déplacer dans un
système de fichiers et éditer un fichier texte suffit ; rien d'autre n'est
supposé acquis. Aucune connaissance du langage C n'est nécessaire, et les
rares passages qui descendent jusqu'aux appels système les expliquent sur
place.

Ce livre n'est pas un manuel de référence. Il ne remplace pas les pages de
manuel, qu'il apprend au contraire à lire, et il ne liste pas les options des
commandes qu'il présente : il en retient celles qui éclairent le mécanisme. Il
n'est pas non plus un guide d'administration système, ni un cours sur une
distribution particulière.

Il n'est pas, enfin, une suite d'exercices. Chaque exemple est reproductible
tel quel, et le lecteur est invité à le taper plutôt qu'à le croire — mais le
fil du texte est un raisonnement, pas un parcours de certification.

## Comment ce livre est organisé

Cinq parties, treize chapitres et une conclusion. Chaque partie correspond à
une couche de l'environnement, et l'ordre proposé construit progressivement un
modèle mental du système ; chaque chapitre, en revanche, se laisse lire seul.

**Partie I — Le shell.** Ce que fait bash, dans l'ordre où on le rencontre.
Le chapitre *Le shell et la session* traite de ce qui existe avant la commande
— la session, l'environnement, la ligne qu'on tape, la résolution du nom, les
expansions. Le chapitre *Redirections et tubes* décrit le branchement des
entrées et des sorties, c'est-à-dire le mécanisme dont tout le reste du livre
dépend. Le chapitre *Processus, orchestration et signaux* traite de ce qui se
passe une fois la commande lancée, et de ce que bash sait mal faire.

**Partie II — Les outils en ligne de commande.** Bash n'exécute rien
lui-même ; la matière du travail est dans les programmes qu'il appelle. Le
chapitre *Le texte, les filtres et les motifs* établit le contrat commun et
les expressions régulières. Le chapitre *`grep`, `sed` et `awk`* traite des
trois outils qui portent l'essentiel du travail sur le texte. Le chapitre
*Fichiers, formats et objets* aborde ce qui n'est pas du texte, et regarde en
face l'objection sérieuse : un flux d'octets porte moins d'information qu'un
objet typé. Le chapitre *Piloter le système* montre jusqu'où la même interface
pauvre permet de commander la machine entière — et où elle s'essouffle.

**Partie III — Le terminal.** Le chapitre *Du télétype au pseudo-terminal*
remonte l'histoire, puis décrit la pile du noyau, les trois façons d'obtenir
un *tty* et ce que cette pile ajoute par-dessus les octets : les sessions, les
groupes de processus, les signaux. Le chapitre *Codes de contrôle et
interfaces texte* montre comment on place le texte au lieu de l'empiler, ce
que cela ouvre, et prend `vi` comme étude de cas.

**Partie IV — groff.** La démonstration. Le chapitre *Composer avec groff*
établit ce que l'outil produit aujourd'hui, d'où il vient et comment on s'en
sert. Le chapitre *La machine à mettre en page* ouvre le capot — registres,
flux, tampons, préprocesseurs — puis remet groff dans sa chaîne d'outils
réelle et face à ses concurrents de 2026.

**Partie V — Le texte à l'épreuve.** Le chapitre *Le texte à l'épreuve de
l'IA* énonce les limites sans les adoucir, explique pourquoi un agent logiciel
pilote une machine en ligne de commande, et décrit le déplacement qui en
résulte : la valeur a quitté la mémorisation des commandes pour se porter sur
leur vérification. Le chapitre *Emacs : tout faire dans un seul programme* prend le
contre-pied : un système qui applique le même principe à l'intérieur de
lui-même, et ce que cette autre architecture gagne et perd à sa frontière avec
le dehors. Une conclusion, hors partie, reprend le fil de l'ensemble.

Deux parcours plus courts, pour qui n'a pas le temps de tout lire. Pour
comprendre le mécanisme sans entrer dans les outils : la première partie, puis
le chapitre *Le texte, les filtres et les motifs*, puis la dernière partie.
Pour aller droit à la typographie : le chapitre *Redirections et tubes*, puis
toute la partie consacrée à groff.

Ce livre renvoie d'un chapitre à l'autre en nommant les sections, jamais en
citant leur numéro. C'est une conséquence de l'outil avec lequel il est
composé, et le chapitre *La machine à mettre en page* explique pourquoi.

## Ce livre est composé avec son objet

Le texte que vous lisez est écrit en texte brut, versionné avec `git`, mis en
page par groff et son paquet de macros `mom`, et produit en PDF par une seule
ligne de commande. Les figures sont décrites en `pic`, un petit langage de
dessin de 1984, et composées par le même outil. Rien dans cette chaîne n'a
d'interface graphique.

Ce choix n'est pas une coquetterie. C'est la forme la plus honnête de
démonstration disponible : un livre qui soutient qu'une chaîne d'outils en
mode texte atteint un niveau de mise en page professionnel doit en apporter la
preuve par lui-même. Le lecteur jugera sur pièce, et le chapitre *Composer
avec groff* détaille la fabrication, y compris ce qui a résisté.

## Ce qui est vérifié, et ce qui ne l'est pas

Chaque chapitre se termine par une **note de production** qui sépare deux
catégories d'affirmations : celles dont les commandes ont été exécutées
pendant la rédaction, avec leur sortie réelle, et celles qui reposent sur la
documentation, parce que l'environnement de rédaction ne permettait pas de les
éprouver.

La distinction a un coût en place et elle n'est pas flatteuse. Elle est
pourtant la seule garantie que ce livre peut offrir, et elle vaut mieux qu'une
assurance uniforme. Un exemple non exécuté n'est pas un exemple faux ; c'est
un exemple dont l'auteur ne jure pas.

L'environnement de référence est une Fedora 44, noyau Linux 7.3, bash 5.3.9,
GNU grep 3.12, GNU sed 4.9, GNU awk 5.3.2 et groff 1.23.0. Les exemples ont
pour la plupart été exécutés dans un conteneur, qui n'a ni `systemd` comme
processus 1 ni environnement de bureau : les sections qui portent sur ces
sujets sont documentées plutôt que vérifiées, et leur note de production le
dit. Les différences notables avec d'autres distributions sont signalées au
fil du texte.

## Conventions

Les commandes, les noms de programmes, les chemins et les sorties de commandes
sont composés en `police à largeur fixe`. Les termes techniques introduits
pour la première fois sont en *gras italique*. Les touches du clavier sont
notées `Ctrl-C` ou `Entrée`.

Les blocs de code sont en retrait et en police à largeur fixe. Un commentaire
annonce ce que fait l'exemple ; le résultat, quand il est montré, apparaît en
commentaire à droite ou sous la commande :

```bash
# Combien de lignes dans ce fichier ?
wc -l avant-propos.md
# 287 avant-propos.md
```

Une invite `$` en tête de ligne signale une commande à taper comme utilisateur
ordinaire, et `#` une commande à taper comme `root`. Les blocs qui ne montrent
que des commandes se passent de l'invite, pour rester copiables tels quels.

Les notes et apartés sont en retrait et en italique. Ils contiennent ce qu'on
peut sauter en première lecture : un détail historique, un piège de version,
une précision qui ne sert qu'au lecteur curieux.

Les noms de fichiers de ce livre sont écrits en
`chemin/relatif/depuis/la/racine` du projet. Les adresses réseau utilisées
dans les exemples appartiennent aux plages réservées à la documentation (RFC
5737), et ne désignent aucune machine réelle.

Bonne lecture.

---

## Note de production

**Vérifié pendant la rédaction.** Les versions annoncées dans la section *Ce
qui est vérifié, et ce qui ne l'est pas* ont été relevées sur la machine de
rédaction (`bash --version`, `groff -v`, `/usr/bin/grep --version`,
`sed --version`, `awk -W version`, `cat /etc/fedora-release`, `uname -r`). Le
compte de lignes de l'exemple de la section *Conventions* est à recalculer
avant publication, le fichier changeant à chaque passe de relecture.

**Documenté, non vérifié.** Les contenus des cinq ouvrages cités dans la
section *Pourquoi un livre de plus* reposent sur leurs tables des matières et
sur leurs descriptions d'éditeur, non sur une relecture intégrale. Les quatre
premiers sont des classiques dont le découpage est stable ; la phrase
affirmant qu'aucun ouvrage unique ne couvre les quatre couches reste une
affirmation d'absence, donc la plus fragile du livre. À la rendre plus
prudente si un contre-exemple apparaît.

**Décisions laissées à l'auteur.**

1. *La divulgation.* Ce livre a été rédigé avec l'aide d'un modèle de langage,
   et son dernier chapitre traite précisément de ce que cela change. Le dire
   dans l'avant-propos rendrait la démonstration plus forte et le livre plus
   cohérent ; ne pas le dire est un choix défendable, mais il faudra alors
   retirer la phrase correspondante du chapitre *Le texte à l'épreuve de
   l'IA*. Les deux options ne peuvent pas coexister.
2. *La place des quatre ouvrages.* La section *Pourquoi un livre de plus* peut
   rester ici, ou descendre en fin de volume sous la forme d'une bibliographie
   commentée. Ici, elle justifie l'existence du livre dès la première page ;
   là, elle évite de commencer par parler d'autres livres que le sien.
3. *Les remerciements.* Aucune section de remerciements n'est prévue à ce
   stade. Si elle vient, sa place est après *Conventions* et avant « Bonne
   lecture ».
