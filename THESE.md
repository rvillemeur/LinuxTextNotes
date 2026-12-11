# La thèse du livre, ses forces et ses faiblesses

Document de travail, non destiné à la publication. Il garde la trace d'une
discussion du 3 décembre 2026 sur la solidité de la thèse défendue par le
livre, et sert de référence pour les corrections à apporter aux chapitres 1
à 11 et pour la rédaction du chapitre 12, *Le texte à l'épreuve de l'IA*.

---

## 1. La thèse, formulée

L'environnement texte sous Linux — un shell qui ordonnance des commandes, des
programmes qui lisent stdin et écrivent stdout, des fichiers de configuration
lisibles, un système de composition qui prend du texte en entrée — reste
pleinement pertinent aujourd'hui, malgré son âge et malgré l'accumulation
d'outils qui se sont déposés dessus.

C'est ce que les quatre premiers chapitres cherchent à établir.

---

## 2. Ce qui est tangible

La thèse tient. Mais pas pour la raison que les quatre chapitres mettent en
avant : ils argumentent par l'élégance — petits outils, composition,
longévité — et cet argument est faible parce qu'il est invérifiable. Il
relève du goût.

Les arguments solides sont empiriques, et trois d'entre eux sont récents.

**Un agent IA pilote une machine en écrivant du shell.** Pas par archaïsme :
parce que rien d'autre ne fonctionne aussi bien. Les harnais d'agents exposent
tous les mêmes trois primitives — lire un fichier, écrire un fichier, lancer
une commande. C'est le contrat du filtre de la section *Le texte comme
interface commune*, redécouvert par
des gens qui ne cherchaient pas à le redécouvrir. Les chapitres de ce livre
ont d'ailleurs été rédigés par ce moyen.

**L'infrastructure moderne est redevenue textuelle.** Kubernetes est du YAML,
Terraform du HCL, l'intégration continue du YAML dans un dépôt Git. Le format
d'échange du développement reste le diff unifié de 1990. L'industrie a eu
trente ans pour passer à autre chose, et a convergé vers « du texte dans un
dépôt de versions ».

**Il existe une boucle de rétroaction d'entraînement.** Les modèles de langage
sont entraînés sur cinquante ans de pages de manuel, de questions-réponses et
de scripts. Ils connaissent `awk` mieux que n'importe quel outil sorti en
2023. Cela verrouille l'écosystème texte pour une génération de plus,
indépendamment de ses mérites propres. Ce n'est pas un argument esthétique,
c'est de l'économie.

---

## 3. Ce qui est du souhait

Quatre points où le livre, dans son état actuel, se raconte une histoire.

**« Tout se pilote en ligne de commande » est vrai en principe, partiel en
pratique.** D-Bus est introspectable, mais trouver la bonne méthode demande
`busctl monitor` et de la patience, et le résultat casse à la version
suivante, parce que ces interfaces ne sont pas des contrats publics. Le
pilotage est total côté noyau et services système ; il est partiel et fragile
côté bureau. La note de production du chapitre *Piloter le système* le
reconnaît à demi-mot ; il
faut l'assumer dans le corps du texte.

**La survie du texte n'est pas que du mérite.** C'est aussi de la dépendance
au chemin. POSIX a gagné parce qu'il était là, pas seulement parce qu'il avait
raison. Un livre qui attribue cinquante ans de survie à la seule qualité de
conception se trompe d'une moitié.

**La vague JSON est un aveu, et la section *Texte contre objets : la
comparaison honnête* l'édulcore.** `jq`, `mlr`,
`--format json`, `ip -j` : lu autrement, c'est quarante ans de rustines sur
une interface insuffisante. La lecture du livre — « le mécanisme accepte des
outils neufs » — est juste, mais ce n'est pas la seule lecture possible. Dire
les deux rend le livre plus crédible, pas moins.

**Il manque un cas où le texte perd franchement.** Son absence fait basculer
le livre du côté du plaidoyer. Deux candidats honnêtes : l'analyse de données
à grande échelle, où l'on n'utilise pas `awk` sur des centaines de gigaoctets
mais un format colonnaire typé et un moteur vectorisé ; et le travail créatif
visuel, où la ligne de commande n'a rien à proposer. Un chapitre qui concède
cela devient crédible sur tout le reste.

---

## 4. Ce que l'IA change réellement

Pas ce qu'on craint. Elle ne rend pas les outils obsolètes — elle déplace leur
valeur.

**Avant, la valeur était dans la mémorisation.** Connaître
`sed -n '1!G;h;$p'` était un capital. Ce capital vient d'être dévalué, et il
faut le dire, parce que c'était le bénéfice implicite d'un livre de ce genre.

**Maintenant, la valeur est dans la vérification.** Le modèle écrit le
pipeline ; le lecteur doit savoir s'il est juste. Savoir que `sort` sans `-n`
place `10` avant `9`, que `cut` échoue sur les séparateurs répétés, que
`tr a-z A-Z` ne touche pas au `é` de `café`, que `sed -i` est irréversible :
ce savoir a pris de la valeur, pas perdu. C'est exactement ce que contient la
partie *Les outils en ligne de commande*, dans ses trois premiers chapitres.

