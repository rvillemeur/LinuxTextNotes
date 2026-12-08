# curses-intro.pdf

Kenneth C. R. C. Arnold, *Screen Updating and Cursor Movement Optimization:
A Library Package*, University of California, Berkeley, révision du
16 avril 1986 (4.3BSD, PS1:18).

Il n'en existe pas de PDF d'origine : ce fichier est recomposé avec groff à
partir des sources `-me` de 4.3BSD (`usr/doc/ps1/18.curses`), prises dans
<https://github.com/dspinellis/unix-history-repo>, branche `BSD-4_3`.
vgrind n'étant pas disponible, les programmes C des annexes (`*.c` → `*.gr`)
sont composés en police à chasse fixe, sans mots-clés en gras :

    for c in win_st twinkle1 twinkle2 life; do
      { printf '.nf\n.ft CW\n.ps -1\n.vs -1\n.ta 8n 16n 24n 32n 40n 48n 56n 64n\n'
        sed -e 's/\\/\\e/g' -e "s/^\([.']\)/\\\\\&\1/" $c.c
        printf '.vs\n.ps\n.ft\n.fi\n'; } > $c.gr
    done
    cp intro.2 intro.2.tbl; cp appen.A appen.A.tbl
    soelim Master | tbl | groff -me -Tpdf -P-e -P-pletter > curses.pdf
    qpdf --empty --pages curses.pdf 1,27,2-26 -- curses-intro.pdf

La dernière commande remet la table des matières, que `-me` compose en
dernier, juste après la page de titre.
