# Annexe B — Les mécanismes internes de groff

> Brouillon de rédaction. Cette annexe reprend l'ancienne première section du
> chapitre *Groff sous le capot* (aujourd'hui *La chaîne de composition autour
> de groff*), déplacée le
> 11 décembre 2026 à la demande de l'auteur.

Le chapitre *Composer avec groff* suffit pour écrire un livre, et le
chapitre *La chaîne de composition autour de groff* pour le produire de bout
en bout. Cette annexe s'adresse à qui veut écrire ses propres macros, ou
comprendre pourquoi un titre reste seul en bas de page. Elle décrit d'abord
le fonctionnement interne du formateur, puis la façon d'écrire ses propres
macros et de les rassembler dans un fichier de style.

Prenons un problème concret. Une note de bas de page doit se placer en bas de
la page où se trouve son appel. Mais au moment où l'auteur écrit l'appel, on
ne sait pas encore sur quelle page il tombera, ni combien de place prendra la
note, ni si une autre note la précède, ni si elle débordera. La mise en page
ne se fait donc pas ligne à ligne : il faut mesurer, décider, et parfois
revenir en arrière.

groff s'appuie pour cela sur quatre mécanismes.

---

## B.1 Les environnements : des piles d'état typographique

Un *environnement* est un ensemble complet d'état typographique : police,
corps, interligne, longueur de ligne, retrait, alignement, centrage, mode
remplissage, tabulations, **et la ligne en cours de composition**.

```
.ev notes          bascule dans l'environnement « notes »
.ev                revient au précédent
.evc source        copie l'état de « source » dans l'environnement courant
```

Les environnements forment une pile : `.ev nom` empile, `.ev` sans argument
dépile. On en crée autant qu'on veut, simplement en utilisant un nom nouveau.

L'environnement contient tout ce qui sert à fabriquer les lignes. Il ne
contient **pas** les registres, les chaînes, les macros, le numéro de page ni
la position verticale, qui restent globaux. Cette répartition correspond au
besoin : on veut composer une note de bas de page en corps 9 sur une longueur
réduite sans perturber le paragraphe en cours, mais on veut que le compteur de
notes soit partagé.

`-ms` déclare plusieurs environnements dont le nom indique l'usage : `0` pour
le corps du texte, `h` pour les titres, `fn` pour les notes, `k` pour les
blocs insécables, `nf` pour le texte non rempli.

Un piège classique produit un symptôme incompréhensible. La ligne en cours
appartient à l'environnement : si on change d'environnement au milieu d'une
ligne, elle n'est pas vidée, mais *suspendue*. Au retour, les mots laissés en
suspens reprennent leur place et se mélangent avec ce qui a été écrit
entre-temps. C'est pourquoi presque chaque `.ev` de `s.tmac` est précédé d'un
`.br` : il faut couper la ligne avant de changer d'environnement.

Une construction plus avancée de `s.tmac` surprend la première fois : elle se
sert du nom de l'environnement courant comme espace de noms. Le registre
`\n[.ev]` contient ce nom, et on peut construire un nom de registre avec :

```
.nr \n[.ev]:il 0
```

Dans l'environnement `fn`, cela définit le registre `fn:il` ; dans `h`,
`h:il`. Le même code gère ainsi un registre distinct par environnement. La
requête `.aln`, qui crée un alias de registre, complète le dispositif : `.aln
\n[.ev]:PS PS` fait que le nom public `PS` désigne le registre privé de
l'environnement courant. On obtient à la main l'équivalent d'une variable
locale, ce qui montre bien que le langage n'en a pas.

---

## B.2 Les diversions : capturer pour mesurer

Une *diversion* est un tampon nommé qui reçoit du texte **déjà mis en forme**,
au lieu de l'envoyer sur la page.

```
.di NOM        détourne la sortie vers NOM, en écrasant
.da NOM        détourne en ajoutant à la fin
.di            ferme la diversion courante
.NOM           rejoue la diversion, comme une macro
.rm NOM        libère le tampon
.rn A B        renomme
```

Son intérêt tient à ceci : à la fermeture, groff renseigne deux registres :

```
\n[dn]         hauteur de ce qui vient d'être capturé
\n[dl]         largeur maximale rencontrée
```

