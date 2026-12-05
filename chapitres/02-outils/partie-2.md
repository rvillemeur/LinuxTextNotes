# Partie II — Les outils en ligne de commande

> Brouillon de rédaction. Ce fichier est la source de travail du chapitre ;
> la conversion vers `index.mom` (groff `-mom`) viendra ensuite.

La partie précédente a décrit un chef de gare. Bash sait aiguiller des flux,
décider d'un ordre, raccorder une sortie à une entrée — et il ne sait faire
que cela. Il ne compte pas les lignes d'un fichier, ne trie rien, n'extrait
aucune colonne. Toute la matière du travail est ailleurs : dans quelques
centaines de petits programmes installés avec le système, dont aucun ne
connaît les autres.

Cette partie est consacrée à ces programmes. Elle défend le même point de vue par
deux chemins, en quatre chapitres.

Les trois premiers traitent du **texte**. Linux arrive avec tout ce qu'il faut
pour le filtrer, le découper, le réécrire, le trier, le joindre et le compter,
sans rien installer. Nous y regarderons de près les trois outils qui portent
l'essentiel : `grep` pour filtrer, `sed` pour éditer un flux, `awk` pour
traiter du texte structuré champ par champ. Et nous regarderons en face
l'objection sérieuse : un flux d'octets porte moins d'information qu'un objet
typé. C'est vrai, cela coûte quelque chose, et nous dirons quoi.

Le dernier montre que cette même interface minimale suffit à **piloter le
système entier**. Les paquets installés, les disques, le réseau, le son, les
périphériques, l'environnement de bureau, l'isolation des programmes dans des
conteneurs : tout cela se commande depuis la ligne de commande, et tout cela
produit du texte qu'on peut reprendre avec les outils des trois premiers
chapitres. Le pilotage complet de la machine est la conséquence directe du
choix fait en 1970.
