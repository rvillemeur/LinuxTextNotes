# Partie I — Le shell

> Brouillon de rédaction. Ce fichier est la source de travail du chapitre ;
> la conversion vers `index.mom` (groff `-mom`) viendra ensuite.

Le programme qui attend derrière l'invite est un *shell* ; sur presque toutes
les distributions Linux, c'est **bash**. On peut le remplacer par un autre,
puisque ce n'est qu'un programme parmi d'autres, mais tous les shells de la
famille Bourne suivent les mêmes règles pour lire une ligne et la transformer
en processus.

Les trois chapitres de cette partie suivent bash dans l'ordre où on le
rencontre, de ce qu'il prépare avant la première frappe jusqu'à ce qu'il
exécute seul dans un script :

1. **Le shell et la session** : la session, l'environnement, l'édition de la
   ligne, la recherche de la commande et les expansions ;
2. **Redirections et tubes** : le branchement des entrées et des sorties, sur
   lequel repose la composition des programmes décrite dans tout le livre ;
3. **Processus, orchestration et signaux** : ce qui se passe une fois la
   commande lancée, et ce que bash sait faire, ou non, d'un script.
