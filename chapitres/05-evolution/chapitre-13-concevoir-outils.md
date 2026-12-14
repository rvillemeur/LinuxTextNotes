# Chapitre 13 — Concevoir de nouvelles commandes

> Brouillon de rédaction. Ce fichier est la source de travail du chapitre ;
> la conversion vers `index.mom` (groff `-mom`) viendra ensuite.

`jq` date de 2012, `ripgrep` de 2016, DuckDB de 2019. Pour adopter ces
commandes, il n'a fallu modifier ni le shell ni les commandes déjà
installées : on les a simplement ajoutées aux pipelines existants. Si elles
s'y insèrent si facilement, c'est qu'elles respectent quelques conventions,
rassemblées ici pour qui écrit une nouvelle commande, qu'il s'agisse d'un
programme compilé ou d'un script de vingt lignes.

Aucune de ces conventions n'est nouvelle : la plupart figurent dans les
recommandations de syntaxe de POSIX et dans les *GNU Coding Standards*. Elles
comptent davantage depuis que des agents logiciels lancent ces commandes, car
ce qui convient à un script convient aussi à un agent.

---

## 13.1 Lire l'entrée standard, écrire sur la sortie standard

Une commande qui lit des données doit accepter des noms de fichiers en
argument, et lire l'entrée standard quand elle n'en reçoit pas, ou quand elle
reçoit `-`. C'est l'une des conventions décrites dans la section *Les
conventions d'un filtre*, et c'est elle qui permet de placer la commande au
milieu d'un pipeline.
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

Le résultat va sur la sortie standard. Une commande qui écrit dans un fichier
dont elle choisit elle-même le nom ne peut pas être suivie d'un tube. Si un fichier de
sortie est utile, une option `-o` permet de le proposer sans l'imposer.

Enfin, une commande ne doit pas poser de question quand personne ne peut y
répondre. Si l'entrée standard n'est pas un terminal (`test -t 0` échoue), il
n'y a personne au clavier : la commande applique alors une valeur par défaut
sans risque, ou s'arrête avec un message qui indique l'option à ajouter,
comme `--yes` ou `-f`. Une commande qui a réellement besoin de l'utilisateur
peut aussi s'adresser directement au terminal, comme le montre la section
*Dialoguer sans quitter le tube*.

---

## 13.2 Séparer le résultat des messages

La sortie standard transporte les données, et la sortie d'erreur tout le reste :
diagnostics, avertissements, barre de progression. C'est pour cela que `curl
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

## 13.3 Trois formes de sortie

Une commande écrit pour trois lecteurs : une personne devant son terminal,
un filtre placé derrière elle dans un tube, un programme qui veut des données
structurées. Les commandes récentes proposent souvent une forme de sortie
pour chacun.

**Le texte brut.** C'est la sortie historique : des lignes, et dans chaque
ligne des champs séparés par des espaces ou des tabulations. Une personne la
lit, et `grep`, `cut` ou `awk` la découpent. C'est la sortie par défaut, et
la seule à produire quand la destination est un tube ou un fichier.

**La sortie mise en forme pour le terminal.** Quand la sortie standard est un
terminal, la commande peut ajouter des codes de contrôle : couleur, gras,
souligné. Ce sont les séquences SGR décrites dans la section *Le répertoire
utile*. `ls --color` distingue les répertoires des fichiers, `grep --color`
surligne le motif trouvé, `git diff` affiche en vert les lignes ajoutées et
en rouge les lignes retirées. Ces codes aident l'œil, mais ne changent pas le
texte : une fois retirés, il reste le même.

**La sortie structurée.** Un tableau aligné pour l'œil se lit mal par
programme : ses colonnes se décalent dès qu'un champ s'allonge, et sa
présentation change d'une version à l'autre. Une option donne alors les
mêmes données dans un format stable, le plus souvent JSON :

```bash
ip addr                    # pour l'œil
ip -j addr | jq -r '.[].ifname'
podman ps --format json
journalctl -o json
```

### Choisir la sortie d'après sa destination

La commande ne peut pas savoir qui la lit, mais elle peut savoir où va sa
sortie. En C, `isatty(1)` indique si le descripteur 1 est un terminal ; en
shell, c'est `test -t 1`. `ls` s'en sert pour passer de plusieurs colonnes
dans un terminal à un nom par ligne dans un tube :

```bash
ls /usr          # en colonnes
ls /usr | cat    # un nom par ligne
```

