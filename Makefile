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
# outils/md2mom.pl. Mesure approchée : ni tableaux tbl, ni illustrations, ni
# table des matières, donc un plancher.
pages:
	@rm -rf .pages && mkdir -p .pages
	@total=0; for md in $(BROUILLONS); do \
	  mom=.pages/`echo $$md | tr / _ | sed 's/\.md$$/.mom/'`; \
	  outils/md2mom.pl $$md $$mom; \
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
# fichier, l'avant-propos (.TOC_AFTER_HERE). La couverture (couverture.groff)
# est composée à part et posée en image pleine page.
# Le code est composé en DejaVu Sans Mono (traits de boîte compris), avec
# DejaVu Sans en secours pour les caractères absents : voir outils/polices.sh.
livre: livre.pdf

POLICES = polices/devpdf/download

$(POLICES): outils/polices.sh
	outils/polices.sh polices

livre.pdf: $(LIVRE_MD) outils/md2mom.pl outils/index.pl outils/index.txt \
           outils/bibliographie.pl bibliographie.ref \
           outils/quatrieme.pl quatrieme-de-couverture.md couverture.groff $(POLICES) Makefile
	@mkdir -p .livre
	groff -F polices -Tpdf -P-pa4 couverture.groff > .livre/couverture.pdf
	outils/quatrieme.pl quatrieme-de-couverture.md | preconv -e utf8 \
	  | groff -F polices -Tpdf -P-pa4 > .livre/quatrieme.pdf
	@n=0; for md in $(LIVRE_MD); do \
	  if [ $$n = 0 ]; then \
	    outils/md2mom.pl --index --tdm 1 $$md | sed 's/^\.START$$/.DOC_COVER_IMAGE .livre\/couverture.pdf 595p 842p\n.DOC_COVER DOC_COVER_IMAGE\n.PAGENUM_STYLE roman\n.NO_TOC_ENTRY\n&/'; \
	    printf '.special DJS\n.rchar \\[br]\n.TOC_AFTER_HERE\n'; \
	  else echo .NEWPAGE; \
	    if [ $$n = 1 ]; then printf '.PAGENUM_STYLE DIGIT\n.PAGENUMBER 1\n'; fi; \
	    outils/md2mom.pl --index $$md | sed -e '1,/^\.START$$/d' -e '/^\.nr md\*hy/d'; fi; \
	  n=$$((n+1)); \
	done > .livre/corps.mom
	outils/bibliographie.pl bibliographie.ref > .livre/bibliographie.mom
	@printf '.COLLATE\n.COLUMNS 1\n.PAGINATE OFF\n.NO_TOC_ENTRY\n.START\n\\&\n\\h\047-\\n[.o]u-\\n[.in]u-4p\047\\v\047-\\n[nl]u-\\n[.v]u-4p\047\\X\047pdf: pdfpic .livre/quatrieme.pdf -L 603p 853p\047\n' > .livre/quatrieme.mom
	@printf '.TOC_HEADER_STRING "Table des matières"\n.TOC\n' > .livre/tdm.mom
	# Une première composition, sans sortie, relève les pages des marques d'index.
	cat .livre/corps.mom .livre/bibliographie.mom .livre/tdm.mom \
	  | preconv -e utf8 | groff -z -Tpdf -mom -p -t -F polices 2> .livre/marques.log
	outils/index.pl .livre/marques.log > .livre/index.mom
	cat .livre/corps.mom .livre/bibliographie.mom .livre/index.mom .livre/quatrieme.mom .livre/tdm.mom \
	  | preconv -e utf8 > .livre/livre.utf8.mom
	pdfmom -F polices -p -t .livre/livre.utf8.mom 2>&1 >$@ | grep -v '^IX	' > livre.log || true
	@if [ -s livre.log ]; then \
	  echo "=== Avertissements groff ===" ; cat livre.log ; fi

clean:
	rm -f $(PDF) groff.log livre.pdf livre.log
	rm -rf .pages .livre polices

.PHONY: all watch clean pages livre