`\n[.z]` donne le nom de la diversion en cours d'écriture, ou la chaîne vide
si l'on écrit sur la page.

Le principe est toujours le même :

```
capturer  →  mesurer  →  décider  →  rejouer  →  libérer
```

Par exemple, pour un bloc qu'on veut garder entier :

```
.de BLOC_INSECABLE
.br
.di bloc*div
..
.de BLOC_INSECABLE_FIN
.br
.di
.ie \\n[dn]>\\n[.t] \{\
.  bp
.  bloc*div
.\}
.el .bloc*div
.rm bloc*div
..
```

Autrement dit : capturer le bloc, mesurer sa hauteur, la comparer à la place
restante sur la page, et si le bloc ne tient pas, changer de page avant de le
rejouer. Ces quatorze lignes contiennent tout l'algorithme des blocs
insécables.

`-ms` utilise des diversions de trois façons différentes.

*La page de titre.* `.TL` et `.AU` ne composent rien tout de suite : ils
capturent le titre dans `cov*tl-div` et chaque auteur dans `cov*au-div!N`.
Quand le document commence, le paquet connaît la hauteur totale, peut centrer
verticalement l'ensemble, puis le rejoue.

*Les notes de bas de page.* `.FS` ouvre `fn@div`, `.FE` la ferme. Le paquet
connaît alors `\n[dn]`, la hauteur de la note. Il remonte la trappe de bas de
page d'autant, et la note se compose dans l'espace ainsi réservé. C'est la
réponse au problème posé au début de cette annexe.

*Les blocs flottants.* `.KF` capture le bloc dans `kp@fdiv`, qui est ensuite
*renommé* pour entrer dans une file d'attente : `kp@div!0`, `kp@div!1`, avec
leurs hauteurs dans `kp*ht!N` et deux registres, `kp@head` et `kp@tail`, pour
le début et la fin de la file. À chaque nouvelle page, le paquet regarde si le
premier flottant de la file tient, et le place si c'est le cas. groff n'a pas
de tableaux, mais une diversion renommée, avec des noms construits, en tient
lieu.

Détail utile : `\!` en tête de ligne, dans une diversion, rend la ligne
*transparente*. Elle n'est pas interprétée au moment de la capture, mais
transmise telle quelle et interprétée au rejeu. C'est ainsi qu'une requête
traverse une diversion, ce qui devient nécessaire dès qu'une diversion en
contient une autre.

---

## B.3 Les trappes : la position déclenche le code

Une *trappe* associe une macro à une position verticale. Quand la composition
atteint cette position, groff appelle la macro.

```
.wh 0 EN_TETE          trappe à 0, c'est-à-dire en haut de page
.wh -2.5c PIED         trappe à 2,5 cm du bas (valeur négative = depuis le bas)
.ch PIED -3c           déplace une trappe déjà posée
.dt 10v MACRO          trappe dans une diversion, à 10 interlignes
.it 3 MACRO            trappe après 3 lignes d'entrée
.em MACRO              macro à appeler à la toute fin de l'entrée
```

C'est le mécanisme de pagination : rien d'autre ne décide où une page
s'arrête. Le registre qui commande toutes les décisions est :

```
\n[.t]         distance d'ici à la prochaine trappe
```

Dès qu'une macro doit se demander « est-ce que ça tient ? », la réponse
s'obtient en comparant avec `\n[.t]`. La forme habituelle, déjà vue :

```
.ie \n[.t]>\n[dn] . rejouer_ici
.el . remettre_a_plus_tard
```

Dans `-ms`, tout repose sur trois trappes :

```
.wh 0            pg@top        en-tête, numéro de page, initialisation
.wh -\n[FM]u     pg@bottom     fin du corps : notes, pied, saut de page
.wh -\n[FM]u/2u  pg*footer     centre du pied de page
```

Les trois cas particuliers s'y ajoutent en déplaçant des trappes.

Les notes de bas de page déplacent `pg@bottom` vers le haut après avoir mesuré
leur diversion : `.nr fn*page-bottom-pos -\n[dn]` puis `.ch pg@bottom
\n[fn*page-bottom-pos]u`.

![Placement d'une note de bas de page : la trappe initiale, la note capturée et
mesurée, la trappe remontée de `dn`](assets/note-bas-de-page.png)

