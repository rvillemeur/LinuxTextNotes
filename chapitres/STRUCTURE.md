# Structure du livre

Ordre de lecture et correspondance entre les brouillons Markdown et les
fichiers `.mom` à produire. C'est la source unique pour l'étape de conversion :
`main.mom` ne doit `.so` que des `index.mom` existants, et aucun n'est encore
écrit pour cette structure.

Le livre compte cinq parties et treize chapitres, suivis d'une conclusion
générale qui n'appartient à aucune partie, puis de deux annexes. Chaque partie a une page
d'ouverture (`partie-N.md`), qui n'est pas un chapitre et ne porte pas de
numéro de section. `-mom` n'a pas de niveau « partie » : une macro `.PARTIE`
reste à écrire dans `style.mom`, et elle doit produire une page d'ouverture
sans entrée de table des matières de niveau 1.

| Ordre | Fichier | Titre |
|---|---|---|
| — | `00-avant-propos/avant-propos.md` | Avant-propos (`index.mom` est l'ancienne ébauche, à remplacer) |
| I | `01-bash/partie-1.md` | Partie I — Le shell |
| 1 | `01-bash/chapitre-01-shell-session.md` | Le shell et la session |
| 2 | `01-bash/chapitre-02-redirections-tubes.md` | Redirections et tubes |
| 3 | `01-bash/chapitre-03-processus-signaux.md` | Processus, orchestration et signaux |
| II | `02-outils/partie-2.md` | Partie II — Les outils en ligne de commande |
| 4 | `02-outils/chapitre-04-texte-interface.md` | Le texte, les filtres et les motifs |
| 5 | `02-outils/chapitre-05-grep-sed-awk.md` | `grep`, `sed` et `awk` |
| 6 | `02-outils/chapitre-06-fichiers-formats.md` | Fichiers, formats et objets |
| 7 | `02-outils/chapitre-07-piloter-systeme.md` | Piloter le système |
| III | `03-terminal/partie-3.md` | Partie III — Le terminal |
| 8 | `03-terminal/chapitre-08-tty.md` | Du télétype au pseudo-terminal |
| 9 | `03-terminal/chapitre-09-codes-tui.md` | Codes de contrôle et interfaces texte |
| IV | `04-groff/partie-4.md` | Partie IV — groff |
| 10 | `04-groff/chapitre-10-composer-groff.md` | Composer avec groff |
| 11 | `04-groff/chapitre-11-chaine-composition.md` | La chaîne de composition autour de groff |
| V | `05-evolution/partie-5.md` | Partie V — Un environnement qui évolue |
| 12 | `05-evolution/chapitre-12-texte-aujourdhui.md` | L'environnement texte aujourd'hui |
| 13 | `05-evolution/chapitre-13-concevoir-outils.md` | Concevoir de nouvelles commandes |
| — | `99-conclusion/conclusion.md` | Conclusion (hors partie) |
| A | `annexes/annexe-a-emacs.md` | Annexe A — Emacs, un environnement texte à part |
| B | `annexes/annexe-b-mecanismes-groff.md` | Annexe B — Les mécanismes internes de groff |

## Conventions de renvoi

Aucun renvoi ne cite un numéro. On écrit « la section *titre de la section* »,
« le chapitre *titre du chapitre* », « la première partie » ou « la partie
*Le terminal* ». Raison : `-mom` numérote les titres mais ne résout pas les
renvois, de sorte qu'un numéro cité dans le texte est une dette à maintenir à
la main, et toute redécoupe la réveille. Les titres, eux, survivent au
déplacement d'un chapitre.

Les numéros de section (`## 7.3`) restent dans les brouillons : ils sont
produits automatiquement par `-mom` à la conversion, et servent de repère
pendant la rédaction.

## Fil conducteur de la partie I

Les huit étapes du parcours de bash traversent les trois chapitres de la
première partie : étapes 1 à 4 au chapitre 1, étape 5 au chapitre 2, étapes 6
à 8 au chapitre 3. Ne pas renommer ces en-têtes sans renuméroter les étapes.

## Restructuration de la partie V (5 décembre 2026)

- La partie V s'appelait « Le texte à l'épreuve » ; elle devient « Un
  environnement qui évolue ». Le répertoire `05-epreuve/` est renommé
  `05-evolution/`.
- Le chapitre sur Emacs passe dans la partie *Le terminal*, après `vi`
  (chapitre 10). Les chapitres groff deviennent 11 et 12.
- Le chapitre « Le texte à l'épreuve de l'IA » devient *L'environnement texte
  aujourd'hui* (13). Les « trois affirmations réfutables » sont retirées. La
  fragilité des pipelines est déplacée dans *Redirections et tubes*, la limite
  du pilotage du bureau dans *Piloter le système*.
- Nouveau chapitre 14, *Concevoir des outils pour l'environnement texte*
  (renommé *Concevoir de nouvelles commandes* le 10/12), tiré
  de l'ancienne section *Ce que les agents attendent des outils*.

## Annexes (11 décembre 2026)

- Le chapitre sur Emacs quitte la partie *Le terminal* et devient l'annexe A,
  *Emacs, un environnement texte à part* : Emacs s'accommode du terminal mais
  en réimplémente l'essentiel, et forme un environnement à lui seul.
- La section *Les mécanismes internes de groff* (environnements, diversions,
  trappes, registres d'état) quitte le chapitre *Groff sous le capot : la
  machine à mettre en page*, renommé *La chaîne de composition autour de
  groff*, et devient l'annexe B : niveau de détail utile à qui écrit des macros, moins
  au propos du livre.
- Les chapitres suivants sont renumérotés : groff 10 et 11, partie V 12 et 13.
  Le répertoire `chapitres/annexes/` se trie après `99-conclusion/`, ce qui
  place les annexes après la conclusion sans changer le `Makefile`.
