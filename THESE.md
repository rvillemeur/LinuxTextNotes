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
- **Chapitre *La machine à mettre en page*, section *Tout piloter depuis la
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