Les couleurs suivent la même règle : dans un terminal, oui ; dans un tube ou
un fichier, non. Sinon, les codes se retrouvent dans le fichier redirigé, où
ils gênent `grep`. Une deuxième règle s'ajoute : si la variable `NO_COLOR` est
définie, la commande n'affiche aucune couleur, même dans un terminal. Le petit
script suivant applique les deux règles :

```bash
#!/usr/bin/env bash
# existe : indique si chaque nom donné existe, en couleur dans un terminal
if [ -t 1 ] && [ -z "${NO_COLOR:-}" ]; then
    vert=$'\e[32m' rouge=$'\e[1;31m' fin=$'\e[0m'
else
    vert='' rouge='' fin=''
fi
code=0
for nom in "$@"; do
    if [ -e "$nom" ]; then
        printf '%s\t%sprésent%s\n' "$nom" "$vert" "$fin"
    else
        printf '%s\t%sabsent%s\n' "$nom" "$rouge" "$fin"
        code=1
    fi
done
exit "$code"
```

Dans un terminal, « présent » s'affiche en vert et « absent » en rouge gras.
`existe /etc/passwd /nulle/part | cat -v` montre deux lignes sans aucun code,
que `cut -f2` ou `grep absent` traitent sans surprise. La couleur ne porte
ici aucune information que le texte ne donne pas déjà : la sortie reste
lisible sur un terminal sans couleur, ou pour qui distingue mal le rouge du
vert.

Les commandes plus complètes laissent l'utilisateur décider avec une option
`--color` à trois valeurs : `auto` (la règle ci-dessus, par défaut), `never`
et `always`. `always` sert quand le tube aboutit à un programme qui sait
afficher les couleurs :

```bash
git log --color=always | less -R
grep --color=always motif *.c | less -R
```

### Une option pour les programmes

La sortie structurée se demande par une option, puisque rien ne permet de
deviner qu'un programme la lira : `--json` est la plus répandue, `-j` pour
`ip`, `--format json` pour `podman`, `-o json` pour `journalctl`. Les trois
formes donnent les mêmes données : seule la présentation change. Les messages
continuent d'aller sur la sortie d'erreur, et le code de retour ne dépend pas
de la forme choisie.

L'ordre compte : la sortie lisible reste celle par défaut. Une commande qui
ne sort que du JSON, avec des messages écrits pour un analyseur, devient
pénible à utiliser à la main.

Une sortie structurée engage son auteur. La documentation de `git status` le
dit explicitement : le format `--porcelain` ne changera pas de façon
incompatible d'une version de Git à l'autre, ni selon la configuration de
l'utilisateur. Quand ce format a dû évoluer, Git a ajouté `--porcelain=v2` au
lieu de modifier le premier. C'est sur cette garantie que s'appuie `magit`,
l'interface de Git dans Emacs (voir l'annexe *Emacs, un environnement texte à
part*).

Pour les listes de noms, une option qui sépare les éléments par un octet nul
(`-0`, `-z`, `--null`) règle le problème des espaces et des sauts de ligne
décrit dans la section *La fragilité des pipelines*. `find -print0`,
`git ls-files -z` et `xargs -0` en sont des exemples.

---

## 13.4 Dialoguer sans quitter le tube

Certaines commandes ont besoin de l'utilisateur au milieu d'un pipeline.
`fzf`, apparu en 2013, en est l'exemple le plus répandu : il lit une liste sur
son entrée standard, laisse l'utilisateur la filtrer en tapant quelques
lettres, et écrit la ligne choisie sur sa sortie standard.

```bash
vim "$(fzf)"                    # ouvrir un fichier choisi dans l'arborescence
git branch --format='%(refname:short)' | fzf | xargs git switch
ps -eo pid,comm | fzf --header-lines=1 | awk '{print $1}' | xargs kill
```

L'entrée et la sortie standard sont occupées par les données. Pour dialoguer,
`fzf` ouvre `/dev/tty`, qui désigne toujours le terminal de contrôle du
processus (voir la section *Session, groupes de processus, terminal de
contrôle*). Il y lit les touches et y dessine sa liste, sans toucher aux deux
autres descripteurs. Pendant qu'il attend, ses descripteurs le montrent
(colonnes de droite de `ls -l /proc/PID/fd`) :

```
0 -> pipe:[4975]
1 -> /tmp/choix
2 -> /dev/pts/0
3 -> /dev/tty
```

`less` fait de même depuis toujours : dans `ls | less`, l'entrée standard est
le tube, et les touches arrivent par `/dev/tty`.

