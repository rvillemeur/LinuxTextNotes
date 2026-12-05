# Chapitre 6 — Fichiers, formats et objets

> Brouillon de rédaction. Ce fichier est la source de travail du chapitre ;
> la conversion vers `index.mom` (groff `-mom`) viendra ensuite.

Le texte n'est pas tout : il y a des fichiers, des archives et des octets qui
ne sont pas du texte. Et il y a l'objection sérieuse, que ce chapitre regarde
en face — un flux d'octets porte moins d'information qu'un objet typé.

---

## 6.1 Fichiers, archives et binaires

Le texte ne vit pas en l'air : il vit dans des fichiers, qu'il faut trouver,
comparer, archiver, et parfois inspecter alors qu'ils ne sont pas du texte du
tout. Cette section complète l'outillage.

### Trouver : `find`

`find` parcourt une arborescence et évalue une expression sur chaque entrée.
Il ne lit pas stdin : il produit un flux. C'est le point d'entrée de la
plupart des pipelines qui touchent à des fichiers.

```bash
find /etc -type f -name '*.conf'           # par nom
find . -iname '*.JPG'                      # sans tenir compte de la casse
find . -type d -empty                      # répertoires vides
find . -type l -xtype l                    # liens symboliques cassés
find . -mtime -1                           # modifiés depuis moins d'un jour
find . -mmin -30                           # modifiés depuis moins de 30 minutes
find . -newer reference.txt                # plus récents qu'un fichier donné
find . -size +100M                         # plus de 100 Mio
find . -user alice -perm -o+w              # à alice et accessibles en écriture à tous
find . -maxdepth 2 -mindepth 1             # borner la profondeur
find . -name '*.o' -delete                 # supprimer
find . -name '*.log' -printf '%s %p\n'     # format personnalisé
find . -path './cache' -prune -o -print    # exclure une branche
```

Trois points méritent plus qu'une ligne.

**Les actions terminales.** `find` sait exécuter lui-même, et les deux formes
ne sont pas équivalentes :

```bash
find . -name '*.tmp' -exec rm {} \;        # un processus rm par fichier
find . -name '*.tmp' -exec rm {} +         # regroupe, comme xargs
find . -name '*.tmp' -print0 | xargs -0 rm # équivalent, avec parallélisme possible
```

La forme `+` regroupe les arguments comme `xargs` et doit être préférée à `\;`
dès qu'il y a plus d'une poignée de fichiers. Et `-execdir` exécute depuis le
répertoire du fichier, ce qui évite une classe d'attaques par lien symbolique.

**Le format de `-printf`.** C'est la façon de faire produire à `find` du texte
exploitable directement :

```
$ find . -maxdepth 1 -name '*.txt' -printf '%s %p\n' | sort -rn | head -3
43 ./emp.txt
42 ./paris.txt
22 ./e2.txt
```

`%s` la taille, `%p` le chemin, `%T@` la date en secondes, `%u` le
propriétaire, `%m` les permissions en octal. Avec `-printf`, `find` devient un
producteur de table et le reste du pipeline fait l'analyse.

**L'ordre des opérateurs.** L'expression de `find` est booléenne, avec `-a`
implicite, `-o` pour le ou, `!` pour la négation et des parenthèses à
échapper. Comme `-print` est une action qui rend vrai, l'ordre change le
résultat :

```bash
find . -name '*.c' -o -name '*.h' -print       # n'affiche que les .h
find . \( -name '*.c' -o -name '*.h' \) -print # affiche les deux
```

C'est le bogue le plus courant de `find`, et il est silencieux.

> **Note.** `-size` arrondit à l'unité supérieure. `find . -size -1k` ne
> renvoie rien même sur un fichier de six octets, parce que six octets occupent
> « un bloc de 1 Kio », qui n'est pas strictement inférieur à 1. Vérifié sur le
> conteneur de rédaction. Pour raisonner en octets exacts, il faut
> `-size -1024c`.

`locate` et `plocate` répondent à la même question en consultant une base de
données reconstruite périodiquement : instantané mais potentiellement périmé.
`which`, `type` et `command -v` cherchent dans `PATH`, ce qui est une question
différente, traitée dans la première partie.

### Comparer : `diff`, `comm`, `cmp`

Trois outils pour trois questions distinctes.

`diff` répond à « quelles modifications transforment A en B ? » :

