# Chapitre 6 — Fichiers, formats et objets

> Brouillon de rédaction. Ce fichier est la source de travail du chapitre ;
> la conversion vers `index.mom` (groff `-mom`) viendra ensuite.

Tout n'est pas du texte : il y a aussi des fichiers à trouver, des archives,
des binaires. Et un flux d'octets porte moins d'information qu'un objet typé,
ce qui a un coût que ce chapitre examine.

---

## 6.1 Fichiers, archives et binaires

Le texte est rangé dans des fichiers, qu'il faut trouver, comparer, archiver,
et parfois inspecter alors qu'ils ne contiennent pas de texte du tout.

### Trouver : `find`

`find` parcourt une arborescence et évalue une expression sur chaque entrée.
Il ne lit pas l'entrée standard, il produit un flux : c'est le point de départ
de la plupart des pipelines qui manipulent des fichiers.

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

Trois points demandent un peu plus d'explication.

**Les actions.** `find` peut exécuter lui-même une commande, sous deux formes
qui ne sont pas équivalentes :

```bash
find . -name '*.tmp' -exec rm {} \;        # un processus rm par fichier
find . -name '*.tmp' -exec rm {} +         # regroupe, comme xargs
find . -name '*.tmp' -print0 | xargs -0 rm # équivalent, avec parallélisme possible
```

La forme `+` regroupe les arguments comme `xargs`, et il faut la préférer à
`\;` dès qu'il y a plus de quelques fichiers. `-execdir` exécute la commande
depuis le répertoire du fichier, ce qui évite certaines attaques par lien
symbolique.

**Le format de `-printf`.** Il fait produire à `find` un texte directement
exploitable :

```
$ find . -maxdepth 1 -name '*.txt' -printf '%s %p\n' | sort -rn | head -3
43 ./emp.txt
42 ./paris.txt
22 ./e2.txt
```

`%s` donne la taille, `%p` le chemin, `%T@` la date en secondes, `%u` le
propriétaire, `%m` les permissions en octal. `find` produit alors une table,
et le reste du pipeline l'analyse.

**L'ordre des opérateurs.** L'expression de `find` est booléenne : `-a` est
implicite, `-o` signifie « ou », `!` la négation, et les parenthèses doivent
être échappées. Comme `-print` est une action qui renvoie vrai, l'ordre change
le résultat :

```bash
find . -name '*.c' -o -name '*.h' -print       # n'affiche que les .h
find . \( -name '*.c' -o -name '*.h' \) -print # affiche les deux
```

C'est l'erreur la plus courante avec `find`, et rien ne la signale.

> **Note.** `-size` arrondit à l'unité supérieure. `find . -size -1k` ne
> renvoie rien, même pour un fichier de six octets, parce que six octets
> occupent « un bloc de 1 Kio », qui n'est pas strictement inférieur à 1. Pour
> raisonner en octets exacts, il faut écrire `-size -1024c`.

`locate` et `plocate` répondent à la même question en consultant une base de
données reconstruite régulièrement : la réponse est instantanée, mais peut
être périmée. `which`, `type` et `command -v` cherchent dans `PATH`, ce qui
est une autre question, traitée dans la première partie.

### Comparer : `diff`, `comm`, `cmp`

Chacun de ces trois outils répond à une question différente.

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

Le format unifié de `diff` est l'un des formats texte les plus utilisés en
informatique : c'est celui de `patch`, de `git`, des revues de code, et des
listes de diffusion du noyau depuis trente ans. Il se lit facilement et se
traite aussi bien par programme, et il est toujours là alors que bien des
formats binaires ont disparu.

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

Les options numériques masquent des colonnes, ce qui donne les trois
opérations d'ensemble : intersection, différence, différence inverse. C'est
plus rapide et plus clair qu'un `grep -vf`.

`cmp` répond à « sont-ils identiques, octet pour octet ? » et s'arrête à la
première différence :

```
$ cmp A B
A B differ: byte 1, line 1
$ echo $?
1
```

