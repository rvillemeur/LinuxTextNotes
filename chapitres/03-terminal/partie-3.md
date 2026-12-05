# Partie III — Le terminal

> Brouillon de rédaction. Ce fichier est la source de travail du chapitre ;
> la conversion vers `index.mom` (groff `-mom`) viendra ensuite.

Dans la première partie, bash lisait des lignes et lançait des processus. On a
pris pour acquis l'endroit où ces lignes étaient tapées, et l'endroit où les
résultats s'affichaient. Cette partie ouvre cette boîte.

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

Rien de cela n'est non plus un goût d'antiquaire, et il existe une mesure
assez brutale de l'appétit pour cet environnement : on écrit encore des
émulateurs de terminal. Pas un, et pas par nostalgie. La dernière décennie en
a vu paraître une série, écrits dans des langages récents, dont plusieurs
rendent le texte par le processeur graphique — Alacritty et kitty en 2017,
WezTerm en 2019, foot en 2020 pour Wayland, Ghostty en 2024. Pendant la même
période, presque toutes les autres catégories d'applications de bureau
migraient vers le navigateur. Or personne ne réécrit depuis zéro un émulateur
pour une interface morte. Ces dates sont le signe le plus matériel que cette
partie puisse donner : la fenêtre décrite ici n'est pas un héritage qu'on
entretient, c'est une surface sur laquelle des gens investissent encore.

Le plan suit cette logique. On commence par l'histoire, parce
qu'elle est la seule explication de la forme actuelle. On décrit ensuite la
pile du noyau — trois couches, un seul nom : le *tty*. On examine les trois
façons d'obtenir un tty sous Linux, qui donnent les trois familles de
terminaux. On montre ce que cette pile ajoute par-dessus les octets : les
sessions, les groupes de processus, les signaux. On arrive alors aux codes de
contrôle, qui permettent de *placer* le texte au lieu de l'empiler, et qui
ouvrent la porte aux interfaces en mode texte, avec pour exemple le premier
et le plus durable de ces programmes : `vi`. Le dernier chapitre suit Emacs,
né sur les mêmes terminaux, devenu une application graphique, et qui pilote
toujours `git`, `ls` et `ssh` par leur sortie texte.
