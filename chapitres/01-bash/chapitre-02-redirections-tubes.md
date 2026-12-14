# Chapitre 2 — Redirections et tubes

> Brouillon de rédaction. Ce fichier est la source de travail du chapitre ;
> la conversion vers `index.mom` (groff `-mom`) viendra ensuite.

Une fois la ligne développée, il reste à bash une chose à faire avant de
lancer la commande : brancher ses entrées et ses sorties. C'est la cinquième
étape du parcours décrit dans *Le shell et la session*.

---

## 2.1 Étape 5 : les redirections et les tubes

Un **descripteur de fichier** (*file descriptor*, FD) est un entier par lequel
un processus désigne un fichier ouvert, ou toute ressource qui se comporte
comme un fichier : tube, terminal, périphérique, socket.

Tout nouveau processus démarre avec trois descripteurs ouverts :

| FD | Nom | Constante `unistd.h` | Flux `stdio.h` | Branché par défaut sur |
|---|---|---|---|---|
| 0 | entrée standard | `STDIN_FILENO` | `stdin` | le clavier |
| 1 | sortie standard | `STDOUT_FILENO` | `stdout` | l'écran du terminal |
| 2 | sortie d'erreur | `STDERR_FILENO` | `stderr` | l'écran du terminal |

Dans l'implémentation Unix traditionnelle, ces entiers indexent une table de
descripteurs propre au processus, maintenue par le noyau. Celle-ci indexe à
son tour une table globale des fichiers ouverts par tous les processus, qui
enregistre le mode d'ouverture (lecture, écriture, ajout) et indexe une
troisième table, celle des inœuds, qui décrit les fichiers réels. Le processus
n'accède jamais directement à ces tables : il passe le descripteur au noyau
par un appel système, et le noyau agit en son nom.

![Chaque processus a ses propres descripteurs ; plusieurs peuvent désigner le même fichier ouvert](assets/descripteurs-partages.png)

Chaque processus a donc ses propres descripteurs, mais plusieurs descripteurs
peuvent désigner le même fichier. C'est ce qui se passe quand plusieurs
commandes écrivent sur le même terminal.

La distinction entre `stdout` et `stderr` est une simple **convention** : par
défaut, les deux sont branchés sur le terminal, et les deux s'affichent. Elle
permet de les séparer *ensuite* : filtrer la sortie utile, journaliser les
erreurs, ou faire taire l'une sans l'autre.

> **Note.** Les messages d'erreur d'un script vont sur `stderr`, comme ceux
> des autres programmes. Ils restent ainsi visibles quand la sortie standard
> est redirigée vers un fichier ou un tube.
>
> ```bash
> echo "Erreur : fichier introuvable" >&2
> ```

## 2.2 Rediriger vers un fichier

```bash
$ echo "C'était une nuit sombre et orageuse." > histoire
$ cat histoire
C'était une nuit sombre et orageuse.
```

L'opérateur `>` ouvre une redirection de sortie. Elle ne s'applique qu'à une
commande, et elle est effectuée **par bash, avant** que la commande ne soit
lancée. Bash ne vérifie pas que le fichier existe : il l'ouvre, et s'il
existait, son contenu précédent est perdu. S'il n'existait pas, il est créé
vide.

```bash
commande > fichier       # stdout vers fichier (écrase)
commande 1> fichier      # identique : 1 est le FD par défaut de >
commande >> fichier      # stdout vers fichier (ajoute à la fin)
commande < fichier       # fichier comme stdin
commande 0< fichier      # identique : 0 est le FD par défaut de <
commande 2> fichier      # stderr seulement
commande 2>> fichier     # stderr, en ajout
commande > /dev/null     # jeter la sortie
```

`set -C` (ou `set -o noclobber`) fait refuser à `>` d'écraser un fichier
existant ; `>|` passe outre ponctuellement.

La redirection peut porter sur une **commande composée** entière, ce qui est
souvent plus propre que de la répéter :

```bash
for rep in /home/*; do
    rm "$rep/secret"
done 2> erreurs
```

Le `2>` porte sur le `done`, pas sur le `rm`. Bash ouvre `erreurs` et y
branche `stderr` avant le début de la boucle, le referme à la fin, et chaque
commande exécutée dans la boucle hérite du descripteur déjà ouvert : le
fichier n'est ouvert qu'une fois.

