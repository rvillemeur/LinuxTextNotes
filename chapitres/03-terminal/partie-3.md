# Partie III — Le terminal

> Brouillon de rédaction. Ce fichier est la source de travail du chapitre ;
> la conversion vers `index.mom` (groff `-mom`) viendra ensuite.

Dans la première partie, bash lisait des lignes et lançait des processus,
sans qu'on se demande où ces lignes étaient tapées ni où les résultats
s'affichaient.

Ce qu'on appelle aujourd'hui un terminal est une fenêtre sur un bureau
graphique. Cette fenêtre n'est que la couche la plus récente d'un empilement
qui a commencé avec des machines à écrire reliées par des fils. Entre la
frappe d'une touche et l'affichage du caractère se trouvent un pilote de
périphérique, un module du noyau qui tient un tampon d'édition, une notion de
session, une notion de groupe de processus, et un jeu de commandes d'affichage
apparu sur un terminal à écran de 1978.

Cet empilement explique pourquoi `Ctrl-C` interrompt un programme mais pas
tous, pourquoi les flèches du clavier fonctionnent dans `vim` et pas dans
`cat`, pourquoi une session `ssh` coupée laisse parfois un processus en vie,
et pourquoi un éditeur plein écran s'affiche depuis quarante ans sur
n'importe quelle machine sans adaptation.

On écrit encore des émulateurs de terminal. Alacritty et kitty sont sortis en
2017, WezTerm en 2019, foot en 2020 pour Wayland, Ghostty en 2024, et
plusieurs rendent le texte par le processeur graphique. Pendant ces mêmes
années, la plupart des autres applications de bureau passaient dans le
navigateur.

Le chapitre *Du télétype au pseudo-terminal* part de l'histoire, qui explique
la forme actuelle. Il décrit ensuite les trois couches du noyau que recouvre
le nom *tty*, les trois façons d'obtenir un tty sous Linux, et ce que cette
pile ajoute aux octets : sessions, groupes de processus, signaux. Le chapitre
*Codes de contrôle et interfaces texte* décrit les séquences qui placent le
texte à l'écran au lieu de l'empiler, et les interfaces en mode texte
qu'elles permettent, avec `vi` pour exemple. Le chapitre *Emacs : tout faire
dans un seul programme* suit un éditeur né sur les mêmes terminaux, devenu
une application graphique, qui pilote toujours `git`, `ls` et `ssh` par
leur sortie texte.