Sur deux fichiers binaires de plusieurs gigaoctets, c'est `cmp -s` qu'il faut
utiliser : `diff` essaierait de calculer la plus longue sous-suite commune et
y passerait la journée.

### Archiver et comprimer

Unix sépare deux opérations que les formats courants sous Windows réunissent :
**archiver**, c'est-à-dire réunir plusieurs fichiers en un seul, et
**comprimer**, c'est-à-dire réduire la taille d'un flux. `tar` archive ;
`gzip`, `xz` et `zstd` compriment ; le tube les relie.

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

`tar` sait lire l'entrée standard et écrire sur la sortie standard, et c'est
ce qui le rend si utile. Par exemple, pour copier une arborescence vers une
autre machine sans fichier intermédiaire :

```bash
tar -cf - repertoire/ | ssh distant 'tar -xf - -C /destination'
```

Ou pour sauvegarder en comprimant et en chiffrant au passage :

```bash
tar -cf - /home/alice | zstd -19 | gpg -c > sauvegarde.tar.zst.gpg
```

Aucun de ces programmes ne connaît les autres. C'est le principe vu dans la
première partie, appliqué à des octets qui ne sont plus du texte.

| Compresseur | Compromis |
|---|---|
| `gzip` | universel, rapide, compression modeste |
| `bzip2` | plus compact que gzip, lent, en voie d'abandon |
| `xz` | très compact, compression très lente, décompression correcte |
| `zstd` | rapide à la compression et à la décompression, compact ; le choix actuel |
| `lz4` | extrêmement rapide, compression faible ; pour un flux en direct |

Les variantes `z` des outils texte évitent de décomprimer à la main : `zgrep`,
`zless`, `zcat`, `zdiff`, et leurs équivalents pour `xz` et `zstd`.

```bash
zgrep "ERREUR" /var/log/journal-*.gz       # chercher dans les journaux archivés
zstdcat sauvegarde.zst | tar -tf -         # lister sans décomprimer sur disque
```

### Inspecter un binaire

Trois outils permettent de lire ce qui n'est pas du texte, chacun pour un
usage précis.

`od`, l'outil historique de POSIX, est le plus pratique pour voir les
caractères invisibles :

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

L'aller-retour `xxd` puis `xxd -r` est la façon la plus simple de modifier un
octet d'un fichier binaire avec un éditeur de texte.

`strings` extrait d'un binaire les suites de caractères imprimables. C'est le
premier réflexe devant un fichier inconnu :

```bash
strings executable | grep -i version
strings document.pdf | less
strings -n 8 fichier.bin | sort -u
```

`file` donne le type d'un fichier d'après son contenu, et non d'après son
extension, qui n'est qu'une convention sous Unix :

```bash
file *                       # type de chaque fichier
file -i document             # type MIME
file -z archive.gz           # regarder à l'intérieur de la compression
```

### Les métadonnées

Les métadonnées des fichiers sont elles aussi disponibles sous forme de texte,
et donc exploitables avec les mêmes outils :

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

L'option `-c` de `stat` prend un format, comme `find -printf`. Beaucoup
d'outils offrent ainsi un moyen de mettre en forme leur sortie, parce que
leurs auteurs savaient qu'elle serait lue par d'autres programmes.

---

## 6.2 Le texte et les objets typés

Les objets typés, comme ceux de PowerShell, transportent plus d'information
qu'un flux de texte. Voyons ce que coûte le texte, et ce que chaque approche
apporte.

### Ce que coûte le texte

Reprenons un pipeline du chapitre *Le texte, les filtres et les motifs* :

```bash
awk '{print $1}' access.log | sort | uniq -c | sort -rn | head -10
```

Combien de fois ces données sont-elles analysées ? `awk` découpe chaque ligne
en champs, puis produit du texte. `sort` relit ce texte et le découpe à
nouveau pour comparer. `uniq -c` le relit. `sort -rn` le relit et le convertit
en nombres. `head` le relit. Cinq analyses, pour des données qui n'ont pas
changé de nature.

Le temps perdu n'est pas le seul problème. Quatre autres en découlent.

