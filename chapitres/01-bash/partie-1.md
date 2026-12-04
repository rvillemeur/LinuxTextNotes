# Partie I — Le shell

> Brouillon de rédaction. Ce fichier est la source de travail du chapitre ;
> la conversion vers `index.mom` (groff `-mom`) viendra ensuite.

Vous ouvrez un terminal. Un curseur clignote derrière une invite, et rien ne
bouge. Ce qui attend derrière ce curseur n'est pas le système d'exploitation :
c'est un programme ordinaire, qui tourne avec vos droits, qui pourrait être
remplacé, et dont le travail consiste à transformer les lignes que vous tapez
en processus qui s'exécutent. Ce programme s'appelle un *shell*, et sur
quasiment toutes les distributions Linux, c'est **bash**.

Cette partie décrit ce que bash fait, dans l'ordre où vous le rencontrez — de
ce qu'il prépare avant votre première frappe jusqu'à ce qu'il exécute tout
seul, sans personne devant l'écran. Elle est découpée en trois chapitres qui
suivent ce parcours :

1. **Le shell et la session** — ce qui existe avant la commande : la session,
   l'environnement, la ligne que vous tapez, la résolution du nom et les
   expansions ;
2. **Redirections et tubes** — le branchement des entrées et des sorties,
   c'est-à-dire le mécanisme qui fait de l'ensemble du livre une suite de
   programmes composables ;
3. **Processus, orchestration et signaux** — ce qui se passe une fois la
   commande lancée, et ce que bash sait ou ne sait pas faire d'un script.