**Le meilleur argument du livre n'est pas encore écrit** : l'environnement
texte est le seul où un humain peut auditer ce qu'une machine a fait. Un
pipeline se lit. On insère `| tee /tmp/etape3 |` et on regarde. Comparé à un
agent qui aurait cliqué dans une interface graphique ou appelé une API
d'objets, il ne reste rien à inspecter. La transparence du texte, commodité de
débogage en 1975, devient une propriété de gouvernance en 2026.

---

## 5. Verdict

La thèse n'est pas une vue de l'esprit. Mais le livre défend la bonne thèse
avec les arguments de 1999, alors que les meilleurs arguments datent de 2024
et sont à portée de main.

D'où le chapitre *Le texte à l'épreuve de l'IA*, qui doit faire trois
choses :

1. énoncer les limites réelles, sans les adoucir ;
2. expliquer pourquoi un agent pilote une machine en shell, et ce que cela
   prouve ;
3. montrer le déplacement de la mémorisation vers la vérification, et
   l'auditabilité comme propriété nouvelle.

Il fait basculer le livre de « hommage à des outils anciens » à « explication
de pourquoi ces outils viennent de redevenir centraux », et il justifie
rétroactivement la phrase de la section *Ce que les outils nous apprennent*
— « ce n'est pas de la
nostalgie » — qui est pour l'instant affirmée et non démontrée.

---

## 6. Corrections à apporter aux chapitres 1 à 11

À faire avant publication, dans l'ordre d'importance.

- **Chapitre *Piloter le système*, section *L'inventaire, par domaine*** :
  remplacer l'affirmation absolue « tout ce
  qu'une machine Linux sait faire est accessible depuis la ligne de commande »
  par la version vérifiable, et annoncer que le chapitre 12 en donne les
  limites.
- **Chapitre *Piloter le système*, section *Son, périphériques et bureau*** :
  dire explicitement que le pilotage du bureau
  dépend d'interfaces non contractuelles, et que c'est la zone la plus fragile
  du chapitre.
- **Chapitre *Fichiers, formats et objets*, section *Texte contre objets : la
  comparaison honnête*** : donner les deux lectures de la vague JSON, pas
  une seule. Ajouter le cas de l'analyse de données massives comme exemple de
  défaite franche du modèle texte.
- **Chapitre *Piloter le système*, section *Ce que les outils nous
  apprennent*** : retirer ou nuancer « ce n'est pas de la
  nostalgie », et renvoyer au chapitre 12, qui le démontre au lieu de
  l'affirmer.
- **Chapitre *Groff sous le capot : la machine à mettre en page*, section *Tout piloter depuis la
  ligne de commande*** : la phrase annonçant que la partie *Les outils en
  ligne de commande*
  développera l'argument sur tous les domaines doit maintenant renvoyer aussi
  au chapitre 12.
- **Partout** : ajouter la dépendance au chemin comme facteur de survie, à
  côté de la qualité de conception.

---

## 7. Références à vérifier pour le chapitre 12

Points factuels du chapitre 12 à confirmer avant publication, le modèle qui a
aidé à la rédaction ayant une date de connaissance arrêtée à mai 2026 :

- l'état et la version de la spécification du Model Context Protocol ;
- les chiffres de performance comparant un pipeline de texte à un moteur
  colonnaire sur un jeu de données de l'ordre de la centaine de gigaoctets —
  à mesurer soi-même plutôt qu'à citer ;
- la part réelle des configurations d'infrastructure en YAML, si un chiffre
  est donné ;
- l'état de `nushell`, de `jq` et de Miller à la date de publication.

---

## 8. Pourquoi le terminal a été systématiquement mis de côté

Question posée le 4 décembre 2026, après la rédaction du chapitre sur Emacs :
la plupart des outils décrits par ce livre l'ont déjà été ailleurs, mais
presque jamais le terminal lui-même. L'originalité tiendrait donc à ce seul
point, et le reste aurait pu être écrit il y a trente ans sans changer grand
chose. Cinq causes à cette omission, aucune mystérieuse.

**1. Il n'était pas un sujet, il était le lieu.** En 1984, le terminal est la
pièce où l'on se trouve. On n'écrit pas un chapitre sur l'air de la pièce. Les
livres décrivent ce qui varie — le shell, les outils —, pas l'invariant. Le
tty n'est devenu descriptible qu'une fois qu'il a cessé d'être le seul endroit
possible, c'est-à-dire après la victoire du bureau graphique. À ce moment-là,
plus personne ne voulait écrire dessus.