Le débordement d'une note trop longue est attrapé par une trappe temporaire,
qui ouvre `fn@overflow-div` : le reste de la note est capturé et sera rejoué
sur la page suivante.

La page de titre, elle, ne doit avoir ni en-tête ni pied de page. Une limite
du langage apparaît alors : aucune requête ne permet de *retirer* une trappe
de page sans en poser une autre. `-ms` contourne le problème en déplaçant les
trappes gênantes hors d'atteinte, à `\n[.p]u*2u`, soit deux fois la hauteur de
page, puis en les remettant en place. Ce contournement est dans le code depuis
des décennies, et il fonctionne.

Enfin, `.em pg@end-text` installe la macro de fin d'entrée, qui appelle
`pg@super-eject` : une boucle de `.bp` tant qu'il reste un flottant dans la
file ou une note en attente. Sans elle, le dernier flottant du document serait
perdu.

---

## B.4 Les registres d'état

groff expose son état interne en lecture seule. Ce sont ces registres qui
permettent aux macros de prendre des décisions. On peut les classer en six
familles.

**Position verticale**

| Registre | Contenu |
|---|---|
| `\n[nl]` | position verticale de la dernière ligne émise |
| `\n[.d]` | position courante dans la diversion ou la page |
| `\n[.h]` | position la plus basse atteinte (*high-water mark*) |
| `\n[.t]` | distance jusqu'à la prochaine trappe |
| `\n[.p]` | hauteur de page |

**Page**

| Registre | Contenu |
|---|---|
| `\n[%]` | numéro de page courant |
| `\n[.pe]` | vrai pendant un saut de page |
| `\n[.ne]` | espace demandé par le dernier `.ne` |
| `\n[.trunc]` | espace tronqué par la dernière trappe |

**Géométrie de ligne**

| Registre | Contenu |
|---|---|
| `\n[.l]` | longueur de ligne |
| `\n[.i]` | retrait courant |
| `\n[.k]` | largeur déjà remplie dans la ligne en cours |
| `\n[.n]` | largeur de la dernière ligne émise |
| `\n[.v]` | interligne |
| `\n[.j]` | mode d'alignement : 0 gauche, 1 justifié, 3 centré, 5 droite |
| `\n[.u]` | 1 si le remplissage est actif |

**Police**

| Registre | Contenu |
|---|---|
| `\n[.f]` | numéro de police courante |
| `\n[.fn]` | nom de la police courante |
| `\n[.fam]` | famille courante |
| `\n[.s]` | corps, en points |
| `\n[.ps]` | corps, en unités du périphérique |
| `\n[.ev]` | nom de l'environnement courant |

**Diversion et mesure**

| Registre | Contenu |
|---|---|
| `\n[.z]` | nom de la diversion en écriture, vide si on est sur la page |
| `\n[dn]` | hauteur de la dernière diversion fermée |
| `\n[dl]` | largeur maximale de la dernière diversion fermée |
| `\n[.w]` | largeur du dernier caractère composé |
| `\n[.cht]` | hauteur au-dessus de la ligne de base |
| `\n[.cdp]` | profondeur sous la ligne de base |

**Source et périphérique**

| Registre | Contenu |
|---|---|
| `\n[.F]` | nom du fichier source courant |
| `\n[.c]` | numéro de ligne dans ce fichier |
| `\n[.H]` | résolution horizontale du périphérique |
| `\n[.V]` | résolution verticale, le quantum vertical |

`\n[.F]` et `\n[.c]` servent aux messages de diagnostic maison :

```
.de VERIFIE_FIGURE
.if !r FIG_LARGEUR \{\
.  tm \\n[.F]:\\n[.c]: ILLUSTRATION sans largeur
.\}
..
```

`.tm` écrit sur la sortie d'erreur, au format `fichier:ligne: message`, que
les mêmes outils savent lire que pour les erreurs de groff. C'est la
principale technique de débogage quand une macro se comporte mal : ajouter des
`.tm`, compiler, lire le journal.

---

## B.5 Vue d'ensemble

Les quatre mécanismes s'enchaînent en boucle :

> Les **registres d'état** sont lus par des **macros** et des **requêtes**, qui
> produisent du texte dans des **environnements**, texte qui peut être redirigé
> dans des **diversions**, dont la position de rejeu déclenche des **trappes**,
> qui rappellent des **macros**.