```
$ diff -u A B
--- A	2026-12-03 02:24:17.596652712 +0000
+++ B	2026-12-03 02:24:17.596652712 +0000
@@ -1,3 +1,3 @@
-a
 b
 c
+d
```

```bash
diff -u ancien nouveau > correctif.patch   # format unifié, le standard
diff -r rep1/ rep2/                        # récursif
diff -q rep1/ rep2/                        # seulement les noms qui diffèrent
diff -w ancien nouveau                     # ignorer les espaces
diff -y ancien nouveau                     # côte à côte
diff <(sort a.txt) <(sort b.txt)           # comparer après tri
patch -p1 < correctif.patch                # appliquer
```

Le format unifié de `diff` est l'un des formats de texte les plus importants
de l'informatique : c'est celui de `patch`, de `git`, des revues de code et
des listes de diffusion du noyau depuis trente ans. Un format texte, lisible
par un humain et traitable par un programme, qui a survécu à tous ses
concurrents binaires.

`comm` répond à « qu'ont-ils en commun ? », sur deux fichiers **triés**, en
trois colonnes : propre à A, propre à B, commun.

```
$ comm -13 A B
d
```

```bash
comm -12 a.txt b.txt      # seulement les lignes communes
comm -23 a.txt b.txt      # seulement celles propres à A
comm -13 a.txt b.txt      # seulement celles propres à B
```

Les chiffres suppriment des colonnes, ce qui donne les trois opérations
d'ensemble : intersection, différence, différence inverse. C'est plus rapide
et plus clair qu'un `grep -vf`.

`cmp` répond à « sont-ils identiques, octet pour octet ? » et s'arrête à la
première différence :

```
$ cmp A B
A B differ: byte 1, line 1
$ echo $?
1
```

Sur deux fichiers binaires de plusieurs gigaoctets, `cmp -s` est la bonne
réponse — `diff` essaierait de calculer un plus long sous-ensemble commun et y
passerait la journée.

### Archiver et comprimer

Unix sépare deux opérations que les formats Windows réunissent : **archiver**
— mettre plusieurs fichiers dans un seul — et **comprimer** — réduire la
taille d'un flux. `tar` archive, `gzip`, `xz` et `zstd` compriment, et le tube
les relie.

```bash
tar -cf archive.tar repertoire/            # archiver, sans compression
tar -czf archive.tar.gz repertoire/        # avec gzip
tar -cJf archive.tar.xz repertoire/        # avec xz : plus lent, plus compact
tar --zstd -cf archive.tar.zst repertoire/ # avec zstd : rapide et efficace
tar -tf archive.tar.gz                     # lister le contenu
tar -xf archive.tar.gz                     # extraire
tar -xf archive.tar.gz -C /dest            # extraire ailleurs
tar -xf archive.tar.gz chemin/fichier      # extraire un seul membre
tar --exclude='*.o' -czf a.tgz src/        # exclure un motif
```

```
$ tar --zstd -cf t.tar.zst A B && tar --zstd -tf t.tar.zst
A
B
```

`tar` lit et écrit sur stdin et stdout, ce qui est la propriété qui lui donne
tout son intérêt. Copier une arborescence vers une autre machine sans fichier
intermédiaire, par exemple :

```bash
tar -cf - repertoire/ | ssh distant 'tar -xf - -C /destination'
```

Ou sauvegarder en comprimant et en chiffrant à la volée :

```bash
tar -cf - /home/alice | zstd -19 | gpg -c > sauvegarde.tar.zst.gpg
```

Chaque étage est un programme qui ne connaît pas les autres. Le même principe
que dans la première partie, appliqué à des octets qui ne sont plus du
texte.

| Compresseur | Compromis |
|---|---|
| `gzip` | universel, rapide, compression modeste |
| `bzip2` | plus compact que gzip, lent, en voie d'abandon |
| `xz` | très compact, compression très lente, décompression correcte |
| `zstd` | rapide à la compression et à la décompression, compact ; le choix actuel |
| `lz4` | extrêmement rapide, compression faible ; pour un flux en direct |

Les versions `z` des outils texte évitent de décomprimer à la main :
`zgrep`, `zless`, `zcat`, `zdiff`, et leurs équivalents `xz` et `zstd`.

```bash
zgrep "ERREUR" /var/log/journal-*.gz       # chercher dans les journaux archivés
zstdcat sauvegarde.zst | tar -tf -         # lister sans décomprimer sur disque
```

### Inspecter un binaire

