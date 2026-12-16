# LinuxTextNotes

Manuscrit du livre *L'environnement texte sous Linux. Bash, terminal et ligne
de commande. Plus de cinquante ans au compteur, toujours d'actualité à l'heure
de l'IA*, écrit en français.

Le livre décrit l'environnement texte de Linux, du shell au terminal et à la
composition de documents. Il montre que cette interface, malgré son âge et les
failles de conception apparues avec le temps, reste vivante et d'actualité.
Il ne cherche pas à la défendre contre les interfaces graphiques : chaque
mécanisme est expliqué à partir de commandes qu'on peut lancer soi-même.

## État

Le manuscrit est complet (environ 88 000 mots) et en cours de relecture. La
passe de style est intégrée à `main`, seule branche du dépôt. Chaque chapitre se termine par une note de production qui
indique ce qui a été vérifié et ce qui reste à vérifier avant publication.

## Plan

- Avant-propos
- **Partie I. Le shell**
  1. Le shell et la session
  2. Redirections et tubes
  3. Processus, orchestration et signaux
- **Partie II. Les outils en ligne de commande**
  4. Le texte, les filtres et les motifs
  5. `grep`, `sed` et `awk`
  6. Fichiers et formats
  7. Piloter le système
- **Partie III. Le terminal**
  8. Du télétype au pseudo-terminal
  9. Codes de contrôle et interfaces texte
- **Partie IV. groff**
  10. Composer avec groff
  11. La chaîne de composition autour de groff
- **Partie V. Un environnement qui évolue**
  12. L'environnement texte aujourd'hui
  13. Concevoir de nouvelles commandes
- Conclusion
- Annexe A. Emacs, un environnement texte à part
- Annexe B. Les mécanismes internes de groff
- Bibliographie et index

## Organisation du dépôt

- `chapitres/NN-*/` : les brouillons Markdown, une page d'introduction par
  partie (`partie-N.md`) puis les chapitres ; `chapitres/annexes/` : les
  annexes, composées après la conclusion. Les figures sont dessinées en
  `pic` dans `assets/`, avec un aperçu `.png` pour la lecture du Markdown.
  Les sous-dossiers plus profonds (`bash/`, `tty/`, `parking_lot/`, etc.)
  sont des notes de travail qui n'entrent pas dans le livre.
- `chapitres/STRUCTURE.md` : ordre de lecture et conventions (les renvois se
  font par titre de section, jamais par numéro).
- `quatrieme-de-couverture.md` : le texte de la quatrième de couverture,
  composée avec la couverture par `outils/couverture.pl` (voir plus bas).
- `bibliographie.ref`, `outils/index.txt` : les sources de la bibliographie et
  de l'index.
- `outils/` : les scripts de composition, en Perl (`md2mom.pl`, `index.pl`,
  `bibliographie.pl`, `veuves.pl`, `signets.pl`, `couverture.pl`, `site.pl`,
  `recueil.pl`, `recueil-couverture.pl`), l'enchaînement (`compose.sh`), les
  pages de titre et de copyright (`liminaires.mom`), la préparation des
  polices (`polices.sh`), la coloration du code (`coloration/`, pour
  source-highlight) et la feuille de style du site (`livre.css`).
- `THESE.md`, `RELECTURE.md`, `PROMPT.md` : notes de travail sur le point de
  vue du livre, la relecture et le brief initial.

## Composer le PDF

Le livre est composé avec groff et les macros `-mom`. `make livre` convertit
chaque brouillon Markdown avec `outils/md2mom.pl`, les met bout à bout dans
l'ordre de lecture et produit `livre.pdf`. Les figures passent par `pic`, les
tableaux par `tbl`. Une première composition relève les pages de l'index, et
`pdfmom` compose en deux passes pour placer la table des matières en tête.
Ensuite `outils/veuves.pl` repère dans le PDF les dernières lignes de
paragraphe restées seules en haut de page, avance le saut de page d'une ou
deux lignes dans le source, et le livre est recomposé. Enfin `outils/signets.pl`
retouche les signets du PDF : caractères hors latin-1, et table des matières
rangée à sa place, avant la partie I.

