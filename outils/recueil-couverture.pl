#!/usr/bin/env perl
# Couverture du recueil des documents d'origine (make recueil), sur le
# modèle de celle du livre (outils/couverture.pl) : d'un seul tenant
# (quatrième, dos, première), 3,175 mm de fond perdu, format Executive,
# couleurs Tokyo Night. Dos : pages / 444 + 0,06 pouce (papier standard
# Lulu). La quatrième liste les documents de outils/recueil.txt. Sortie :
# source groff, à composer avec preconv, -Tpdf et -F polices ; la première
# ligne de commentaire donne le format de page à passer à gropdf.
#
# usage : outils/recueil-couverture.pl PAGES outils/recueil.txt > couverture.groff

use strict;
use warnings;
use utf8;

binmode STDOUT, ':encoding(UTF-8)';
my $pages = shift // die "usage : $0 PAGES outils/recueil.txt\n";
my $liste = shift // 'outils/recueil.txt';
open my $in, '<:encoding(UTF-8)', $liste or die "$liste : $!\n";
my @docs = map { chomp; [split /\t/] } grep { !/^#/ && /\S/ } <$in>;

my ($l, $h, $fp) = (7 * 72, 10 * 72, 0.125 * 72);
my $dos = ($pages / 444 + 0.06) * 72;
my $largeur = 2 * $fp + 2 * $l + $dos;
my $hauteur = 2 * $fp + $h;
my $marge = 0.85 * 72;
my $x_quatrieme = $fp + $marge;
my $x_dos = $fp + $l;
my $x_premiere = $x_dos + $dos + $marge;
my $ligne = $l - 2 * $marge;

sub g {
    my ($t) = @_;
    $t =~ s/\\/\\e/g;
    $t =~ s/^(?=[.'])/\\&/;
    return $t;
}
sub p { sprintf '%.2fp', @_ }
sub vpos { '.sp |' . p($fp + shift) }
my $cm = 72 / 2.54;
my $curseur = "\\M[violet]\\D'P 0.24c 0 0 -0.4c -0.24c 0'\\M[]";

printf ".\\\" papier %.4fi,%.4fi\n", $hauteur / 72, $largeur / 72;
print <<"FIN";
.\\" Couverture produite par outils/recueil-couverture.pl pour $pages pages : ne pas modifier.
.pl ${\ p($hauteur)}
.po 0
.ll ${\ p($largeur)}
.defcolor fond rgb #1a1b26
.defcolor ambre rgb #7aa2f7
.defcolor gris rgb #565f89
.defcolor blanc rgb #c0caf5
.defcolor violet rgb #bb9af7
.defcolor sous rgb #9aa5ce
.nf
.sp |0
\\v'-1c'\\M[fond]\\D'P ${\ p($largeur + 30)} 0 0 ${\ p($hauteur + 60)} -${\ p($largeur + 30)} 0'\\M[]
FIN

# Première de couverture : un ls des fichiers, puis le titre.
my $h1 = "\\h'" . p($x_premiere) . "'";
print vpos(3.2 * $cm), "\n.ft CR\n.ps 11\n.vs 17p\n.gcolor gris\n";
print "${h1}\$ ls ~/documents-d-origine\n.gcolor ambre\n";
print "$h1$_\n" for 'vi-intro.pdf   trofftut.pdf', 'troff.pdf  eqn.pdf  grap.pdf', 'pic.pdf    tbl.pdf';
print ".gcolor gris\n${h1}\$ $curseur\n";
print vpos(10 * $cm), "\n.ft CB\n.ps 34\n.vs 41p\n.gcolor blanc\n";
print "$h1$_\n" for 'Documents', "d'origine";
print ".sp 0.8c\n.ft CR\n.ps 12\n${h1}\\m[violet]\\D'l 2.6c 0'\\m[]\n.sp 0.5c\n.gcolor sous\n";
print "${h1}vi, troff, eqn, grap, pic, tbl\n";
print vpos($h - 2.8 * $cm), "\n.ps 12\n.gcolor blanc\n${h1}Berkeley \\[md] Bell Labs\n";

# Quatrième de couverture : la liste des documents.
my $h4 = "\\h'" . p($x_quatrieme) . "'";
print vpos(2.8 * $cm), "\n.ft CB\n.ps 14\n.vs 21p\n.gcolor blanc\n";
print "${h4}Documents d'origine\n.sp 0.3c\n.ft CR\n.ps 10\n.gcolor sous\n";
print "${h4}vi, troff, eqn, grap, pic, tbl\n";
print ".sp 0.4c\n${h4}\\m[violet]\\D'l 2.6c 0'\\m[]\n.sp 0.9c\n";
print ".po ", p($x_quatrieme), "\n.ll ", p($ligne), "\n.fi\n.ad l\n.hy 0\n";
print ".ft CR\n.ps 9.5\n.vs 15p\n.gcolor blanc\n";
print <<'FIN';
Sept documents de référence, réunis pour être lus sur papier\~:
l'introduction à vi écrite à Berkeley, le tutoriel et le manuel de troff,
puis les manuels des préprocesseurs eqn, grap, pic et tbl, écrits aux Bell
Labs. Les pages d'origine sont reproduites telles quelles.
.sp 0.6c
FIN
for my $d (@docs) {
    my (undef, undef, $titre, $auteurs, $date) = @$d;
    print ".gcolor blanc\n", g($titre), "\n.br\n.ps 8.5\n.gcolor sous\n",
        g($auteurs), " \\[em] ", g($date), "\n.br\n.ps 9.5\n.sp 0.3c\n";
}
print ".sp 0.4c\n.gcolor ambre\nRecueil personnel, hors commerce.\n.br\n";
print ".nf\n.po 0\n.ll ", p($largeur), "\n";
print vpos($h - 2.8 * $cm), "\n.ps 12\n.gcolor gris\n$h4\$ $curseur\n";

# Dos, de bas en haut ; pas de texte sur un dos de 80 pages ou moins.
if ($pages > 80) {
    my $tourne = "\\X'ps: exec gsave currentpoint 2 copy translate -90 rotate neg exch neg exch translate'";
    my $fin = "\\X'ps: exec grestore'";
    my $x = "\\h'" . p($x_dos + $dos / 2 + 3.5) . "'";
    print vpos($h - 2.2 * $cm), "\n.ft CB\n.ps 10\n.gcolor blanc\n";
    print "$x$tourne", "Documents d'origine", "$fin\n";
    print ".ft CR\n.ps 9\n.gcolor sous\n";
    print vpos(2.2 * $cm + 6 * $cm), "\n";
    print "$x$tourne", 'vi, troff, eqn, grap, pic, tbl', "$fin\n";
}