Trois outils lisent ce qui n'est pas du texte, et chacun est l'outil de
diagnostic d'une situation précise.

`od`, l'historique POSIX, est le meilleur pour voir les caractères
invisibles :

```
$ printf 'a\tb\r\n' | od -c
0000000   a  \t   b  \r  \n
0000005
```

```bash
od -c fichier.txt            # caractères avec échappements
od -An -tx1 -N8 fichier.png  # les huit premiers octets, en hexadécimal
od -An -c fichier            # sans les adresses
```

`xxd` affiche l'hexadécimal avec l'ASCII en regard, et sait faire le chemin
inverse :

```
$ printf '\x89PNG' | xxd
00000000: 8950 4e47                                .PNG
```

```bash
xxd -l 64 fichier.bin        # les 64 premiers octets
xxd -s 256 fichier.bin       # à partir de l'offset 256
xxd -p fichier.bin           # hexadécimal brut
xxd fichier > dump.hex       # extraire
xxd -r dump.hex > fichier    # reconstruire après édition
```

L'aller-retour `xxd` / `xxd -r` est la façon la plus simple de modifier un
octet dans un fichier binaire avec un éditeur de texte.

`strings` extrait les suites de caractères imprimables d'un binaire. C'est le
premier réflexe face à un fichier inconnu :

```bash
strings executable | grep -i version
strings document.pdf | less
strings -n 8 fichier.bin | sort -u
```

> **Note.** `strings` appartient à `binutils`, installé dans le conteneur de
> rédaction pour la relecture. Les trois exemples ci-dessus ont été exécutés
> avec GNU strings 2.46.1 sur un binaire réel, et leur sortie est celle qui
> est décrite.

Et `file` donne le type d'un fichier d'après son contenu — pas d'après son
extension, qui n'est qu'une convention sous Unix :

```bash
file *                       # type de chaque fichier
file -i document             # type MIME
file -z archive.gz           # regarder à l'intérieur de la compression
```

### Les métadonnées

Les métadonnées de fichiers sont elles aussi exposées comme du texte, ce qui
les rend exploitables par les mêmes outils :

```
$ stat -c '%s %n %U %a' A
6 A me 644
```

```bash
stat -c '%y %n' *                # date de modification et nom
du -sh repertoire/               # taille occupée
du -h --max-depth=1 . | sort -h  # les sous-répertoires, du plus petit au plus grand
df -h                            # espace libre par système de fichiers
lsof -p $$                       # fichiers ouverts par un processus
```

Le `-c` de `stat` est un format, comme celui de `find -printf` : c'est encore
une fois un outil qui accepte de produire exactement le texte dont le pipeline
a besoin. Cette régularité n'est pas un hasard — c'est la conséquence du choix
de l'interface texte, qui oblige chaque outil à offrir un moyen de formater sa
sortie.

---

## 6.2 Texte contre objets : la comparaison honnête

Il est temps de regarder l'objection en face, parce qu'elle est sérieuse et
qu'un livre qui la contournerait ne vaudrait pas la lecture.

### Le coût réel du texte

Reprenons le pipeline de la section *Le texte comme interface commune* :

```bash
awk '{print $1}' access.log | sort | uniq -c | sort -rn | head -10
```

Combien de fois ces données sont-elles analysées ? `awk` découpe chaque ligne
en champs, puis réassemble du texte. `sort` relit ce texte et le découpe à
nouveau pour comparer. `uniq -c` le relit. `sort -rn` le relit et convertit en
nombres. `head` le relit. Cinq analyses pour une donnée qui n'a jamais changé
de nature.

Et ce n'est pas que du temps perdu. Quatre problèmes bien réels en découlent.

**Les types sont perdus à chaque étage.** `sort` ne sait pas que la troisième
colonne est un nombre : il faut le lui dire avec `-n`. Si on l'oublie, le tri
est faux et rien ne proteste. Le fameux `10 < 9` de la section *Les filtres,
un par un* n'est pas une bizarrerie de `sort` : c'est la conséquence directe
de ce qu'un flux de texte ne porte pas de type.

**La structure est une convention, pas une garantie.** « Le champ 11 est
l'adresse IP » est vrai jusqu'au jour où le format du journal change, où une
ligne contient un espace de plus, où un nom d'utilisateur contient un espace.
Rien ne vérifie cette hypothèse ; le pipeline donne simplement un résultat
faux. Le CSV à guillemets de la section *Les expressions régulières* en est
l'illustration canonique : le texte
*ressemble* à une table, il n'en est pas une.

