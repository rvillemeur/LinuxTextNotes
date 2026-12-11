# Conclusion

> Brouillon de rédaction. Ce fichier est la source de travail de la
> conclusion ; la conversion vers `index.mom` (groff `-mom`) viendra ensuite.

Le pilote du terminal convertit encore `\n` en `\r\n`, comme pour le
chariot et le papier des téléscripteurs des années soixante. `troff` met en page des documents depuis 1973. Le tube, le
`fork` et la sortie standard datent des premières versions d'Unix. Tout cela
fonctionne encore chaque jour, sur des machines que leurs auteurs
n'imaginaient pas, et c'est ce que ce livre a voulu montrer.

---

## Les failles de conception

Cette longévité a un prix. Avec le temps, des failles de conception sont
apparues, et les chapitres précédents ne les ont pas cachées.
Le séparateur fait partie des données, si bien qu'un espace dans un nom de
fichier casse un script naïf, et il faut `find -print0` et des guillemets
autour de chaque variable pour s'en protéger. Un pipeline renvoie par défaut le code de retour de sa
dernière commande, et il faut `set -o pipefail` pour savoir que l'étage
précédent a échoué. `cut` traite mal les séparateurs répétés, et ne sera
jamais corrigé, parce que des milliers de scripts dépendent de ce défaut. Le
terminal lui-même garde la trace des machines électromécaniques pour
lesquelles il a été conçu.

Ces défauts ne disparaîtront pas. Ils font partie de l'environnement au même
titre que ses qualités, et un utilisateur qui les connaît écrit des scripts
plus sûrs que celui qui les ignore.

---

## Une interface toujours vivante

Pourtant, de nouveaux outils continuent d'arriver, et ils passent tous par la
même interface. `ripgrep`, écrit en 2016, prend la place de `grep` dans un
pipeline sans que les autres étages changent. DuckDB lit un CSV sur son entrée standard et
écrit son résultat sur sa sortie standard. `journalctl -o json` et
`ip -j` produisent du JSON pour qu'un script puisse les lire. Les serveurs de
langage utilisés par les éditeurs modernes communiquent par `--stdio`, et
le protocole qui relie les modèles de langage à leurs outils s'appuie sur un
processus fils et des tubes.

Aucun de ces outils n'a demandé de modification au système. Ils ont simplement
lu l'entrée standard et écrit sur la sortie standard, comme les filtres des
années soixante-dix. C'est la raison pour laquelle l'environnement texte n'a
pas vieilli comme les interfaces graphiques de la même époque : il n'impose
presque rien à ceux qui veulent y entrer.

Les modèles de langage s'y sont installés de la même façon : ils lisent des
fichiers, lancent des commandes et lisent leur sortie. Ils rendent abordables
des outils qu'on n'avait plus le temps d'apprendre, et la composition de ce
livre en a profité. Ils ne dispensent pas de comprendre ces outils : c'est
cette compréhension qui permet de voir qu'une page, une phrase ou une
commande est fausse, et de poser la question qui la corrige.

Il reste enfin un argument qui n'a rien de technique. Une commande se lit, se
copie dans un message, se versionne, et fonctionne encore dix ans plus tard.
Ce livre a été écrit avec vim et tmux dans un terminal sous Fedora, et mis en
page avec groff. Il en est lui-même un exemple.

---

## Note de production

Cette conclusion est un brouillon. Elle ne contient aucune commande et ne
démontre rien par elle-même : tout ce qu'elle affirme est établi dans les
chapitres. Il faudra la relire en dernier, après la rédaction définitive de
l'avant-propos, pour que les deux textes se répondent.

**Points à vérifier** avant publication :

- la cohérence avec l'avant-propos, qui annonce trois conséquences
  (composition sans accord préalable, absence d'accès réservé, durabilité) :
  cette version ne les reprend plus une à une ; soit l'avant-propos est
  allégé dans le même sens, soit la conclusion doit y faire écho ;
- l'absence de recouvrement avec la fin du chapitre *L'environnement texte
  aujourd'hui* et avec le bilan de l'annexe *Emacs, un environnement texte à
  part* ;
- la décision éditoriale sur la mention d'un modèle de langage dans la
  rédaction du livre, qui concerne l'avant-propos et le chapitre sur l'IA.

**Placement.** Cette conclusion n'appartient à aucune partie. À la conversion,
elle se compose comme l'avant-propos : titre de niveau 1, pas de numéro de
chapitre, entrée dans la table des matières au même niveau que les parties.
