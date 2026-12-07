# Chapitre 14 — Concevoir des outils pour l'environnement texte

> Brouillon de rédaction. Ce fichier est la source de travail du chapitre ;
> la conversion vers `index.mom` (groff `-mom`) viendra ensuite.

`jq` date de 2012, `ripgrep` de 2016, DuckDB de 2019. Pour les adopter, il n'a
fallu modifier ni le shell ni les outils déjà installés : on les a simplement
ajoutés aux pipelines existants. S'ils s'y insèrent si facilement, c'est
qu'ils respectent quelques conventions, rassemblées ici pour qui écrit un
outil en ligne de commande, qu'il s'agisse d'un programme compilé ou d'un
script de vingt lignes.

Aucune de ces conventions n'est nouvelle : la plupart figurent dans les
recommandations de syntaxe de POSIX et dans les *GNU Coding Standards*. Elles
comptent davantage depuis que des agents logiciels utilisent ces outils, car
ce qui convient à un script convient aussi à un agent.

---

## 14.1 Lire l'entrée standard, écrire sur la sortie standard

Un outil qui lit des données doit accepter des noms de fichiers en argument,
et lire l'entrée standard quand il n'en reçoit pas, ou quand il reçoit `-`.
C'est l'une des conventions décrites dans la section *Les conventions d'un
filtre*, et c'est elle qui permet de placer l'outil au milieu d'un pipeline.
En bash, une ligne suffit :

```bash
#!/usr/bin/env bash
# compte-mots : compte les mots des fichiers donnés, ou de l'entrée standard
set -euo pipefail
cat -- "${@:--}" | tr -s '[:space:]' '\n' | grep -c .
```

`"${@:--}"` vaut la liste des arguments, ou `-` s'il n'y en a aucun ; `cat`
lit alors l'entrée standard. `compte-mots a.txt b.txt`, `compte-mots < a.txt`
et `grep motif a.txt | compte-mots` fonctionnent tous les trois.

Le résultat va sur la sortie standard. Un outil qui écrit dans un fichier dont
il choisit lui-même le nom ne peut pas être suivi d'un tube. Si un fichier de
sortie est utile, une option `-o` permet de le proposer sans l'imposer.

Enfin, un outil ne doit pas poser de question quand personne ne peut y
répondre. Si l'entrée standard n'est pas un terminal (`test -t 0` échoue), il
n'y a personne au clavier : l'outil applique alors une valeur par défaut sans
risque, ou s'arrête avec un message qui indique l'option à ajouter, comme
`--yes` ou `-f`.

---

## 14.2 Séparer le résultat des messages

La sortie standard transporte les données, et la sortie d'erreur tout le reste
: diagnostics, avertissements, barre de progression. C'est pour cela que `curl
https://exemple.org/api | jq .` fonctionne : la barre de progression de `curl`
va sur le descripteur 2, et `jq` ne reçoit que le document.

Les messages suivent un format établi : le nom du programme, l'objet en cause,
puis le problème.

```
ls: cannot access 'absent': No such file or directory
```

Dans un pipeline de six étages, le préfixe indique quel étage a écrit le
message. Quand l'erreur porte sur un fichier de données, le format
`fichier:ligne:` permet à un éditeur, ou à `grep`, de retrouver l'endroit :

```
importe: clients.csv:12: champ 3 : nombre attendu, « abc » trouvé
```

---

## 14.3 Une sortie pour l'œil, une sortie pour les programmes

Un tableau aligné pour l'œil se lit mal par programme : ses colonnes se
décalent dès qu'un champ s'allonge, et sa présentation change d'une version à
l'autre. Beaucoup d'outils récents proposent donc deux sorties, lisible par
défaut et structurée sur demande :

```bash
ip addr                    # pour l'œil
ip -j addr | jq -r '.[].ifname'
podman ps --format json
journalctl -o json
```

Une sortie structurée engage son auteur. La documentation de `git status` le
dit explicitement : le format `--porcelain` ne changera pas de façon
incompatible d'une version de Git à l'autre, ni selon la configuration de
l'utilisateur. Quand ce format a dû évoluer, Git a ajouté `--porcelain=v2` au
lieu de modifier le premier. C'est sur cette garantie que s'appuie `magit`,
comme on l'a vu dans la section *magit et le programme git*.