Les conventions des sections précédentes restent respectées. Le choix part sur
la sortie standard, et le code de retour dit ce qui s'est passé : 0 si une
ligne a été choisie, 1 si rien ne correspondait, 130 si l'utilisateur a
abandonné avec <kbd>Échap</kbd> ou <kbd>Ctrl-C</kbd>, comme une commande
interrompue par `SIGINT`. Un script distingue donc un abandon d'une recherche
sans résultat. Quand le processus n'a pas de terminal de contrôle, il n'y a
personne à qui parler : `fzf` échoue aussitôt avec le code 2, au lieu
d'attendre une réponse qui ne viendra pas. Pour un script, enfin,
`fzf --filter=motif` applique le même tri sans rien demander.

`fzf` ne remplace aucune commande et n'en modifie aucune. Il s'insère entre
deux étages, et toute commande qui produit une liste devient interactive :
`git branch`, `ps`, `find`, ou l'historique de bash, que ses raccourcis
branchent sur <kbd>Ctrl-R</kbd>.

---

## 13.5 Une commande lancée sans terminal

Une commande n'est pas toujours lancée depuis un terminal. Un script appelé
par `cron` ou par un service `systemd` n'en a pas. Un agent logiciel non plus,
ou bien il fait tourner ses commandes dans un pseudo-terminal ouvert pour
l'occasion. Dans tous ces cas, le shell n'est pas interactif : il ne lit pas
`~/.bashrc`, et les alias qu'on y a définis n'existent pas (voir la section
*Interactif ou non interactif*).

Sans terminal, `isatty()` répond non. Une commande qui suit les conventions de
la section *Choisir la sortie d'après sa destination* passe d'elle-même en
sortie brute, sans couleur ni colonnes, ce qu'un programme sait lire. En
revanche, une commande qui doit demander un mot de passe le cherche sur
`/dev/tty`, comme `fzf` plus haut, et ne le trouve pas : `sudo` répond qu'il
lui faut un terminal, `git` qu'il ne peut pas lire le nom d'utilisateur.

Avec un pseudo-terminal, c'est l'inverse : `git log` ou `systemctl status`
croient parler à une personne et lancent `less`, qui attend une touche que
personne ne tapera. D'où les options `--no-pager`, ou la variable
`PAGER=cat`, qu'on voit souvent dans les commandes d'un agent.

Une nouvelle commande évite ces deux pièges avec ce qui précède. Elle vérifie
qu'un terminal est là avant de poser une question, et échoue aussitôt avec un
message clair s'il n'y en a pas, comme `fzf`. Elle accepte la réponse par une
option ou une variable d'environnement (`--yes`, `--password-file`). Si elle
lance un pager, elle permet de s'en passer.

---

## 13.6 Des codes de retour qui ont un sens

0 signifie le succès, toute autre valeur un échec. Beaucoup de commandes
distinguent en plus deux sortes d'échec : « rien trouvé » et « erreur ».

```bash
grep -q motif fichier;  echo $?   # 0 trouvé, 1 absent, 2 erreur
diff a.txt b.txt;       echo $?   # 0 identiques, 1 différents, 2 erreur
```