![Relations entre registres d'état, macros, environnements, diversions,
page et trappes](assets/boucle-machine.png)

La figure ci-dessus représente ces relations. Les registres d'état sont lus
par les macros et les requêtes, qui composent dans un environnement. Le texte
va directement sur la page, ou il est capturé dans une diversion, qui sera
rejouée sur la page plus tard. Quand la composition atteint la position d'une
trappe, la trappe appelle une macro. À la fermeture d'une diversion, groff
range sa hauteur et sa largeur dans `dn` et `dl` : c'est ce retour qui permet
de mesurer avant de décider.

La pagination n'est donc pas un calcul fait une fois pour toutes, mais une
boucle qui mesure sa propre sortie et s'ajuste. Sans ce retour, un formateur
ne saurait pas placer une note de bas de page.

Cette architecture date de 1973 et n'a pas changé. Comme le montre la
section *Les limites de groff et les autres outils*, elle diffère de celle de
TeX sur un point : elle est entièrement *locale* et *impérative*. Chaque
décision se prend avec l'état du moment, sans vue d'ensemble du document. Elle
est donc prévisible et facile à suivre et à déboguer, mais typographiquement
moins bonne qu'un algorithme global.

---

## B.6 Écrire ses propres macros

Le principe est simple, mais demande de la rigueur : **on n'écrit pas de mise
en page dans le texte**. On écrit des macros qui nomment des intentions, on
les rassemble dans un fichier de style, et le texte n'appelle plus que ces
noms.

### Définir une macro

```
.de NOM
.   requêtes et texte
.   autant de lignes qu'on veut
..
```

`.de` ouvre la définition, et `..` seul sur sa ligne la ferme. La variante
`.de1` définit la macro avec le mode de compatibilité désactivé, ce qui est
préférable pour du code neuf.

Les arguments sont repérés par leur position, et c'est le premier point
d'attention :

```
\$1 … \$9       arguments 1 à 9
\$[10]          argument 10 et au-delà
\$*             tous les arguments, séparés par des espaces
\$@             tous les arguments, chacun entre guillemets
\$#             nombre d'arguments reçus
\$0             nom sous lequel la macro a été appelée
```

Dans le corps d'une macro, ces séquences s'écrivent avec un antislash
**doublé** : `\\$1` et non `\$1`. Le paragraphe suivant explique pourquoi.

Un argument contenant des espaces doit être passé entre guillemets à l'appel :
`.TITRE "Un titre long"`. Sans guillemets, `Un`, `titre` et `long` sont trois
arguments.

### Le piège du doublement de l'antislash

Dans un corps de macro, il faut écrire `\\$1` et non `\$1`, `\\n[reg]` et non
`\n[reg]`. La raison est que le corps est lu une première fois à la définition
et une seconde à l'appel. Un `\` simple est consommé au moment de la
définition ; le doubler le fait survivre jusqu'à l'appel.

Voici l'erreur et son effet. Une macro d'encadré qui sauvegarde la géométrie
avant de la modifier, écrite avec un seul antislash :

```
.ll 60n
.de ENCADRE
.br
.nr enc*in \n[.i]
.nr enc*ll \n[.l]
.in +4n
.ll -4n
..
.de ENCADRE_FIN
.br
.in \n[enc*in]u
.ll \n[enc*ll]u
..
```

À la compilation, le texte qui suit `.ENCADRE_FIN` sort en colonne, un mot par
ligne, précédé d'une avalanche de `warning: cannot break line`.
L'explication : `\n[.l]` a été évalué au moment de la *définition* de la
macro, et non à son appel. Le registre `enc*ll` contient donc une valeur sans
rapport, et la restauration ramène la longueur de ligne presque à zéro.

La correction est de doubler les antislashs, et rien d'autre :

```
.de ENCADRE
.br
.nr enc*in \\n[.i]
.nr enc*ll \\n[.l]
.in +4n
.ll -4n
.sp 0.5v
..
.de ENCADRE_FIN
.br
.sp 0.5v
.in \\n[enc*in]u
.ll \\n[enc*ll]u
..
```

On retrouve le rendu attendu : un bloc en retrait des deux côtés, puis le
retour à la pleine largeur.