**Les types sont perdus à chaque étage.** `sort` ne sait pas que la troisième
colonne est un nombre : il faut le lui dire avec `-n`. Si on l'oublie, le tri
est faux et rien ne le signale. Le `10` placé avant `9` de la section *Trier :
`sort`* n'est pas une bizarrerie de `sort` : un flux de texte ne porte
simplement pas de type.

**La structure est une convention, sans garantie.** « Le champ 11 est
l'adresse IP » reste vrai jusqu'au jour où le format du journal change, où une
ligne contient un espace de plus, où un nom d'utilisateur contient un espace.
Rien ne vérifie cette hypothèse, et le pipeline donne simplement un résultat
faux. Le CSV à guillemets de la section *Ce qu'une expression régulière ne
peut pas faire* en est l'exemple classique : le texte *ressemble* à une table,
mais n'en est pas une.

**Les caractères spéciaux cassent les pipelines.** Un nom de fichier contenant
un espace, un saut de ligne ou un guillemet suffit à casser un pipeline écrit
sans précaution. C'est pour cela que `find -print0` et `xargs -0` existent, et
que `IFS` est la variable la plus dangereuse de bash : le séparateur peut
apparaître dans les données, et rien ne le protège.

**L'encodage n'est pas dans le flux.** Un fichier n'indique pas s'il est en
UTF-8 ou en Latin-1 ; `file` devine et `iconv` convertit, mais aucun des deux
ne le *sait*.

### Ce qu'apporte PowerShell

Windows PowerShell, sorti en 2006, a pris le problème à l'inverse : son
pipeline transporte des **objets .NET**, et non du texte.

```powershell
Get-Process | Where-Object { $_.CPU -gt 100 } | Sort-Object WorkingSet -Descending
```

Il n'y a ici aucune analyse de texte. `CPU` est un nombre, `WorkingSet` se
trie numériquement sans qu'on le demande, et le nom du champ ne dépend pas de
sa position à l'affichage. Cela apporte quatre avantages concrets :

1. **pas de réanalyse** : les données traversent le pipeline sous leur forme
   native ;
2. **les types sont préservés** : un entier reste un entier, une date reste une
   date, donc le tri et la comparaison sont corrects par défaut ;
3. **les champs ont des noms** : `$_.CPU` ne se décale pas si l'affichage
   change, là où `$11` se décale ;
4. **l'interface est découvrable** : `Get-Member` énumère les propriétés d'un
   objet, ce qui remplace la lecture d'une page de manuel pour savoir que
   l'adresse est en colonne 11.

Ce dernier point est sans doute le plus important, et le moins souvent cité.
Sous Unix, pour savoir quel champ contient quoi, il faut lire la documentation
de la commande, ou plus souvent regarder sa sortie et compter les colonnes. Un
objet typé se décrit lui-même.

### Ce qu'apporte le texte

Les avantages du texte sont d'une autre nature : ils se voient moins sur un
exemple que sur la durée.

**Aucun accord préalable n'est nécessaire.** Pour s'intégrer pleinement à un
pipeline PowerShell, un outil doit produire des objets .NET, donc être écrit
pour cet environnement. Pour entrer dans un pipeline Unix, il suffit d'écrire
sur la sortie standard. C'est pourquoi `jq`, écrit en 2012, se branche
derrière `curl`, publié sous ce nom en 1998, sans que l'un ou l'autre ait été
modifié.

**La compatibilité se compte en décennies.** Un script `awk` de 1985
fonctionne aujourd'hui. Le format `diff` unifié de 1990 est celui de `git`.
`grep` accepte les mêmes options qu'il y a quarante ans. Comme il n'y a pas
d'interface typée à faire évoluer, il n'y a rien à casser. Un format d'objets
a des versions, et les versions ont des incompatibilités.

**Le débogage est simple.** On peut toujours insérer `| tee /tmp/etape3 |` au
milieu d'un pipeline et regarder ce qui passe avec un éditeur de texte. Un
pipeline d'objets demande un outil d'inspection.