Un script, ou un agent, choisit l'étape suivante d'après ce code. Si « fichier
introuvable » et « motif absent » renvoient la même valeur, il ne peut pas les
distinguer. Les codes d'une commande se documentent dans la section *EXIT STATUS*
de sa page de manuel. L'en-tête `sysexits.h` des BSD propose une liste de
valeurs (64 pour une erreur d'usage, par exemple), peu suivie en pratique ;
l'essentiel est que les codes soient documentés et ne changent pas.

---

## 13.7 Des messages d'erreur qui disent quoi faire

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

## 13.8 Simuler avant d'agir, et pouvoir recommencer

Une commande qui modifie quelque chose devrait proposer une simulation, qui
affiche ce qu'elle ferait sans le faire.

```bash
make -n          # les commandes qui seraient lancées
rsync -an src/ dst/   # les fichiers qui seraient copiés
git clean -n     # les fichiers qui seraient supprimés
```

C'est ce qu'on demande d'abord à un agent avant une opération risquée, et ce
qu'un utilisateur prudent fait de lui-même.

Une commande qu'on peut relancer sans dégât, c'est-à-dire idempotente, reprend
facilement après une interruption. `mkdir -p` ne proteste pas si le répertoire
existe ; `ln -sf` remplace le lien au lieu d'échouer. Un script d'installation
écrit avec ce genre de commandes peut être relancé autant de fois qu'il le
faut.

---

## 13.9 Documenter en texte, publiquement

Les modèles de langage connaissent `awk` parce qu'ils ont lu sa page de
manuel, des livres et des milliers de réponses sur des forums. Une commande
récente n'a pas cet avantage, comme le note la section *Un écosystème renforcé par les
modèles*, et seule sa documentation peut compenser ce retard.

Une page de manuel, une aide `--help` complète et des exemples dans un dépôt
public servent aux humains comme aux modèles. Ce sont les exemples qui
comptent le plus : une commande complète, avec son entrée et sa sortie,
s'apprend plus vite qu'une liste d'options.

L'aide elle-même suit les conventions d'un filtre. `--help` écrit sur la sortie
standard et renvoie 0, pour qu'on puisse taper `commande --help | less` ou
`commande --help | grep couleur` ; `--version` affiche la version sur une ligne.
Les *GNU Coding Standards* recommandent les deux, et il suffit de quelques
lignes pour les mettre en place.

---

## 13.10 Récapitulatif

| Convention | Exemple | Vérification |
|---|---|---|
| Lire stdin si aucun fichier, ou `-` | `sort`, `jq` | `echo a \| cmd` |
| Résultat sur stdout seulement | `curl` et sa barre sur stderr | `cmd 2>/dev/null` |
| Messages préfixés par le nom | `ls: cannot access…` | lire une erreur |
| Texte brut par défaut | `ls`, `ip addr` | `cmd \| cut -f1` |
| Couleur seulement dans un terminal | `ls --color=auto` | `cmd \| cat -v` |
| Pas de couleur si `NO_COLOR` est définie | `NO_COLOR=1` | `NO_COLOR=1 cmd` |
| Option `--color=auto\|never\|always` | `git`, `grep` | `cmd --color=never` |
| Sortie structurée sur demande | `ip -j`, `--porcelain` | `cmd --json \| jq .` |
| Format machine stable et versionné | `--porcelain=v2` | lire la documentation |
| Séparateur nul pour les noms | `-print0`, `-z` | un nom avec un espace |
| Codes de retour documentés | `grep` : 0, 1, 2 | `cmd; echo $?` |
| Erreurs qui indiquent la correction | `git chekout` | une faute de frappe |
| Simulation | `make -n`, `rsync -n` | comparer avant et après |
| Idempotence | `mkdir -p`, `ln -sf` | lancer deux fois |
| Pas de question sans terminal | `--yes`, `-f` | `cmd < /dev/null` |
| Pager qu'on peut désactiver | `git --no-pager`, `PAGER` | `PAGER=cat cmd` |
| Dialogue par `/dev/tty`, choix sur stdout | `fzf`, `less` | `ls \| cmd \| cat` |
| `--help` sur stdout, code 0 | GNU | `cmd --help \| head` |

Aucune de ces conventions ne demande de bibliothèque, ni d'accord avec les
auteurs des autres commandes. Une commande qui les suit peut être appelée par
une personne au clavier, par un script ou par un agent, sans rien savoir
d'aucun des trois.

---

## Pour aller plus loin

**Les recommandations de syntaxe de POSIX.** *Utility Syntax Guidelines*,
dans le volume *Base Definitions* de POSIX.1, chapitre *Utility Conventions* :
options courtes, `--` pour finir les options, `-` pour l'entrée standard.

**Les *GNU Coding Standards*.** La section *Program Behavior for All
Programs*, en particulier *Standards for Command Line Interfaces*, `--help`
et `--version`, et le format des messages d'erreur.

**Les *Command Line Interface Guidelines*.** Sur `clig.dev` : un guide récent,
écrit par des auteurs de commandes, qui reprend ces conventions et y ajoute ce
qu'ont appris les commandes des années 2010.

**La page `git-status(1)`.** Pour la promesse de stabilité du format
`--porcelain` et la raison d'être de sa version 2.

**`no-color.org`.** La convention `NO_COLOR` et la liste des outils qui la
respectent.

**Eric S. Raymond, *The Art of Unix Programming* (2003).** Les règles de
silence, de réparation et de composition, avec des exemples tirés d'outils
réels.

---

## Note de production

Le 10 décembre 2026, le chapitre a été renommé (*Concevoir des outils pour
l'environnement texte* devient *Concevoir de nouvelles commandes*) et la
section sur les sorties réécrite autour des trois formes : texte brut, mise
en forme pour le terminal, JSON. Le script `existe` a été exécuté dans un
terminal, dans un tube (`cat -v`) et avec `NO_COLOR=1`.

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