`/dev/null` est un périphérique virtuel toujours vide, quoi qu'on y écrive. Y
rediriger une sortie la fait disparaître.

> **Note.** Rediriger vers `/dev/null` ne coûte presque rien : l'écriture a
> bien lieu, mais le pilote de ce périphérique jette les octets sans les
> copier nulle part.

## 2.3 Dupliquer un descripteur : l'ordre des redirections

Comment faire taire complètement une commande, sortie **et** erreurs ? La
réponse naïve est fausse :

```bash
# Incorrect
grep motif fichier 'pas un fichier' > journal 2> journal
```

Nous venons de créer deux descripteurs **indépendants** pointant sur le même
fichier, chacun avec sa propre position d'écriture. Le résultat n'est pas
défini : les écritures de l'un peuvent écraser celles de l'autre.

```bash
$ echo "Je suis une phrase très fière, avec beaucoup de mots, rien que pour vous." > fichier2
$ grep fière fichier2 'pas un fichier' > journal 2> journal
$ cat journal
grep: pas un fichier: Aucun fichier ou dossier de ce nom
e mots, rien que pour vous.
```

`grep` a écrit la phrase par le FD 1, positionné au début du fichier, puis le
message d'erreur par le FD 2, positionné *lui aussi* au début. La seconde
écriture a écrasé le début de la première. Comme deux fichiers sont donnés à
`grep`, la phrase était préfixée de `fichier2:`, et c'est ce préfixe qui a
disparu le premier. La coupure exacte varie d'une machine à l'autre : elle
tombe là où s'arrête le message d'erreur, dont la longueur dépend de la langue
du système et de la version de la bibliothèque C.

La solution est de **dupliquer** un descripteur plutôt que d'en ouvrir un
second :

```bash
grep motif fichier 'pas un fichier' > journal 2>&1
```

Bash traite les redirections de gauche à droite. D'abord, `stdout` est
branché sur `journal`. Ensuite, `2>&1` *duplique* le FD 1 et place la copie
dans le FD 2. Les deux descripteurs partagent alors la même position
d'écriture, et leurs écritures s'enchaînent proprement.

Inverser l'ordre change tout :

```bash
grep motif fichier 'pas un fichier' 2>&1 > journal
```

Ici, `2>&1` duplique le FD 1 **tel qu'il est alors**, c'est-à-dire pointant
sur le terminal ; puis `>` branche `stdout` sur `journal`. Résultat : la
sortie normale est journalisée, les erreurs continuent de s'afficher. C'est
l'inverse de ce qu'on voulait.

Bash offre un raccourci pour le cas courant :

```bash
commande &> journal        # équivaut à > journal 2>&1
commande &>> journal       # en ajout
commande > journal 2>&1    # la forme portable, à préférer dans les scripts
```

`&>` n'existe pas dans le shell Bourne : un script destiné à `sh` doit
utiliser la forme explicite.

Le cas inverse, envoyer `stdout` sur `stderr`, sert aux messages de
diagnostic :

```bash
echo "message de diagnostic" >&2
```

## 2.4 Ouvrir ses propres descripteurs

Les descripteurs 0, 1 et 2 sont attribués d'office. Les descripteurs 3 à 9
sont libres, à condition de les ouvrir.

```bash
exec 3<> /tmp/foo        # ouvrir le FD 3 en lecture-écriture
echo "test" >&3          # y écrire
exec 3>&-                # le fermer

# Sauvegarder stdout, le détourner, puis le restaurer
exec 4>&1                # sauvegarde
exec 1> journal.txt      # tout stdout va dans le fichier
echo "cette ligne est journalisée"
exec 1>&4 4>&-           # restauration, et fermeture de la sauvegarde
echo "cette ligne revient au terminal"

# Lire deux fichiers en parallèle
exec 3< fichier1
exec 4< fichier2
read -r ligne1 <&3
read -r ligne2 <&4
exec 3<&- 4<&-
```

Bash 4.1 ajoute une allocation automatique, qui évite de choisir un numéro au
risque de collision :

```bash
exec {fd}< fichier       # bash choisit un numéro libre et le place dans $fd
read -r ligne <&"$fd"
exec {fd}<&-
```

## 2.5 Les documents en place (*here-documents*)

Quand un script a besoin d'un peu de données, trop peu pour justifier un
fichier, le *here-document* les fournit sur place : un bloc de texte écrit
dans le script devient l'entrée standard d'une commande. C'est une redirection
comme les autres, qui se combine avec les autres sur la même ligne.

