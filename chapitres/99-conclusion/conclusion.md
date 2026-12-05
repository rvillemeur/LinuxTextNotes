# Conclusion

> Brouillon de rédaction. Ce fichier est la source de travail de la
> conclusion ; la conversion vers `index.mom` (groff `-mom`) viendra ensuite.

Ce livre a défendu une position, l'a décrite sur quatre parties, puis l'a
attaquée sur deux chapitres. Cette conclusion fait deux choses, dans cet
ordre : elle dit ce qui reste de la position après l'épreuve, puis elle dit à
quoi elle sert pour la suite.

---

## Ce qui reste

L'avant-propos résumait le point de vue du livre en une phrase : la force de l'environnement
texte sous Linux ne vient pas de la richesse de ses outils, mais de la
pauvreté de l'accord qu'ils passent entre eux. Il en tirait trois
conséquences, formulées pour pouvoir être démenties. Elles l'ont été à moitié,
et c'est le meilleur résultat qu'on pouvait espérer : une idée qui sort
intacte d'une épreuve n'a probablement pas été éprouvée.

**La composition sans accord préalable est réelle, et elle coûte.** Deux
programmes qui ne se connaissent pas coopèrent, et ce n'est pas une
reconstitution historique : la quatrième partie compose un livre entier par ce
moyen, et le chapitre sur Emacs montre une application complète qui pilote un
outil extérieur sans que cet outil ait été modifié pour elle. Le prix est
celui qu'annonçait la deuxième partie : la structure est perdue à chaque
frontière puis reconstruite, les séparateurs sont fragiles, l'analyse est
répétée. Ce prix achète une propriété qu'aucune interface typée n'a jamais
offerte — l'entrée gratuite d'un outil que personne n'avait prévu.

**L'absence de porte réservée est vraie par conception, fausse par endroits.**
Rien, dans l'architecture, ne réserve une fonction du système à une
application graphique. Mais il existe des pièces où personne n'a percé de
porte, principalement du côté du bureau, et le chapitre *Le texte à l'épreuve
de l'IA* l'a dit sans ménagement. C'est un défaut d'implémentation, donc
réparable, et le nommer est plus utile que de le nier.

**La durabilité s'explique moins bien qu'on ne le croit.** Les interfaces
survivent parce qu'il n'y a presque rien à casser, mais aussi parce qu'un parc
immense rend toute migration ruineuse. Les deux causes agissent, et on ne peut
pas les départager. Les défauts jamais corrigés en sont la trace : ils
survivent par la même inertie que les qualités.

Ces trois résultats ne sont pas des opinions : chaque partie du livre a servi
de pièce à conviction. La première a montré un ordonnanceur qui compose des
commandes sans savoir ce qu'elles font, c'est-à-dire un accord qui ne suppose
rien du contenu. La deuxième a montré jusqu'où le pilotage va quand l'accord
est le même partout, et où il s'arrête. La troisième a montré des couches
interchangeables sous un nom stable, et le remplacement en cours des consoles
du noyau en est la démonstration en direct. La quatrième a montré qu'un flux
de texte suffit à produire un livre composé, cinquante ans après l'écriture du
formateur. Aucune de ces quatre démonstrations ne demande d'y croire : elles
s'exécutent.

Restait une dernière objection, plus sérieuse que les autres parce qu'elle
venait du dedans. Si la pauvreté de l'accord est la bonne explication, que
faire d'un environnement qui obtient un pouvoir supérieur sur le texte en
faisant exactement l'inverse — un seul processus, un seul langage, un accord
total entre tout ce qui est chargé ? Le dernier chapitre a répondu en
déplaçant la formulation d'un cran, et c'est le vrai résultat de ce livre :

> Ce n'est pas la séparation des processus qui compte. C'est la pauvreté de
> l'accord rapportée à la largeur de la population qui doit s'y tenir. Plus
> l'accord est large, plus il doit être pauvre.

Formulée ainsi, la règle explique les deux ordres au lieu d'en préférer un.
Dans une population restreinte et cohérente — un programme, un langage, des
gens qui lisent le même code — un accord riche est soutenable, et il achète
une uniformité que la chaîne ne sait pas produire. À l'échelle d'un système
entier, où les auteurs ne se parlent pas et où les époques ne se recouvrent
pas, le seul accord tenable est celui qui ne suppose presque rien. Et le
programme qui semblait être le contre-exemple applique la règle deux fois :
pauvre à ses frontières, pauvre dans sa matière interne, riche seulement là où
il peut l'être.

C'est aussi pourquoi les deux ordres cohabitent sans se gêner, et le livre en
donne la preuve matérielle : il a été composé par la chaîne la plus ancienne
qu'il décrit, et une bonne partie en a été écrite dans un habitat.

---

## Ce que cela sert

Une règle ne vaut que si elle aide à décider. Celle-ci aide, et la période qui
s'ouvre lui donne plus d'occasions de servir que les trente années
précédentes.

**Elle dit où placer une frontière.** Quand on construit quelque chose, la
question n'est plus « faut-il un format texte ou une interface typée ? », mais
« combien de gens, sur combien de temps, devront tenir cet accord ? ». Entre
deux modules d'un même programme, écrits par la même équipe, un accord riche
est économique. Dès que l'accord traverse une frontière d'équipe, de langage,
de version ou de décennie, chaque chose qu'il suppose devient une dette, et il
faut l'appauvrir jusqu'à ce qu'il tienne tout seul.

