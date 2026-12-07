# Partie I — Le shell

> Brouillon de rédaction. Ce fichier est la source de travail du chapitre ;
> la conversion vers `index.mom` (groff `-mom`) viendra ensuite.

Derrière l'invite d'un terminal attend un programme ordinaire. Il tourne avec
les droits de l'utilisateur, on peut le remplacer, et son travail consiste à
transformer les lignes tapées en processus. Ce programme est un *shell* ; sur
presque toutes les distributions Linux, c'est **bash**.

Les trois chapitres de cette partie suivent bash dans l'ordre où on le
rencontre, de ce qu'il prépare avant la première frappe jusqu'à ce qu'il
exécute seul dans un script :

1. **Le shell et la session** : la session, l'environnement, l'édition de la
   ligne, la recherche de la commande et les expansions ;
2. **Redirections et tubes** : le branchement des entrées et des sorties, sur
   lequel repose la composition des programmes décrite dans tout le livre ;
3. **Processus, orchestration et signaux** : ce qui se passe une fois la
   commande lancée, et ce que bash sait faire, ou non, d'un script.
