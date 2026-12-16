PDF    = document.pdf
SOURCE = main.mom style.mom \
         $(wildcard chapitres/*/index.mom)
ASSETS = $(wildcard chapitres/*/assets/*)
# Brouillons Markdown : un niveau sous chapitres/, ce qui écarte les notes de
# travail rangées plus profond.
BROUILLONS = $(sort $(wildcard chapitres/*/*.md))
# Les mêmes dans l'ordre de lecture : pour chaque dossier, la page de partie
# d'abord, puis les chapitres.
LIVRE_MD = $(foreach d,$(sort $(wildcard chapitres/*/)),\
             $(wildcard $(d)partie-*.md) \
             $(sort $(filter-out $(d)partie-%,$(wildcard $(d)*.md))))

all: $(PDF)

$(PDF): $(SOURCE) $(ASSETS)
	soelim main.mom | preconv -e utf8 | groff -M . -mom -Tpdf > $(PDF) 2>groff.log
	@if [ -s groff.log ]; then \
	  echo "=== Avertissements groff ===" ; cat groff.log ; fi

watch:
	while inotifywait -e modify $(SOURCE); do make; done

# Compte les pages que feraient les brouillons Markdown, en passant par
# outils/md2mom.pl, au format du livre. Mesure approchée : ni tableaux tbl,
# ni illustrations, ni table des matières, donc un plancher.
pages:
	@rm -rf .pages && mkdir -p .pages
	@total=0; for md in $(BROUILLONS); do \
	  mom=.pages/`echo $$md | tr / _ | sed 's/\.md$$/.mom/'`; \
	  outils/md2mom.pl --papier $$md $$mom; \
	  n=`groff -p -t -mom -Kutf8 -Tps $$mom 2>/dev/null | grep -c '^%%Page:'`; \
	  printf '%-46s %4s\n' $$md $$n; \
	  total=`expr $$total + $$n`; \
	done; \
	echo '-----------------------------------------------------'; \
	printf '%-46s %4s\n' TOTAL $$total

# Compose le livre entier à partir des brouillons Markdown, via
# outils/md2mom.pl. Les fichiers convertis sont mis bout à bout : seul le
# premier garde l'en-tête de md2mom.pl, les autres perdent tout ce qui
# précède leur .START, et chacun commence sur une nouvelle page. pdfmom
# compose en deux passes pour placer la table des matières après le premier
# fichier, l'avant-propos. Le format est celui de l'impression à la demande
# (17,8 × 25,4 cm, voir outils/compose.sh) ; la couverture se fournit à part
# à l'imprimeur : make couverture.
# Le code est composé en DejaVu Sans Mono (traits de boîte compris), avec
# DejaVu Sans en secours pour les caractères absents : voir outils/polices.sh.
livre: livre.pdf

POLICES = polices/devpdf/download

$(POLICES): outils/polices.sh
	outils/polices.sh polices

LIVRE_DEPS = $(LIVRE_MD) outils/md2mom.pl outils/index.pl outils/index.txt \
             outils/bibliographie.pl outils/compose.sh outils/rendu-ms.sh outils/liminaires.mom outils/veuves.pl outils/signets.pl \
             bibliographie.ref $(POLICES) Makefile

livre.pdf: $(LIVRE_DEPS)
	outils/compose.sh $@ $(LIVRE_MD)

# Deux variantes, à côté du livre par défaut, qu'elles ne changent pas.
# livre-couleur : figures en couleur (variantes assets/x-couleur.pic) et code
# coloré par GNU source-highlight, pour l'écran ou une impression couleur.
# livre-relief : figures inchangées, code en monochrome (mots-clés en gras,
# commentaires en italique), pour une impression en noir et blanc.
livre-couleur: livre-couleur.pdf
livre-relief: livre-relief.pdf

VARIANTE_DEPS = $(LIVRE_DEPS) $(wildcard chapitres/*/assets/*.pic) $(wildcard outils/coloration/*)

livre-couleur.pdf: $(VARIANTE_DEPS)
	MD2MOM_COULEUR=1 MD2MOM_CODE=couleur outils/compose.sh $@ $(LIVRE_MD)

livre-relief.pdf: $(VARIANTE_DEPS)
	MD2MOM_CODE=relief outils/compose.sh $@ $(LIVRE_MD)

# Version HTML pour un site Jekyll (GitHub Pages), dans site/ : site/livre/
# (une page par fichier Markdown, sommaire, bibliographie, figures en SVG,
# livre.css) et site/_layouts/livre.html. Le contenu de site/ se copie à la
# racine du blog ; le livre y est servi sous SITE_CHEMIN. Les figures en
# couleur sont composées par groff, une à une, puis converties en SVG ; le
# texte passe par pandoc, le code par source-highlight. Voir outils/site.pl.
SITE_CHEMIN = /livre

site: $(LIVRE_MD) outils/site.pl outils/livre.css bibliographie.ref $(POLICES) \
      $(wildcard chapitres/*/assets/*.pic) $(wildcard outils/coloration/*)
	rm -rf site
	outils/site.pl site$(SITE_CHEMIN) $(SITE_CHEMIN) $(LIVRE_MD)
	@touch site

# Couverture complète pour Lulu (quatrième, dos, première, fond perdu) : la
# largeur du dos dépend du nombre de pages du livre composé.
couverture: couverture.pdf

couverture.pdf: livre.pdf outils/couverture.pl outils/signets.pl quatrieme-de-couverture.md $(POLICES)
	@n=`perl -ne '$$n++ while m{/Type\s*/Page\b(?!s)}g; END { print $$n }' livre.pdf`; \
	outils/couverture.pl $$n quatrieme-de-couverture.md > .livre/couverture.groff; \
	papier=`sed -n '1s/.* papier //p' .livre/couverture.groff`; \
	echo "couverture pour $$n pages, format $$papier (hauteur, largeur)"; \
	preconv -e utf8 .livre/couverture.groff | groff -Tpdf -F polices -P-e -P-p$$papier > $@; \
	outils/signets.pl $@

# Fichiers pour l'imprimeur (Lulu) : le livre et sa couverture repassés par
# Ghostscript (pdfwrite, réglages « prepress »), qui réécrit chaque page en
# PDF simple ; l'outil de contrôle de Lulu refusait une partie du PDF de
# gropdf. Les liens internes y sont en partie perdus : livre.pdf reste la
# version à lire à l'écran.
impression: livre-impression.pdf couverture-impression.pdf

%-impression.pdf: %.pdf
	gs -q -dNOPAUSE -dBATCH -dSAFER -sDEVICE=pdfwrite -dPDFSETTINGS=/prepress \
	   -dCompatibilityLevel=1.4 -dEmbedAllFonts=true -sOutputFile=$@ $< 2>&1 \
	   | grep -v 'too large, embedding a subset' || true
	outils/verif/pdf.pl $@ > /dev/null || { outils/verif/pdf.pl $@ | grep imprimeur; exit 1; }

# Recueil des documents d'origine (sh, vi, curses, troff, eqn, grap, pic, tbl), au
# format du livre, pour un tirage personnel chez Lulu : intérieur et
# couverture. Ces documents ne sont pas sous licence libre : le recueil
# n'est ni publié ni compilé par l'intégration continue. Liste et ordre :
# outils/recueil.txt.
recueil: recueil.pdf recueil-couverture.pdf

recueil.pdf: outils/recueil.pl outils/recueil.txt
	outils/recueil.pl $@ outils/recueil.txt

recueil-couverture.pdf: recueil.pdf outils/recueil-couverture.pl $(POLICES)
	@n=`pdfinfo recueil.pdf | sed -n 's/^Pages: *//p'`; \
	outils/recueil-couverture.pl $$n outils/recueil.txt > .recueil/couverture.groff; \
	papier=`sed -n '1s/.* papier //p' .recueil/couverture.groff`; \
	echo "couverture pour $$n pages, format $$papier (hauteur, largeur)"; \
	preconv -e utf8 .recueil/couverture.groff | groff -Tpdf -F polices -P-e -P-p$$papier > $@

# Compose dans un conteneur (voir Containerfile), sans installer groff et
# les autres outils sur l'hôte. L'image est construite au premier appel.
# Exemple : make conteneur CIBLES="livre couverture"
MOTEUR = podman
IMAGE  = linuxtextnotes
CIBLES = livre

image:
	$(MOTEUR) build -t $(IMAGE) -f Containerfile .

conteneur:
	@$(MOTEUR) image exists $(IMAGE) 2>/dev/null || $(MAKE) image
	$(MOTEUR) run --rm -v "$(CURDIR)":"$(CURDIR)":Z -w "$(CURDIR)" $(IMAGE) make $(CIBLES)

# Vérifications du livre (outils/verif/) : règles de la maison et dates
# (texte.pl), grammaire par LanguageTool (langue.pl), mise en page du PDF
# composé (pdf.pl). Toutes tournent, puis make verif échoue si l'une a trouvé
# un défaut. LanguageTool (Java) est téléchargé une fois par Maven dans
# .verif/. Voir outils/verif/LISEZMOI.
VERIF = outils/verif
LANGUAGETOOL = .verif/languagetool

$(LANGUAGETOOL): $(VERIF)/languagetool/pom.xml
	rm -rf $@
	mvn -q -f $< dependency:copy-dependencies -DoutputDirectory=$(CURDIR)/$@

languagetool: $(LANGUAGETOOL)

verif-texte:
	$(VERIF)/texte.pl $(LIVRE_MD)

verif-langue: $(LANGUAGETOOL)
	LANGUAGETOOL_LIB=$(LANGUAGETOOL) $(VERIF)/langue.pl $(LIVRE_MD)

verif-pdf: livre.pdf
	$(VERIF)/pdf.pl livre.pdf

verif: livre.pdf $(LANGUAGETOOL)
	@r=0; \
	echo '== Règles et dates'; $(VERIF)/texte.pl $(LIVRE_MD) || r=1; \
	echo '== Grammaire'; LANGUAGETOOL_LIB=$(LANGUAGETOOL) $(VERIF)/langue.pl $(LIVRE_MD) || r=1; \
	echo '== Mise en page'; $(VERIF)/pdf.pl livre.pdf || r=1; \
	exit $$r

clean:
	rm -f $(PDF) groff.log livre.pdf livre.log couverture.pdf livre-couleur.pdf livre-couleur.log livre-relief.pdf livre-relief.log
	rm -f recueil.pdf recueil-couverture.pdf livre-impression.pdf couverture-impression.pdf
	rm -rf .pages .livre .recueil .rendus polices site .verif

.PHONY: all watch clean pages livre couverture recueil livre-couleur livre-relief image conteneur \
        verif verif-texte verif-langue verif-pdf languagetool impression
