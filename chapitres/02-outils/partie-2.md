# Partie II — Les outils en ligne de commande

> Brouillon de rédaction. Ce fichier est la source de travail du chapitre ;
> la conversion vers `index.mom` (groff `-mom`) viendra ensuite.

Bash branche des sorties sur des entrées et décide de l'ordre des commandes,
mais il ne compte pas les lignes d'un fichier, ne trie rien et n'extrait
aucune colonne. Ce travail revient à quelques centaines de petits programmes
installés avec le système, dont aucun ne connaît les autres.

Les trois premiers chapitres portent sur le texte. Une installation Linux
contient de quoi le filtrer, le découper, le réécrire, le trier, le joindre et
le compter. Trois outils font l'essentiel du travail : `grep` filtre, `sed`
modifie un flux, `awk` traite des champs. Le chapitre *Fichiers, formats et
objets* revient sur l'objection la plus solide : un flux d'octets porte moins
d'information qu'un objet typé, et ce manque a un coût.

Le chapitre *Piloter le système* montre que la même interface suffit pour
administrer la machine. Les paquets, les disques, le réseau, le son, les
périphériques, le bureau et les conteneurs se commandent depuis la ligne de
commande, et leurs outils produisent du texte que les filtres des chapitres
précédents savent reprendre.