Un outil peut aussi adapter sa sortie à sa destination. `ls` affiche plusieurs
colonnes dans un terminal et un nom par ligne dans un tube :

```bash
ls /usr          # en colonnes
ls /usr | cat    # un nom par ligne
```

Les couleurs suivent la même règle : on les affiche dans un terminal, pas dans
un tube ni dans un fichier, et on respecte la variable `NO_COLOR` quand
l'utilisateur la définit. Sinon, les codes de couleur se retrouvent dans le
fichier redirigé, où ils gênent `grep`.

Pour les listes de noms, une option qui sépare les éléments par un octet nul
(`-0`, `-z`, `--null`) règle le problème des espaces et des sauts de ligne
décrit dans la section *La fragilité des pipelines*. `find -print0`,
`git ls-files -z` et `xargs -0` en sont des exemples.

---

## 14.4 Des codes de retour qui ont un sens

0 signifie le succès, toute autre valeur un échec. Beaucoup d'outils
distinguent en plus deux sortes d'échec : « rien trouvé » et « erreur ».

```bash
grep -q motif fichier;  echo $?   # 0 trouvé, 1 absent, 2 erreur
diff a.txt b.txt;       echo $?   # 0 identiques, 1 différents, 2 erreur
```

Un script, ou un agent, choisit l'étape suivante d'après ce code. Si « fichier
introuvable » et « motif absent » renvoient la même valeur, il ne peut pas les
distinguer. Les codes d'un outil se documentent dans la section *EXIT STATUS*
de sa page de manuel. L'en-tête `sysexits.h` des BSD propose une liste de
valeurs (64 pour une erreur d'usage, par exemple), peu suivie en pratique ;
l'essentiel est que les codes soient documentés et ne changent pas.

---

## 14.5 Des messages d'erreur qui disent quoi faire

Un bon message d'erreur nomme l'objet en cause et, quand c'est possible, la
correction :

```
$ git chekout
git: 'chekout' is not a git command. See 'git --help'.

The most similar command is
	checkout
```

Ce message dit ce qui ne va pas, où trouver de l'aide, et propose la commande
la plus probable. « Erreur : entrée invalide » ne dit rien de tout cela. Un
humain devine parfois ce qui manque ; un agent, qui lit le message comme du
texte pour choisir sa prochaine commande, a besoin qu'on le lui écrive.

---

## 14.6 Simuler avant d'agir, et pouvoir recommencer

Un outil qui modifie quelque chose devrait proposer une simulation, qui
affiche ce qu'il ferait sans le faire.

```bash
make -n          # les commandes qui seraient lancées
rsync -an src/ dst/   # les fichiers qui seraient copiés
git clean -n     # les fichiers qui seraient supprimés
```

C'est ce qu'on demande d'abord à un agent avant une opération risquée, et ce
qu'un utilisateur prudent fait de lui-même.

Un outil qu'on peut relancer sans dégât, c'est-à-dire idempotent, reprend
facilement après une interruption. `mkdir -p` ne proteste pas si le répertoire
existe ; `ln -sf` remplace le lien au lieu d'échouer. Un script d'installation
écrit avec ce genre de commandes peut être relancé autant de fois qu'il le
faut.

---

## 14.7 Rester lisible pour un humain

Un outil conçu uniquement pour être piloté par une machine devient pénible à
utiliser à la main : sortie seulement en JSON, messages écrits pour un
analyseur, aucune valeur par défaut. `ip`, `podman`, `systemctl` et `ffprobe`
permettent les deux usages : un affichage lisible par défaut, une sortie
structurée sur demande.

L'aide en fait partie. `--help` écrit sur la sortie standard et renvoie 0,
pour qu'on puisse taper `outil --help | less` ou `outil --help | grep couleur`
; `--version` affiche la version sur une ligne. Les *GNU Coding Standards*
recommandent les deux, et il suffit de quelques lignes pour les mettre en
place.

---

## 14.8 Documenter en texte, publiquement

Les modèles de langage connaissent `awk` parce qu'ils ont lu sa page de
manuel, des livres et des milliers de réponses sur des forums. Un outil récent
n'a pas cet avantage, comme le note la section *Un écosystème renforcé par les
modèles*, et seule sa documentation peut compenser ce retard.

Une page de manuel, une aide `--help` complète et des exemples dans un dépôt
public servent aux humains comme aux modèles. Ce sont les exemples qui
comptent le plus : une commande complète, avec son entrée et sa sortie,
s'apprend plus vite qu'une liste d'options.

---

## 14.9 Récapitulatif

| Convention | Exemple | Vérification |
|---|---|---|
| Lire stdin si aucun fichier, ou `-` | `sort`, `jq` | `echo a \| outil` |
| Résultat sur stdout seulement | `curl` et sa barre sur stderr | `outil 2>/dev/null` |
| Messages préfixés par le nom | `ls: cannot access…` | lire une erreur |
| Sortie structurée sur demande | `ip -j`, `--porcelain` | `outil --json \| jq .` |
| Format machine stable et versionné | `--porcelain=v2` | lire la documentation |
| Adapter la sortie au terminal | `ls`, `NO_COLOR` | `outil \| cat` |
| Séparateur nul pour les noms | `-print0`, `-z` | un nom avec un espace |
| Codes de retour documentés | `grep` : 0, 1, 2 | `outil; echo $?` |
| Erreurs qui indiquent la correction | `git chekout` | une faute de frappe |
| Simulation | `make -n`, `rsync -n` | comparer avant et après |
| Idempotence | `mkdir -p`, `ln -sf` | lancer deux fois |
| Pas de question sans terminal | `--yes`, `-f` | `outil < /dev/null` |
| `--help` sur stdout, code 0 | GNU | `outil --help \| head` |

---

## Pour aller plus loin

**Les recommandations de syntaxe de POSIX.** *Utility Syntax Guidelines*,
dans le volume *Base Definitions* de POSIX.1, chapitre *Utility Conventions*
: options courtes, `--` pour finir les options, `-` pour l'entrée standard.

**Les *GNU Coding Standards*.** La section *Program Behavior for All
Programs*, en particulier *Standards for Command Line Interfaces*, `--help`
et `--version`, et le format des messages d'erreur.

**Les *Command Line Interface Guidelines*.** Sur `clig.dev` : un guide récent,
écrit par des auteurs d'outils, qui reprend ces conventions et y ajoute ce
qu'ont appris les outils des années 2010.

**La page `git-status(1)`.** Pour la promesse de stabilité du format
`--porcelain` et la raison d'être de sa version 2.

**`no-color.org`.** La convention `NO_COLOR` et la liste des outils qui la
respectent.

**Eric S. Raymond, *The Art of Unix Programming* (2003).** Les règles de
silence, de réparation et de composition, avec des exemples tirés d'outils
réels.

---

## Note de production

Ce chapitre est un premier jet, rédigé le 5 décembre 2026 à partir de
l'ancienne section *Ce que les agents attendent des outils* du chapitre
*L'environnement texte aujourd'hui*. Il clôt la cinquième partie.

**Exécutés et vérifiés** dans le conteneur de rédaction (Git 2.43, GNU grep,
GNU diffutils) : le script `compte-mots` avec des fichiers en argument, avec
`-` et sur l'entrée standard ; les codes de retour de `grep -q` (0, 1, 2) et
de `diff` ; le message de `git chekout` ; le message de `git status` hors
d'un dépôt.

**Donnés d'après la documentation**, non exécutés : `ip -j`, `podman ps
--format json`, `journalctl -o json`, `rsync -an` (absent du conteneur).

**Points à vérifier** avant publication :

- la formulation exacte de la promesse de stabilité dans `git-status(1)`, à
  citer plutôt qu'à paraphraser ;
- le titre exact des sections des *GNU Coding Standards* et de POSIX citées ;
- la valeur de `EX_USAGE` dans `sysexits.h` (64) ;
- l'adresse `clig.dev` et la liste de ses auteurs, si on veut les nommer.

**À décider avec l'auteur :** la longueur. Le chapitre est volontairement
court ; il peut s'enrichir d'un exemple complet (un petit outil écrit en
suivant toutes les conventions), ou au contraire se réduire au tableau
récapitulatif placé en annexe.