**N'importe quel langage convient.** Un programme de dix lignes en Python, en
Rust, en Go ou en bash qui lit l'entrée standard et écrit sur la sortie
standard s'insère dans un pipeline comme n'importe quelle commande, sans SDK,
sans déclaration, sans enregistrement.

### Des analyseurs dans le pipeline

Le texte brut ne suffit pas à tout. Mais comme l'interface est minimale, on
peut lui ajouter des formats structurés après coup, alors que le type d'un
pipeline d'objets est fixé à l'avance.

C'est ce qui s'est passé depuis une quinzaine d'années : des outils ont
apporté des types au pipeline Unix, un format après l'autre, sans rien changer
au tube.

**`jq` pour JSON.** Il est devenu indispensable, parce que beaucoup de
commandes récentes produisent du JSON.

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

`jq` analyse vraiment le JSON, sans expression régulière, en extrait des
champs typés, puis **revient au texte** avec `@tsv` ou `@csv` pour passer la
main à `sort`, `awk` et `column`. Le pipeline n'est typé que là où c'est
nécessaire.

**`mlr` (Miller) pour CSV, TSV et JSON.** Miller reprend `awk`, `cut`, `sort`
et `join` pour des enregistrements dont les champs ont un nom :

```bash
mlr --icsv --opprint cat donnees.csv
mlr --icsv --ojson put '$total = $prix * $quantite' ventes.csv
mlr --icsv stats1 -a mean,max -f salaire -g ville employes.csv
mlr --icsv join -j id -f clients.csv commandes.csv
```

Les champs sont désignés par leur **nom**, les guillemets du CSV sont gérés
correctement, et la jointure ne demande pas de tri. Le problème de la
structure implicite, décrit plus haut, disparaît.

**`yq` pour YAML**, avec la syntaxe de `jq` ; **`xmlstarlet`** pour XML ;
**`xsv`** et **`csvkit`** pour les gros CSV ; **`dasel`** pour plusieurs
formats à la fois.

**`nushell` pour aller plus loin.** Nushell est un shell dont le pipeline
transporte des tables typées : l'approche de PowerShell, appliquée à Unix.

```nu
ls | where size > 1mb | sort-by modified | first 5
open donnees.csv | group-by ville | transpose ville lignes
sys | get host.name
```

Il lit du JSON, du CSV, du TOML, du YAML et du SQLite sous forme de tables, et
sait appeler les commandes externes en convertissant leur texte. C'est la
tentative la plus aboutie dans cette direction.

### Les deux approches

Aucune des deux approches n'a raison contre l'autre : chacune privilégie une
propriété au détriment d'une autre.

![Pipeline de texte et pipeline d'objets](assets/texte-objets.png)

| | Pipeline de texte | Pipeline d'objets |
|---|---|---|
| Entrée d'un nouvel outil | gratuite | demande d'implémenter l'interface |
| Analyse | répétée à chaque étage | faite une fois |
| Types | perdus, à redéclarer | conservés |
| Noms de champs | positionnels, fragiles | nommés, stables |
| Découvrabilité | documentation à lire | introspection |
| Compatibilité dans le temps | des décennies | liée à une plateforme |
| Débogage | lecture directe | outil dédié |

Un pipeline typé est plus sûr pour le travail en vue duquel il a été conçu. Un
pipeline de texte accepte un travail que personne n'avait prévu, avec un outil
que personne n'avait écrit.

En pratique, on garde le texte pour relier les étages, et on utilise un vrai
analyseur dès que le format en a un : du JSON se lit avec `jq` plutôt qu'avec
`grep`, du CSV à guillemets avec `mlr` plutôt qu'avec `cut`, du XML avec
`xmlstarlet` plutôt qu'avec `sed`. Le texte sert de langue commune entre les
étages, sans être forcément le format de travail à l'intérieur de chacun.

> **Note.** `mlr --icsv join …` produit du DKVP, et non du CSV : `--icsv` ne
> fixe que le format d'entrée. Pour obtenir du CSV en sortie, il faut `--c2c`
> ou `--ocsv`.

---