Dans le corps d'une macro, tout `\` qui doit agir *à l'appel* se double. La
seule exception courante est le commentaire `\"`, qu'on veut voir disparaître
dès la définition.

### Il n'y a pas de portée locale

Registres, chaînes et macros sont **globaux**. Une macro qui modifie `\n[.in]`
sans le restaurer casse la mise en page de tout ce qui suit. Une macro qui
pose un registre nommé `i` écrase celui du voisin.

Deux habitudes compensent cette absence, et il faut les appliquer
systématiquement.

**Sauvegarder et restaurer explicitement**, comme dans `ENCADRE` ci-dessus :
on copie l'état dans un registre à soi, on le modifie, et la macro de
fermeture le rétablit.

**Préfixer les noms.** Tout registre interne porte un préfixe qui désigne son
propriétaire, avec un séparateur qu'on n'utilise pas dans un nom public :
`enc*in`, `nh*hl`, `pg@bottom`. Les caractères `*`, `@` et `:` sont les
séparateurs traditionnels, parce qu'ils ne gênent pas l'analyseur et signalent
au lecteur que le nom est privé.

Il ne faut jamais définir une macro portant le nom d'une requête que les
outils eux-mêmes envoient. Définir `.sp`, `.ft` ou `.ll` masque la requête
d'origine : le document compile toujours, mais la mise en page devient
inexplicable.

### Contrôle de flux

```
.if condition action                     exécution conditionnelle
.ie condition action                     si-alors…
.el action                               …sinon
.if cond \{\                             bloc multi-lignes
.   plusieurs lignes
.\}
.while condition \{\                     boucle
.   corps
.\}
```

Les conditions prennent plusieurs formes, et les plus utiles sont :

| Forme | Vrai si |
|---|---|
| `\\n[X]>10` | comparaison numérique |
| `'\\$1'FIN'` | l'argument 1 vaut exactement `FIN` |
| `n` | sortie en mode terminal (nroff) |
| `t` | sortie en mode composition (troff) |
| `d MACRO` | la macro est définie |
| `r REG` | le registre existe |
| `!cond` | négation |

Les conditions `n` et `t` sont la forme la plus ancienne de rendu
conditionnel : la même source peut choisir un soulignement pour le terminal et
un italique pour l'impression.

### Ouvrir et fermer un bloc

Un bloc qui a un début et une fin s'écrit avec deux macros, ou avec une seule
qui examine son premier argument. Le fichier de style de ce livre utilise la
seconde solution :

```
.de BLOC_CODE
.if '\\$1'END' \{\
.  fi
.  in 0
.  fam T
.  ps 11
.  vs 15p
.  sp 6p
.\}
.if !'\\$1'END' \{\
.  sp 6p
.  in 0.8c
.  fam C
.  ps 9
.  vs 11p
.  nf
.\}
..
```

Ce qui donne, à l'usage :

```
.BLOC_CODE
for f in *.mom; do
    soelim "$f" | preconv -e utf8
done
.BLOC_CODE END
```

La même macro a deux comportements, selon la valeur de son argument. À
l'ouverture, elle passe en chasse fixe, en corps 9 points avec un interligne
de 11 points, avec un retrait de 8 millimètres, et coupe le remplissage. À la
fermeture, elle rétablit les valeurs du corps de texte. Elle les rétablit *en
dur*, sans sauvegarde, parce que dans ce livre un bloc de code n'en contient
jamais un autre ; c'est un choix, et il est noté dans le fichier.

### Le fichier de style du livre

Le projet définit six macros. Les voici telles qu'elles figurent dans
`style.mom`, parce qu'elles forment un exemple complet et court de ce que veut
dire « personnaliser un document ».

Deux macros inline, qui ne font qu'envelopper du texte dans une police :

```
.de CMD
\f[CB]\\$1\f[]
..
.de TERM
\f[BI]\\$1\f[]
..
```

`.CMD ls` compose `ls` en chasse fixe grasse. `.TERM groff` compose le terme
en gras italique, pour sa première apparition. Ces macros s'insèrent dans la
phrase parce qu'elles ne contiennent aucune rupture : en mode remplissage, les
sauts de ligne autour de l'appel deviennent des espaces.

```
La commande
.CMD soelim
aplatit les inclusions.
```

Une troisième dans le même esprit, avec de la décoration :