```bash
$ grep fière <<FIN
> Je suis une phrase fière.
> Et moi une phrase modeste.
> FIN
Je suis une phrase fière.
```

Le `>` en début des lignes suivantes est `PS2`, l'invite de continuation, que
bash affiche tant qu'il attend la suite. Le mot qui suit `<<` sert de
**sentinelle** : toutes les lignes jusqu'à sa seconde occurrence deviennent
l'entrée standard de la commande. Cette seconde occurrence doit être **seule
sur sa ligne**, sans espace avant ni après.

**Le délimiteur décide des expansions.** Avec un délimiteur nu (`<<FIN`),
bash développe le corps : variables, substitutions de commande, arithmétique.
Avec un délimiteur cité (`<<'FIN'`), il le transmet tel quel :

```bash
$ cat <<FIN
> Bonjour $USER, le prix est de $5.00
> FIN
Bonjour moi, le prix est de .00
$ cat <<'FIN'
> Bonjour $USER, le prix est de $5.00
> FIN
Bonjour $USER, le prix est de $5.00
```

Dans le premier cas, bash a lu `$5` comme le cinquième paramètre
positionnel, vide. Dès que le corps contient du code destiné à un autre
programme (un programme `awk`, une configuration, des commandes à exécuter à
distance), le délimiteur cité est le bon choix, et c'est le cas le plus
fréquent :

```bash
ssh -T utilisateur@machine 'bash -s' <<'FIN'
cd /opt/app
git pull
systemctl restart app
FIN
```

`bash -s` fait lire au shell distant ses commandes sur l'entrée standard, et
`-T` évite l'allocation d'un pseudo-terminal dont `ssh` n'a pas besoin ici.

**`<<-` retire les tabulations de tête**, celles du corps comme celle du
délimiteur, ce qui permet d'indenter le document avec le reste du script.
Seulement les tabulations : un éditeur qui les remplace par des espaces rend
le délimiteur méconnaissable.

**L'erreur classique** est un délimiteur de fin mal reconnu : une espace
après `FIN`, des espaces au lieu de tabulations avec `<<-`, une faute de
frappe. Bash lit alors tout le reste du script comme des données, et ne le
signale qu'à la fin du fichier :

```
script.sh: line 4: warning: here-document at line 1 delimited by end-of-file (wanted `FIN')
```

Devant ce message, il faut examiner la ligne du délimiteur, caractère par
caractère.

#### La chaîne en place (*here-string*)

L'opérateur `<<<` fournit sur l'entrée standard une seule chaîne, suivie d'un
retour à la ligne. Il remplace avantageusement `echo "$var" | commande` : il
ne crée pas de sous-shell, et se lit aussi bien.

```bash
grep -c erreur <<< "$journal"
```

C'est aussi la façon d'alimenter une boucle `while read` sans perdre les
variables qu'elle affecte (voir la section *Chaque étape est un sous-shell*).

> **Note.** Un long document en place mélange les données et la logique du
> script. Au-delà de quelques dizaines de lignes, un fichier à part est plus
> facile à maintenir.

## 2.6 Les tubes

Une redirection branche un descripteur sur un fichier. Pour relier directement
la sortie d'un programme à l'entrée d'un autre, il existe une solution
explicite, qui montre bien le mécanisme : le tube nommé.

```bash
$ mkfifo montube
$ grep ours montube &
[1] 32635
$ printf '%s\n' rat vache cerf ours serpent > montube
ours
```

`mkfifo` crée un fichier spécial de type FIFO (*First In, First Out*). Ce
n'est pas un fichier ordinaire : il ne contient jamais vraiment de données.
Une lecture sur un FIFO **bloque** jusqu'à ce qu'un autre processus y écrive,
et une écriture bloque jusqu'à ce qu'un autre processus y lise. D'où le `&`
dans l'exemple : `grep` attend, en arrière-plan, et nous pouvons continuer à
taper.

Ces fichiers spéciaux sont pourtant peu pratiques : il faut un répertoire où
écrire, penser à nettoyer, et s'assurer que les deux extrémités sont
présentes, sous peine de blocage. Le **tube** (*pipe* en anglais, et souvent
aussi à l'oral) fait la même chose sans fichier :

```bash
$ printf '%s\n' rat vache cerf ours serpent | grep ours
ours
```

L'opérateur `|` connecte la sortie standard de la commande de gauche à
l'entrée standard de celle de droite. L'ensemble des commandes ainsi reliées
s'appelle un **pipeline**. Les FIFO sont d'ailleurs appelés *tubes nommés* :
même mécanisme, accessible par un nom de fichier.

```bash
# stderr n'entre pas dans le tube par défaut
commande 2>&1 | less           # l'y faire entrer explicitement
commande |& less               # raccourci bash, équivalent