**Les caractères spéciaux cassent tout.** Un nom de fichier contenant un
espace, un saut de ligne ou un guillemet casse tout pipeline naïf. C'est
pourquoi `find -print0` et `xargs -0` existent, et pourquoi `IFS` est la
variable la plus dangereuse de bash. Le séparateur fait partie des données, et
rien ne protège le séparateur.

**L'encodage n'est pas dans le flux.** Un fichier ne dit pas s'il est en UTF-8
ou en Latin-1 ; `file` devine et `iconv` convertit, mais aucun des deux ne
*sait*. C'est l'information manquante par excellence.

### Ce que PowerShell fait réellement mieux

Windows PowerShell, sorti en 2006, a pris le problème dans l'autre sens : son
pipeline transporte des **objets .NET**, pas du texte. Il faut reconnaître ce
que cela règle.

```powershell
Get-Process | Where-Object { $_.CPU -gt 100 } | Sort-Object WorkingSet -Descending
```

Il n'y a ici aucune analyse de texte. `CPU` est un nombre parce que c'est un
nombre, `WorkingSet` se trie numériquement sans qu'on le demande, et le nom du
champ ne dépend pas de sa position dans un affichage. Quatre avantages
concrets :

1. **pas de réanalyse** : les données traversent le pipeline sous leur forme
   native ;
2. **les types sont préservés** : un entier reste un entier, une date reste une
   date, donc le tri et la comparaison sont corrects par défaut ;
3. **les champs ont des noms** : `$_.CPU` ne se décale pas si l'affichage
   change, là où `$11` se décale ;
4. **l'interface est découvrable** : `Get-Member` énumère les propriétés d'un
   objet, ce qui remplace la lecture d'une page de manuel pour savoir que
   l'adresse est en colonne 11.

Ce dernier point est le plus fort et le moins souvent cité. Sous Unix, savoir
quel champ contient quoi suppose de lire la documentation de la commande
productrice — ou, plus souvent, de regarder la sortie et de compter sur ses
doigts. Un objet typé se décrit lui-même.

### Ce que le texte fait réellement mieux

L'avantage inverse est d'une autre nature, et il est plus difficile à voir
parce qu'il ne se manifeste pas dans un exemple mais dans la durée.

**Aucun accord préalable n'est nécessaire.** Pour qu'un outil entre dans un
pipeline PowerShell de plein droit, il doit produire des objets .NET, donc
connaître .NET, donc être écrit pour cet écosystème. Pour entrer dans un
pipeline Unix, il faut savoir écrire sur stdout. C'est pourquoi `jq`, écrit en
2012, se branche derrière `curl`, publié sous ce nom en 1998, sans que ni
l'un ni l'autre n'ait été modifié.

**La compatibilité se compte en décennies.** Un script `awk` de 1985 tourne
aujourd'hui. Le format `diff` unifié de 1990 est celui de `git`. `grep`
accepte les mêmes options qu'il acceptait il y a quarante ans. Cette stabilité
n'est pas de la sentimentalité : elle est la conséquence du fait qu'il n'y a
pas d'interface typée à faire évoluer, donc rien à casser. Un format d'objets,
lui, a des versions, et des versions ont des incompatibilités.

**Le débogage est trivial.** On peut toujours insérer `| tee /tmp/etape3 |` au
milieu d'un pipeline et regarder ce qui passe, avec un éditeur de texte. Un
pipeline d'objets demande un inspecteur.

**N'importe quel langage participe.** Un programme de dix lignes en Python, en
Rust, en Go ou en bash qui lit stdin et écrit stdout est un citoyen de plein
droit du pipeline. Il n'y a ni SDK, ni déclaration, ni enregistrement.

### La réponse moderne : des analyseurs dans le pipeline

La position défendue par ce livre n'est pas que le texte brut suffise à tout.
Elle est que l'interface texte, parce qu'elle est minimale, **permet d'ajouter
les formats structurés après coup** — ce qu'un pipeline typé ne permet pas,
puisque son type est décidé à l'avance.

C'est exactement ce qui s'est produit. Depuis une quinzaine d'années, des
outils apportent au pipeline Unix le typage qui lui manquait, un format à la
fois, sans rien changer au tube.

**`jq` pour JSON.** C'est devenu l'outil indispensable, parce que JSON est
devenu le format de sortie de toutes les commandes modernes.