```
.de TOUCHE
[\f[CB]\\$1\f[]]
..
```

`.TOUCHE Ctrl-C` donne `[Ctrl-C]`. Les crochets sont dans la macro, pas dans
le texte : si on décide plus tard de dessiner une vraie touche de clavier, un
seul endroit change.

Deux macros de bloc, `BLOC_CODE` vue plus haut et `NOTE`, sur le même patron
mais en jouant sur la longueur de ligne et le retrait des deux côtés :

```
.de NOTE
.if '\\$1'END' \{\
.  br
.  ll +1.2c
.  in -1.2c
.  ft R
.  sp 8p
.\}
.if !'\\$1'END' \{\
.  br
.  sp 8p
.  in +1.2c
.  ll -1.2c
.  ft I
.\}
..
```

Ici, les modifications sont *relatives* (`.in +1.2c` puis `.in -1.2c`). C'est
la façon la plus sûre de revenir à l'état initial sans registre de sauvegarde,
à condition que les deux appels aillent toujours par paire.

La sixième est la plus instructive, parce qu'elle fait un vrai calcul :

```
.de ILLUSTRATION
.\" $1=chemin  $2=légende  $3=largeur_mm
.nr mom*illus*w (\\$3*2835/1000)
.sp 8p
.PDFPIC -C -W \\n[mom*illus*w]p \\$1
.if !'\\$2'' \{\
.  br
.  sp 4p
.  ce 1
.  ft I
.  ps 9
\\$2
.  ps 11
.  ft R
.\}
.sp 8p
..
```

Trois points sont à remarquer.

D'abord la conversion d'unité. L'auteur veut indiquer une largeur en
millimètres, parce que c'est ce qu'on a en tête pour placer une figure sur une
page A4, alors que `.PDFPIC` attend des points. Le facteur est de 2,835 points
par millimètre, et comme groff ne calcule qu'en entiers, on écrit
`(\\$3*2835/1000)` : la multiplication d'abord, la division ensuite, pour ne
pas perdre les décimales.

Ensuite l'argument facultatif. `.if !'\\$2''` se lit « si l'argument 2 n'est
pas la chaîne vide ». La légende est donc facultative : `.ILLUSTRATION fig.pdf
"" 120` place l'image sans texte en dessous.

Enfin l'interface. L'appel ressemble à ceci :

```
.ILLUSTRATION chapitres/04-groff/assets/pipeline.pdf "Pipeline de compilation" 150
```

Un chemin, une légende, une largeur : aucune mention de police, de centrage,
d'espacement ou de taille de légende. Si la maquette change, avec une légende
en 8 points au lieu de 9 ou une image alignée à gauche au lieu d'être centrée,
on modifie une macro et les cent illustrations du livre suivent.

### Quatre règles

La démarche se résume en quatre règles, qui valent au-delà de groff.

**Nommer les intentions, pas les apparences.** La macro s'appelle `TERM` parce
que le texte veut dire « ceci est un terme technique introduit ici », et non
`GRAS_ITALIQUE`. Si le rendu change, le nom reste juste.

**Un seul endroit par décision.** Le corps du texte ne contient aucun
`\f[CB]`, aucun `.ps 9`, aucun `.in 0.8c`. Ces valeurs sont dans `style.mom`,
et nulle part ailleurs.

**Noter les compromis là où ils s'appliquent.** Le fichier de style du livre
explique en commentaire pourquoi le filet vertical à gauche des blocs de code
n'est pas implémenté : il faudrait des primitives PostScript embarquées, ou
une compilation en deux passes pour connaître à l'avance la hauteur du bloc.
Le retrait et la chasse fixe ont été retenus à la place. La question se
reposera, et la réponse est déjà là.

**Préfixer tout ce qui est privé.** `mom*illus*w` ne risque pas d'entrer en
conflit avec un registre de `-mom` ni avec un autre des nôtres.

Les paquets livrés avec groff appliquent ces quatre règles à une autre
échelle : `s.tmac` est fait comme `style.mom`, en plus long.

---

## Note de production

Les deux figures de l'annexe sont dessinées en `pic` dans
`chapitres/annexes/assets/` : `boucle-machine.pic` (section *Vue
d'ensemble*) et `note-bas-de-page.pic` (section *Les trappes : la position
déclenche le code*).
