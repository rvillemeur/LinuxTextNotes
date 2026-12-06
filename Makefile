PDF    = document.pdf
SOURCE = main.mom style.mom \
         $(wildcard chapitres/*/index.mom)
ASSETS = $(wildcard chapitres/*/assets/*)
# Brouillons Markdown : un niveau sous chapitres/, ce qui écarte les notes de
# travail rangées plus profond.
BROUILLONS = $(sort $(wildcard chapitres/*/*.md))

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
	  n=`groff -t -mom -Kutf8 -Tps $$mom 2>/dev/null | grep -c '^%%Page:'`; \
	  printf '%-46s %4s\n' $$md $$n; \
	  total=`expr $$total + $$n`; \
	done; \
	echo '-----------------------------------------------------'; \
	printf '%-46s %4s\n' TOTAL $$total

clean:
	rm -f $(PDF) groff.log
	rm -rf .pages

.PHONY: all watch clean pages