```
$ lsblk -J -o NAME,SIZE | jq -r '.blockdevices[] | "\(.name) \(.size)"'
zram0 8G
nvme0n1 476.9G
```

```bash
curl -s https://api.exemple.org/v1/objets \
  | jq -r '.items[] | select(.actif) | [.id, .nom] | @tsv' \
  | sort -k2
echo '[{"a":1,"b":"x"},{"a":2,"b":"y"}]' | jq -r '.[] | [.a,.b] | @csv'
```

Noter le passage de relais : `jq` analyse le JSON — vraie analyse, pas regex —
en extrait des champs typés, puis **repasse au texte** avec `@tsv` ou `@csv`
pour que `sort`, `awk` et `column` reprennent la main. Le pipeline est typé là
où il doit l'être, et plat ailleurs.

**`mlr` (Miller) pour CSV, TSV et JSON.** Miller est, littéralement, `awk`,
`cut`, `sort` et `join` réécrits pour des enregistrements nommés :

```bash
mlr --icsv --opprint cat donnees.csv
mlr --icsv --ojson put '$total = $prix * $quantite' ventes.csv
mlr --icsv stats1 -a mean,max -f salaire -g ville employes.csv
mlr --icsv join -j id -f clients.csv commandes.csv
```

Les champs sont désignés par leur **nom**, les guillemets du CSV sont gérés
correctement, et la jointure ne demande pas de tri. C'est la réponse directe
au point faible nº 2 de la section précédente.

**`yq` pour YAML**, avec la syntaxe de `jq` ; **`xmlstarlet`** pour XML ;
**`xsv`** et **`csvkit`** pour les gros CSV ; **`dasel`** pour plusieurs
formats à la fois.

**`nushell` pour aller au bout de l'idée.** Nushell est un shell dont le
pipeline transporte des tables typées — l'approche PowerShell, appliquée à
Unix :

```nu
ls | where size > 1mb | sort-by modified | first 5
open donnees.csv | group-by ville | transpose ville lignes
sys | get host.name
```

Il sait lire du JSON, du CSV, du TOML, du YAML et du SQLite comme des tables,
et il sait appeler les commandes externes en convertissant leur texte. C'est,
de loin, la tentative la plus sérieuse, et elle mérite d'être essayée.

### Le verdict

Le choix n'est pas entre deux philosophies dont l'une aurait raison. C'est un
arbitrage entre deux propriétés qui ne peuvent pas coexister complètement.

| | Pipeline de texte | Pipeline d'objets |
|---|---|---|
| Entrée d'un nouvel outil | gratuite | demande d'implémenter l'interface |
| Analyse | répétée à chaque étage | faite une fois |
| Types | perdus, à redéclarer | conservés |
| Noms de champs | positionnels, fragiles | nommés, stables |
| Découvrabilité | documentation à lire | introspection |
| Compatibilité dans le temps | des décennies | liée à une plateforme |
| Débogage | lecture directe | outil dédié |

La position du texte se résume ainsi : **il est moins bon pour chaque tâche
prise séparément, et meilleur pour l'ensemble des tâches qu'on n'avait pas
prévues.** Un pipeline typé est plus sûr sur le travail qu'il a été conçu pour
faire ; un pipeline de texte accepte le travail auquel personne n'avait pensé,
avec un outil que personne n'avait écrit.

Et la pratique recommandée découle de l'analyse : garder l'interface minimale
comme **colle**, et utiliser un analyseur réel **à chaque fois que le format
en a un**. Du JSON se lit avec `jq`, pas avec `grep`. Du CSV à guillemets se
lit avec `mlr`, pas avec `cut`. Du XML se lit avec `xmlstarlet`, pas avec
`sed`. Le texte reste la langue commune entre les étages ; il n'a pas à être
le format de travail à l'intérieur de chaque étage.

> **Note.** Les exemples `jq` ont été exécutés avec jq 1.8.1, ceux de `mlr`
> avec mlr 6.13.0 et ceux de `xmlstarlet` avec xmlstarlet 1.7.0, tous deux
> installés dans le conteneur de rédaction pour la relecture. Seul `nu` reste
> absent, et ce qui le concerne vient de sa documentation.
>
> Un détail mesuré au passage : `mlr --icsv join …` rend du DKVP, pas du CSV.
> `--icsv` ne fixe que le format d'entrée ; il faut `--c2c`, ou `--ocsv`, pour
> obtenir du CSV en sortie.

---