**2. La littérature s'est coupée en deux, et le tty est tombé dans la fente.**
Il est traité, mais par le bas : *Advanced Programming in the UNIX
Environment* chapitres 18 et 19, *The Linux Programming Interface* chapitres
62 et 64, *Linux Device Drivers* chapitre 18. Tous parlent `termios`,
`tcsetattr()` et `openpty()`, à des programmeurs en C. Les livres
d'utilisateur, eux, s'arrêtent à « tapez `Ctrl-C` ». Entre les deux manque
l'étage où `Ctrl-C` est un caractère reconnu par une discipline de ligne, qui
envoie un signal au groupe de processus de premier plan — l'étage qui explique
le contrôle des tâches, l'existence de `stty`, et pourquoi un même programme
ne se comporte pas de la même façon devant un terminal et devant un tube.
C'est exactement l'étage de ce livre. Cette cause est maintenant écrite dans
l'avant-propos, section *Pourquoi un livre de plus*.

**3. Le terminal est gênant à défendre.** C'est un sédiment : ADM-3A, VT100,
terminfo, séquences ECMA-48 appliquées à moitié. Les auteurs qui voulaient
enseigner du design y voyaient un mauvais exemple de design, et le renvoyaient
en annexe sous forme de table de codes. Admettre le tty dans l'argumentaire
Unix oblige à dire que l'interface la plus utilisée du système émule un
appareil de 1978. *The Art of Unix Programming* préfère ne pas.

**4. Commercialement, le sujet paraissait mourant entre 1995 et 2010.** Le
lectorat visé était « apprenez bash pour survivre sur le serveur » : des
outils, encore des outils.

**5. Il ne cassait jamais.** Une interface qui ne se casse pas ne crée aucune
demande de documentation. Le pty est l'une des rares couches que personne n'a
eu à remplacer, donc l'une des rares que personne n'a eu à expliquer.

Reste que la matière existe hors des livres : *The TTY demystified* de Linus
Åkesson (2008) est le meilleur texte sur le sujet, et c'est un billet. La
couche n'est pas absente de la documentation, elle est absente du format
livre.

---

## 9. Ce qui fait réellement l'originalité

Pas le chapitre sur le terminal seul : ce serait un bon chapitre de plus.
L'originalité est l'articulation — mettre le tty, les tubes, les outils et
groff dans un même raisonnement, puis attaquer ce raisonnement. *The Unix
Programming Environment* décrit, *The Art of Unix Programming* philosophe,
*Advanced Programming in the UNIX Environment* spécifie. Aucun des trois ne
formule une thèse falsifiable puis n'essaie de la casser. C'est ce que font
les deux chapitres de la cinquième partie, et c'est plus rare qu'un chapitre
sur `termios`.

Corollaire pour la relecture : les parties I à IV ne sont pas la thèse, elles
sont le corpus de preuves. La thèse est dans l'avant-propos et dans la
cinquième partie. L'impression que « tout cela aurait pu être écrit en 1999 »
vient de ce qu'on regarde les preuves et non la démonstration.

**La réponse au reproche d'avoir trente ans de retard.** En 1999, cet
argument n'était pas démontrable : soit un lieu commun que personne ne
discutait, soit une position en train de perdre, au moment où l'interface
graphique emportait tout et où un plaidoyer pour le texte se lisait comme un
refus du progrès. Dans les deux cas, il manquait la seule chose qui tranche,
le résultat. Ce résultat existe maintenant : l'interface n'a pas été
remplacée, ses couches ont été réécrites sous un nom stable, et un entrant que
personne n'avait prévu est entré par la même porte pauvre sans qu'on lui en
perce une autre. Ce livre n'est pas celui de 1999 avec près de trente ans de
retard, c'est le même livre avec près de trente ans de résultats. Formule
retenue par l'auteur ; elle clôt désormais la section *Pourquoi un livre de
plus*.

---

## 10. L'appétit pour l'environnement texte : ce qui est mesurable

L'appétit observé depuis quelques années a des causes nommables : le travail
est parti sur des machines distantes, des conteneurs et des chaînes
d'intégration, où aucun bureau n'existe ; `ssh` est redevenu l'interface
normale ; une génération d'outils en mode texte a été écrite par choix et non
par contrainte ; et la vague des agents a fait de la ligne de commande la
surface native d'un nouvel acteur.

Mais le fait le plus parlant est ailleurs, et il est daté : **on écrit encore
des émulateurs de terminal**. Alacritty et kitty en 2017, WezTerm en 2019,
foot en 2020 pour Wayland, Ghostty en 2024 — en langages récents, plusieurs
avec un rendu par le processeur graphique, pendant que presque toutes les
autres catégories d'applications de bureau migraient vers le navigateur.
Personne ne réécrit depuis zéro un émulateur pour une interface morte. Ce
paragraphe est maintenant dans l'ouverture de la partie *Le terminal*.

**À vérifier avant publication.** Ces cinq années proviennent de tables
comparatives secondaires, pas de l'historique des dépôts. Elles doivent être
confirmées projet par projet, car l'argument tient à leur concentration dans
une seule décennie. Le point est inscrit dans la note de production du
chapitre *Codes de contrôle et interfaces texte*.
