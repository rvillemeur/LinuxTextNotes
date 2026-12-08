# sh-intro.pdf

S. R. Bourne, *An Introduction to the UNIX Shell*, Bell Laboratories,
Unix Version 7 (1978), volume 2 du manuel.

Il n'en existe pas de PDF d'origine : ce fichier est recomposé avec groff à
partir des sources troff de la V7 (`usr/doc/shell/t.mac`, `t1` à `t4`, et la
base bibliographique `usr/dict/papers/Rv7man`), prises dans
<https://github.com/dspinellis/unix-history-repo>, branche `Research-V7`.
`sh-intro-groff.ms` complète les macros `-ms` de groff (`.UX`, pas de date) :

    cat sh-intro-groff.ms t.mac t1 t2 t3 t4 | grep -v '^\.\.	' \
      | sed 's/^\.MH$/Bell Laboratories\n.br\nMurray Hill, New Jersey 07974/' \
      | refer -e -p Rv7man | groff -ms -Tpdf -P-e -P-pletter > sh-intro.pdf

Les lignes `..<tab>` sont des commentaires de la V7 que groff refuse ; `.MH`
(adresse de Murray Hill) n'existe pas dans le `-ms` de groff.
