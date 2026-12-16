# Conclusion

> Brouillon de rédaction. Ce fichier est la source de travail de la
> conclusion ; la conversion vers `index.mom` (groff `-mom`) viendra ensuite.

Le pilote du terminal convertit encore `\n` en `\r\n`, comme pour le
chariot et le papier des téléscripteurs. `troff` met en page des documents
depuis 1973. Le tube, le `fork` et la sortie standard datent des premières
versions d'Unix. Tout cela fonctionne encore chaque jour, sur des machines que
leurs auteurs n'imaginaient pas.

---

## Une cohérence que personne n'a conçue

En suivant une touche depuis le clavier jusqu'au programme, une ligne depuis
l'invite jusqu'au processus, un fichier Markdown jusqu'à la page imprimée, on
traverse des dizaines de programmes écrits à des époques différentes, dans des
langages différents, par des auteurs qui ne se connaissaient pas. Aucun plan
d'ensemble ne les relie, et pourtant ils s'emboîtent.

Ils s'emboîtent parce que ce qu'ils ont en commun est très peu de chose : des
octets sur l'entrée et la sortie standard, des lignes de texte, un code de
retour, des fichiers. C'est là toute la règle, et l'annexe consacrée à Emacs
en montre l'autre versant : plus une convention concerne de participants,
plus elle doit rester minimale. Une convention riche, qui suppose de
connaître des noms, des structures et un état interne, ne tient qu'au sein
d'un ensemble restreint, un programme, un langage, une communauté qui lit le
même code. À l'échelle d'un système entier, où se côtoient plusieurs langages,
plusieurs époques et des auteurs qui ne se parlent pas, la seule convention
durable est celle qui ne suppose presque rien : des octets, des lignes, un
code de retour.

Chaque partie de ce livre en a donné un exemple. Le shell lance des
programmes dont il ignore tout, et ne connaît d'eux que leur code de retour.
Les filtres lisent des lignes sans savoir d'où elles viennent. Le terminal
est fait de couches qui ne se connaissent que par un flux d'octets, si bien
qu'on remplace l'émulateur sans que `Ctrl-C` change de sens. groff confie à
des préprocesseurs les tableaux, les formules et les figures, chacun
traduisant son langage en texte pour le suivant.

---

## Les failles de conception

Cette économie a un prix, et les chapitres précédents ne l'ont pas caché. Le
séparateur fait partie des données, si bien qu'une espace dans un nom de
fichier casse un script naïf, et il faut `find -print0` et des guillemets
autour de chaque variable pour s'en protéger. Un pipeline renvoie par défaut
le code de retour de sa dernière commande, et il faut `set -o pipefail` pour
savoir que l'étage précédent a échoué. `cut` traite mal les séparateurs
répétés, et ne sera jamais corrigé, parce que des milliers de scripts
dépendent de ce défaut. Le terminal garde la trace des machines
électromécaniques pour lesquelles il a été conçu.

Ces défauts ne disparaîtront pas : ils viennent de la même convention
minimale qui fait durer l'ensemble. Les connaître permet d'écrire des scripts
plus sûrs.

---

## Une interface toujours vivante

De nouveaux outils continuent pourtant d'arriver, et ils passent tous par la
même interface. `ripgrep` prend la place de `grep` dans un pipeline sans que
les autres étages changent. DuckDB lit un CSV sur son entrée standard et écrit
son résultat sur sa sortie standard. `ip -j` et `journalctl -o json`
produisent du JSON pour qu'un script puisse les lire. Les serveurs de langage
des éditeurs modernes communiquent par `--stdio` (voir l'annexe A). Windows a reçu un
pseudo-terminal et un sous-système Linux. Aucun de ces ajouts n'a demandé de
modifier ce qui existait.

Les modèles de langage s'y sont installés de la même façon : ils lisent des
fichiers, lancent des commandes et lisent leur sortie. Un programme qui découvre une machine qu'il ne connaît pas a besoin
d'une interface qui ne lui demande presque rien, et c'est exactement ce
qu'offre cet environnement. Les modèles rendent aussi abordables des outils
qu'on n'avait plus le temps d'apprendre, et la composition de ce livre en a
profité.

Ils ne dispensent pas de comprendre ces outils. C'est cette compréhension qui
permet de voir qu'une page, une phrase ou une commande est fausse, et de poser
la question qui la corrige. Ce que l'on attend d'un utilisateur de la ligne de
commande a changé : moins retenir les options que savoir ce que fait le shell
d'une ligne, ce que transporte un tube, ce qu'un terminal fait des octets
qu'on lui envoie. C'est ce que ces pages ont essayé de décrire.

Ce livre lui-même a été écrit en texte brut, dans un terminal, et composé par
une chaîne de petits programmes, dont groff, héritier d'un formateur de 1973.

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