# Voir et enregistrer en même temps
commande | tee journal.txt
commande | tee -a journal.txt | grep ERREUR
```

#### Chaque étape est un sous-shell

L'opérateur de tube crée un sous-shell pour chaque commande : une variable
modifiée ou créée dans la seconde commande reste inchangée en dehors.

```bash
$ message=Test
$ echo 'Salut, le monde !' | read message
$ echo "Le message est : $message"
Le message est : Test
$ echo 'Salut, le monde !' | { read message; echo "Le message est : $message"; }
Le message est : Salut, le monde !
$ echo "Le message est : $message"
Le message est : Test
```

Dès que le pipeline se termine, les sous-shells qu'il a créés meurent, et avec
eux toutes les modifications qu'ils portaient.

C'est la cause d'un problème bien connu, « mes variables disparaissent après
la boucle » :

```bash
# BUG : total vaut 0 après la boucle
total=0
cat fichier | while read -r ligne; do
    (( total += ${#ligne} ))
done
echo "$total"       # → 0

# Correct : pas de tube — redirection
total=0
while read -r ligne; do
    (( total += ${#ligne} ))
done < fichier
echo "$total"       # → correct

# Correct aussi : chaîne en place
while read -r ligne; do …; done <<< "$contenu"

# Ou substitution de processus
while read -r ligne; do …; done < <(commande)
```

`shopt -s lastpipe` fait exécuter la **dernière** étape d'un pipeline dans le
shell courant, ce qui résout le problème, mais seulement si le contrôle des
tâches est désactivé, donc en pratique seulement dans les scripts.

#### Le code de retour d'un pipeline

Par défaut, un pipeline renvoie le code de sa **dernière** commande. Une
erreur en amont est donc invisible :

```bash
$ commande_inexistante | sort
$ echo $?
0                    # sort a réussi — l'échec en amont est perdu
```

Deux outils :

```bash
set -o pipefail      # le pipeline échoue si n'importe quelle étape échoue

# PIPESTATUS : le code de chaque étape
commande1 | commande2 | commande3
echo "${PIPESTATUS[@]}"      # → par exemple : 0 1 0
```

`PIPESTATUS` est écrasé par la commande suivante, `echo` compris. Pour
l'examiner plusieurs fois, il faut d'abord le copier :
`codes=("${PIPESTATUS[@]}")`.

#### La fragilité des pipelines

Le code de retour n'est qu'une des faiblesses d'un pipeline. Elles sont
réunies ici, même si plusieurs reviennent dans d'autres chapitres.

**Le séparateur fait partie des données.** Un nom de fichier qui contient une
espace, un saut de ligne ou un guillemet casse un pipeline naïf : c'est le
découpage décrit dans la section *Le découpage en mots et `IFS`*. La solution,
`find -print0 | xargs -0`, présentée dans la section *Fichiers, archives et
binaires*, ne fonctionne que si les deux extrémités la connaissent. Le CSV,
avec ses champs entre guillemets, pose le même problème aux expressions
régulières.

**Une erreur en amont peut produire un résultat plausible.**

```bash
# sans précaution
grep motif fichier.gz | awk '{s+=$2} END{print s}'
```

`grep` ne trouve rien dans un fichier comprimé, `awk` reçoit un flux vide, et
le pipeline rend 0, le code de `awk`. Il n'affiche même pas 0 : `s` n'ayant
jamais été affectée, `awk` imprime une ligne vide. Il faut `END{print s+0}`
pour obtenir le zéro qu'on croyait lire, `zgrep` pour lire le fichier, et
`set -o pipefail` pour que l'échec se voie.

**Rien ne vérifie les types.** Une faute de frappe dans un nom de variable
`awk` donne un zéro, pas une erreur. Un `sort` sans `-n` trie des nombres
comme des chaînes, sans le signaler.

**Il n'y a ni trace ni tests.** Quand un pipeline de six étages donne un
résultat faux, on n'a ni pile d'appels ni valeur intermédiaire : on insère un
`tee` entre deux étages pour voir ce qui passe. Et un pipeline tapé dans
l'historique n'a pas de tests ; s'il doit servir plus d'une fois, mieux vaut
le mettre dans un fichier, avec quelques entrées d'essai à côté.

> **Note.** Avant d'ajouter un étage en bout de pipeline, il vaut la peine de
> vérifier si une commande précédente ne fait pas déjà ce travail : `grep
> motif | wc -l` s'écrit `grep -c motif`, et `sort | uniq` s'écrit `sort -u`.
> Chaque étage coûte un processus et rend la logique plus difficile à suivre.

## 2.7 La substitution de processus

La **substitution de processus** existe en deux formes, `<(commande)` et
`>(commande)`. Elle rend le même service qu'un tube nommé ou qu'un fichier
temporaire, sans qu'il faille les créer soi-même.

`<(commande)` exécute la commande et renvoie un **nom de fichier** où lire sa
sortie. Contrairement au tube, ce nom peut être passé en argument à une
commande qui exige un fichier.

```bash
# Comparer deux fichiers non triés, sans fichiers temporaires
diff <(sort fichier1) <(sort fichier2)

# Comparer la sortie de deux commandes
diff -y <(head -n 1 dictionnaire) <(tail -n 1 dictionnaire)
```

Sans cette construction, il faudrait écrire deux fichiers, les comparer, puis
les effacer. Ce que bash passe réellement à `diff` est visible en préfixant
par `echo` :

```bash
$ echo diff -y <(head -n 1 dict) <(tail -n 1 dict)
diff -y /dev/fd/63 /dev/fd/62
```

Les `/dev/fd/NN` sont les descripteurs que bash a ouverts. Sur d'autres
systèmes, l'implémentation diffère et un FIFO temporaire apparaît à la place :

```
$ echo <(cat /dev/null)
/var/tmp//sh-np-605454726
```

La forme `>(commande)` fait l'inverse : elle fournit un nom de fichier où
*écrire*, et ce qui y est écrit alimente l'entrée standard de la commande.
Elle sert moins souvent, par exemple pour envoyer la même sortie vers deux
traitements :

```bash
# Journaliser la sortie et les erreurs, chacune dans son fichier
commande > >(tee journal.txt) 2> >(tee erreurs.txt >&2)
# Compresser une copie du flux sans interrompre l'analyse
producteur | tee >(gzip > archive.gz) | analyse
```

> **Note.** La substitution de processus crée en fait un tube anonyme et le
> désigne par un nom de la forme `/dev/fd/63` (ou un FIFO temporaire, sur les
> systèmes qui n'ont pas `/dev/fd`). Elle est moins souple qu'un FIFO créé à la main, mais
> suffit pour les commandes comme `diff`, qui attendent des noms de fichiers.

## 2.8 Le `cat` inutile

Beaucoup d'exemples qui circulent commencent par `cat fichier |`. Or `cat`
sert à **concaténer** plusieurs fichiers, ou à jeter un œil rapide à un
contenu depuis l'invite, pas à alimenter une commande.

```bash
cat fichier | grep motif        # un processus de trop
grep motif fichier              # grep sait ouvrir un fichier
grep motif < fichier            # ou passez par une redirection

cat fichier | wc -l             # idem
wc -l < fichier
```

Au-delà du processus superflu, le tube **empêche la commande de se déplacer
dans son entrée**, puisqu'un tube n'est pas déplaçable, alors qu'une
redirection `<` lui donne le fichier lui-même. Un programme qui lit son entrée
standard s'appelle un **filtre** : on peut lui fournir n'importe quelle source
par redirection, sans passer par `cat`.

Redirections, documents en place, tubes et substitution de processus reposent
sur un seul mécanisme : des descripteurs que le shell branche avant de lancer
la commande, sans que celle-ci le sache. Un programme écrit hier et un
programme de 1979 se branchent de la même façon. Le chapitre suivant reprend
le parcours au moment où la commande est lancée.

---

## Pour aller plus loin

**Le *BashGuide* de Greg's Wiki**, et en particulier sa page *Input and
Output* (<https://mywiki.wooledge.org/BashGuide/InputAndOutput>), sur
laquelle s'appuie ce chapitre : descripteurs, redirections, documents et
chaînes en place y sont traités avec de nombreux exemples. Les autres
références sur bash sont rassemblées à la fin du chapitre suivant.