Le PDF est l'intérieur du livre, au format de l'impression à la demande :
17,8 × 25,4 cm (format « Executive » de Lulu), marge intérieure de 2,6 cm et
extérieure de 1,7 cm, parties,
chapitres, bibliographie et index en page de droite, toutes les polices
incorporées. La couverture se fournit à part à l'imprimeur : `make
couverture` produit `couverture.pdf` d'un seul tenant (quatrième, dos,
première, 3,175 mm de fond perdu), avec un dos de pages / 444 + 0,06 pouce,
la largeur que donne Lulu pour un livre broché en papier standard.

## Cibles de compilation

| Cible | Produit | Outils en plus de la base |
|---|---|---|
| `make livre` | `livre.pdf` (et `livre.log`) : le livre par défaut, figures et code en noir et blanc | |
| `make couverture` | `couverture.pdf` : quatrième, dos et première d'un seul tenant, d'après le nombre de pages de `livre.pdf` | |
| `make livre-couleur` | `livre-couleur.pdf` : figures en couleur (variantes `assets/x-couleur.pic`) et code coloré, pour l'écran ou une impression couleur | source-highlight |
| `make livre-relief` | `livre-relief.pdf` : figures inchangées, code en monochrome (mots-clés en gras, commentaires en italique), pour une impression en noir et blanc | source-highlight |
| `make site` | `site/` : la version HTML pour un blog Jekyll (voir plus bas) | pandoc, source-highlight, ghostscript |
| `make pages` | le nombre approximatif de pages par chapitre, sur la sortie standard | |
| `make recueil` | `recueil.pdf` et `recueil-couverture.pdf` : recueil personnel des documents d'origine (voir plus bas) | ghostscript |
| `make verif` | vérifie le texte (règles de la maison, dates, grammaire par LanguageTool) et la mise en page de `livre.pdf` ; voir `outils/verif/LISEZMOI` | Java, Maven |
| `make clean` | supprime les PDF, les journaux, `site/` et les fichiers intermédiaires | |

Les variantes ne changent pas le livre par défaut. Les avertissements de groff
vont dans `livre.log`, `livre-couleur.log` ou `livre-relief.log`, qui doivent
rester vides. `make` sans argument compose encore l'ancienne ébauche
`main.mom` en `document.pdf`, qui n'est plus tenue à jour.

Base commune (noms de paquets Debian ou Ubuntu) :

```
groff fontforge fonts-dejavu-core fonts-urw-base35 poppler-utils
```

Pour tout composer, livre, variantes et site :

```
groff fontforge fonts-dejavu-core fonts-urw-base35 poppler-utils source-highlight pandoc ghostscript
```

`outils/polices.sh`, appelé par le Makefile, installe les polices DejaVu pour
groff dans `polices/` : le code est composé en DejaVu Sans Mono, avec DejaVu
Sans en secours pour les caractères absents.

```bash
make livre couverture           # le livre à imprimer et sa couverture
make livre-couleur livre-relief # les deux variantes
make site                       # la version HTML, dans site/
```

## Composer dans un conteneur

Le `Containerfile` décrit une image Fedora qui contient tous les outils
nécessaires (groff, fontforge, polices DejaVu et URW, poppler, ghostscript,
source-highlight, pandoc). Rien n'est alors à installer sur la machine hôte
en dehors de podman :

```bash
podman build -t linuxtextnotes .
podman run --rm -v "$PWD":"$PWD":Z -w "$PWD" linuxtextnotes make livre couverture
```

Le dépôt est monté au même chemin que sur l'hôte, parce que
`polices/devpdf/download` enregistre des chemins absolus : une composition
lancée ensuite hors du conteneur les retrouve. L'option `:Z` donne le bon
contexte SELinux au dossier monté. Avec podman sans privilèges, les fichiers
produits appartiennent à l'utilisateur de l'hôte.

Le `Makefile` résume ces deux commandes :

```bash
make conteneur                          # make livre dans le conteneur
make conteneur CIBLES="livre-couleur site"
make image                              # reconstruire l'image
make conteneur MOTEUR=docker            # avec docker plutôt que podman
```

## Version HTML

`make site` produit une version HTML du livre pour un site Jekyll (GitHub
Pages) : dans `site/livre/`, une page par fichier Markdown, un sommaire, la
bibliographie, les figures en SVG et une feuille de style ; dans
`site/_layouts/`, la mise en page des chapitres. Le contenu de `site/` se
copie à la racine du blog. Le texte passe par pandoc, le code par
source-highlight (mêmes classes que le livre en couleur), et chaque figure
`pic`, dans sa variante en couleur, est composée seule par groff puis
convertie en SVG (gs, pdftocairo).

## Recueil des documents d'origine

`make recueil` rassemble au format du livre les documents d'origine cités
(shell Bourne, vi, curses, troff, eqn, grap, pic, tbl), d'après la liste
`outils/recueil.txt`, pour un tirage personnel. Ces documents ne sont pas sous
licence libre : le recueil n'est ni publié ni composé par l'intégration
continue.

## Intégration continue

À chaque poussée, GitHub Actions compose le livre et sa couverture, les
variantes couleur et relief, et la version HTML. Les PDF sont publiés en
artefact nommé `livre` (`livre.pdf`, `livre.log`, `livre-couleur.pdf`,
`livre-relief.pdf`, `couverture.pdf`), le site en artefact nommé `site`. Une
étiquette `v*` crée en plus une version avec les quatre PDF joints.

## Licence

Le texte du livre, ses figures et sa couverture sont diffusés sous licence
Creative Commons Attribution – Partage dans les mêmes conditions 4.0
International (CC BY-SA 4.0, voir `LICENSE`).

Les outils de composition (le dossier `outils/` et le `Makefile`) restent
sous GNU Affero General Public License, version 3 (voir `outils/LICENSE`) :
une licence Creative Commons ne convient pas à du logiciel.