**Elle dit quoi publier.** Un programme utile publie une sortie pauvre,
stable, documentée, destinée aux machines, et la tient. C'est le geste qui
permet à des clients non prévus d'exister, et le livre en a montré le
résultat : un outil de la ligne de commande dont la meilleure interface a été
écrite par des tiers, sans permission et sans coordination. L'inverse — une
interface riche, non documentée, dont la forme change avec l'habillage —
produit des clients fragiles, puis plus de clients du tout.

**Elle dit ce que coûte un habitat.** Un environnement qui absorbe
l'extérieur gagne de l'uniformité et contracte une dette : chaque chose
réimplémentée est une promesse de suivre l'original. La dette est parfois un
bon placement, et le livre n'a pas prétendu le contraire. Mais elle doit être
inscrite quelque part, et la bonne mesure d'une réimplémentation n'est pas ce
qu'elle remplace : c'est ce qu'elle laisse dehors, lisible par autre chose
qu'elle-même.

**Elle dit ce que l'arrivée des machines qui écrivent change, et ce qu'elle ne
change pas.** Ce qu'elle ne change pas : un environnement où tout état est
inspectable, toute action traçable et tout résultat relisible par un humain
était un bon environnement avant qu'une machine y travaille, et il l'est resté
pour la raison inverse de celle qu'on croit — non pas parce que la machine s'y
débrouille bien, mais parce que nous pouvons vérifier ce qu'elle y a fait. Ce
qu'elle change : la population qui doit tenir les accords vient de s'élargir
d'un coup, et elle s'est élargie à des participants qui n'ont lu aucune
documentation interne. Par la règle, cela ne laisse qu'une direction possible
— les accords doivent devenir plus pauvres, plus publics et mieux datés — et
cela condamne une tentation précise : donner à une machine un accès riche et
privilégié que les autres programmes n'auraient pas. Ce serait la porte
réservée que cinquante ans d'architecture avaient évitée, installée pour un
motif de confort.

**Et elle dit à quoi on verrait qu'elle est fausse.** Une règle qui ne peut
pas être démentie ne vaut pas mieux que les trois affirmations de départ avant
qu'on les formule. Celle-ci serait démentie par un accord riche et durable :
une interface typée, publique, adoptée par des auteurs qui ne se parlent pas,
et tenue sans rupture pendant plusieurs décennies à l'échelle d'un système
entier. Elle serait démentie aussi par le cas inverse — un accord pauvre qui
s'effondre à mesure que sa population s'élargit, non pas faute d'outils, mais
parce que sa pauvreté même l'empêcherait de servir. Le lecteur qui trouve un
de ces deux cas a mieux travaillé que ce livre, et c'est la bonne manière de
le refermer.

Il y a enfin une dernière raison de ne pas s'en passer, et elle n'a rien de
technique. Un environnement dont la matière est du texte est un environnement
qu'on peut apprendre, montrer, corriger et transmettre. Les commandes de ce
livre s'écrivent, se lisent à voix haute, se collent dans un message, se
versionnent et se relisent dix ans plus tard. Ce n'est pas la nostalgie d'une
époque sans souris : c'est la seule forme connue sous laquelle un savoir
opératoire se conserve sans son outil.

Le dernier mot appartient à la seule propriété qui résume toutes les autres.
N'importe quel programme peut entrer dans cet environnement sans demander la
permission. C'est par cette porte que sont entrés les filtres des années
soixante-dix, les moteurs analytiques des années deux mille dix et les agents
logiciels de cette décennie-ci. Elle est ouverte parce qu'elle est pauvre, et
elle restera ouverte aussi longtemps que personne n'essaiera de l'enrichir.

---

## Note de production

Cette conclusion est un brouillon. Elle ne contient aucune commande et ne
démontre rien par elle-même : tout ce qu'elle affirme est établi dans les
chapitres, et elle doit être relue en dernier, après la rédaction
définitive de l'avant-propos, pour que les trois conséquences soient énoncées
dans les mêmes termes aux deux bouts du livre.

**Points à vérifier** avant publication :

- l'accord mot pour mot entre les trois conséquences de l'avant-propos et leur
  reprise ici ; si l'avant-propos est reformulé, cette section doit l'être
  aussi ;
- l'absence de recouvrement avec la fin du chapitre *Le texte à l'épreuve de
  l'IA* et avec le bilan du chapitre *Emacs : tout faire dans un seul programme* :
  les trois textes disent la même chose à trois échelles, et il faut que la
  progression se sente à la lecture suivie ;
- la décision éditoriale sur la mention d'un modèle de langage dans la
  rédaction du livre, qui concerne l'avant-propos et le chapitre sur l'IA, et
  dont dépend le ton du paragraphe sur les machines qui écrivent.

**Placement.** Cette conclusion n'appartient à aucune partie. À la conversion,
elle se compose comme l'avant-propos : titre de niveau 1, pas de numéro de
chapitre, entrée dans la table des matières au même niveau que les parties.
