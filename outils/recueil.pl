#!/usr/bin/env perl
# Réunit en un seul volume imprimable les documents d'origine cités dans le
# livre (sh, vi, curses, troff, eqn, grap, pic, tbl), au format du livre : Executive,
# 17,8 × 25,4 cm, pour l'impression à la demande chez Lulu.
#
# Les documents sont listés dans outils/recueil.txt, dans l'ordre du
# recueil. Chaque page d'origine (Letter ou A4) est réduite pour que son
# cadre (le texte, sans les marges) tienne entre les marges du livre :
# 2,6 cm à l'intérieur (Lulu demande au moins 2,54 cm de 151 à 400 pages),
# 1,35 cm à l'extérieur, 1,5 cm en haut, 2 cm en bas. Chaque document
# commence en page de droite. Le numéro de page du recueil est ajouté en
# bas, côté extérieur ; la pagination d'origine reste visible.
#
# En tête : page de titre, mentions au verso, sommaire, page blanche,
# composés par groff. Ghostscript assemble le tout en une passe : une
# procédure BeginPage place chaque page d'origine, une procédure EndPage
# imprime le numéro, et des pdfmark donnent les signets et les infos du
# document. Toutes les polices sont incorporées (Lulu le demande).
#
# Ces documents ne sont pas sous licence libre : le recueil est destiné à
# un usage personnel et n'est ni publié ni compilé par l'intégration
# continue.
#
# usage : outils/recueil.pl recueil.pdf [outils/recueil.txt]

use strict;
use warnings;
use utf8;
use Encode qw(encode);
binmode $_, ":encoding(UTF-8)" for \*STDOUT, \*STDERR;

my $sortie = shift // die "usage : $0 recueil.pdf [outils/recueil.txt]\n";
my $liste = shift // 'outils/recueil.txt';
my $d = '.recueil';
mkdir $d;

# Format et marges, en points.
my ($L, $H) = (7 * 72, 10 * 72);
my ($int, $ext, $haut, $bas) = map { $_ * 72 / 2.54 } 2.6, 1.35, 1.5, 2;
my $y_folio = 0.55 * 72;      # au-dessus des 0,5 pouce de sécurité de Lulu
my $liminaires = 4;           # titre, mentions, sommaire, page blanche

open my $in, '<:encoding(UTF-8)', $liste or die "$liste : $!\n";
my @docs;
while (<$in>) {
    chomp;
    next if /^#/ || !/\S/;
    my %e;
    @e{qw(fichier cadre titre auteurs date signet)} = split /\t/;
    die "$liste:$. : six champs attendus\n" unless defined $e{signet};
    -f $e{fichier} or die "$e{fichier} : introuvable\n";
    @e{qw(x0 y0 x1 y1)} = split ' ', $e{cadre};
    my $info = `pdfinfo "$e{fichier}"`;
    ($e{pages}) = $info =~ /^Pages:\s+(\d+)/m or die "$e{fichier} : pdfinfo\n";
    push @docs, \%e;
}

# Pagination : chaque document commence sur une page impaire.
my $page = $liminaires;    # pages déjà posées
my @entrees;               # fichiers passés à Ghostscript, dans l'ordre
for my $e (@docs) {
    if ($page % 2) { push @entrees, "$d/blanche.pdf"; $page++ }
    $e->{debut} = $page + 1;
    push @entrees, $e->{fichier};
    $page += $e->{pages};
}
if ($page % 2) { push @entrees, "$d/blanche.pdf"; $page++ }
my $total = $page;

# Pages liminaires et page blanche, en groff.
sub g {    # texte → groff
    my ($t) = @_;
    $t =~ s/\\/\\e/g;
    $t =~ s/—/\\[em]/g;
    $t =~ s/^(?=[.'])/\\&/;
    return $t;
}
open my $f, '>:encoding(UTF-8)', "$d/liminaires.groff" or die;
print $f <<'FIN';
.pl 10i
.po 2.6c
.ll 13.75c
.nf
.ft R
.sp |6.5c
.ce 99
.ps 26
.vs 32p
.ft B
Documents d'origine
.sp 0.6c
.ps 14
.vs 18p
.ft I
sh, vi, curses, troff, eqn, grap, pic, tbl
.sp 4c
.ft R
.ps 12
.vs 16p
Manuels de Berkeley et des Bell Labs
réunis pour une lecture sur papier
.ce 0
.bp
.sp |17c
.fi
.ad l
.ps 9
.vs 12p
Recueil assemblé pour un usage personnel, à partir des fichiers PDF des
documents d'origine. Chaque document reste la propriété de ses auteurs et de
ses éditeurs (University of California, Berkeley\~; AT&T Bell Laboratories)
ou de leurs ayants droit. Ce recueil n'est pas destiné à la diffusion.
.sp 0.5v
Les pages d'origine sont reproduites telles quelles, réduites au format
17,8\~\[mu]\~25,4\~cm. Les introductions au shell et à curses, dont il
n'existe pas de PDF d'origine, sont recomposées avec groff à partir de
leurs sources troff (Unix V7 et 4.3BSD). Chaque document garde sa propre numérotation\~; celle du
recueil figure en bas de page, côté extérieur.
.sp 0.5v
Assemblé avec groff, Ghostscript et Perl\~: \f[CR]make recueil\f[R].
.bp
.nf
.po 2.6c
.ll 12.58c
.sp |3c
.ps 18
.vs 24p
.ft B
Sommaire
.ft R
.sp 1.2c
FIN
for my $e (@docs) {
    printf $f ".ps 11\n.vs 14p\n.ta 12.58cR\n.tc .\n%s \t %d\n.tc\n",
        g($e->{titre}), $e->{debut};
    printf $f ".ps 9.5\n.vs 13p\n.ft I\n%s \\[em] %s\n.ft R\n.sp 0.7c\n", g($e->{auteurs}), g($e->{date});
}
print $f ".bp\n\\&\n";
close $f;
open $f, '>', "$d/blanche.groff" or die;
print $f "\\&\n";
close $f;
for my $n (qw(liminaires blanche)) {
    system("preconv -e utf8 $d/$n.groff | groff -Tpdf -P-e -P-p10i,7i > $d/$n.pdf") == 0
        or die "groff : $n\n";
}

# Placement de chaque page : une procédure par page du recueil, appelée par
# BeginPage (mise à l'échelle, puis découpe au cadre) ; une autre par
# EndPage (le numéro de page).
my (@debut, @fin);
push @debut, '{}' for 1 .. $total;
push @fin, '{}' for 1 .. $total;
my ($lx, $ly) = ($L - $int - $ext, $H - $haut - $bas);   # surface utile
for my $e (@docs) {
    my ($w, $h) = ($e->{x1} - $e->{x0}, $e->{y1} - $e->{y0});
    my $s = $lx / $w < $ly / $h ? $lx / $w : $ly / $h;
    $e->{echelle} = $s;
    for my $i (0 .. $e->{pages} - 1) {
        my $p = $e->{debut} + $i;    # numéro de page, à partir de 1
        my $gauche = $p % 2 ? $int : $ext;
        my $tx = $gauche + ($lx - $s * $w) / 2;
        my $ty = $bas + ($ly - $s * $h) / 2;
        $debut[$p - 1] = sprintf '{ %.2f %.2f translate %.4f dup scale %g %g translate %g %g %g %g rectclip }',
            $tx, $ty, $s, -$e->{x0}, -$e->{y0}, $e->{x0}, $e->{y0}, $w, $h;
        my $x = $p % 2 ? sprintf('%.2f (%d) dup stringwidth pop 3 -1 roll exch sub', $L - $ext, $p)
                       : sprintf('%.2f (%d) exch', $ext, $p);
        $fin[$p - 1] = sprintf '{ /Times-Roman findfont 9 scalefont setfont %s %.2f moveto show }', $x, $y_folio;
    }
}
open $f, '>', "$d/pages.ps" or die;
print $f "/RecueilDebut [\n", map("$_\n", @debut), "] def\n";
print $f "/RecueilFin [\n", map("$_\n", @fin), "] def\n";
print $f <<'FIN';
<< /NeverEmbed [] >> setdistillerparams
% BeginPage est aussi appelée après la dernière page : numéro hors du tableau.
<< /BeginPage { dup //RecueilDebut length lt { //RecueilDebut exch get exec } { pop } ifelse }
   % EndPage reçoit le nombre de pages déjà sorties et une raison ; la
   % raison 2 (fin du travail) ne sort pas de page.
   /EndPage { 2 eq { pop false }
              { dup //RecueilFin length lt { //RecueilFin exch get } { pop {} } ifelse gsave initgraphics exec grestore true } ifelse }
>> setpagedevice
FIN
close $f;

# Signets et infos du document. Chaînes PDF en UTF-16BE (accents, tirets).
sub ps_texte {
    my $o = encode('UTF-16BE', shift);
    return '<FEFF' . uc(unpack 'H*', $o) . '>';
}
open $f, '>', "$d/signets.ps" or die;
printf $f "[ /Title %s /Page %d /OUT pdfmark\n", ps_texte('Sommaire'), 3;
printf $f "[ /Title %s /Page %d /OUT pdfmark\n", ps_texte($_->{titre}), $_->{debut} for @docs;
printf $f "[ /Title %s /Subject %s /Creator (make recueil) /DOCINFO pdfmark\n",
    ps_texte("Documents d'origine"), ps_texte('sh, vi, curses, troff, eqn, grap, pic, tbl');
print $f "[ /PageMode /UseOutlines /DOCVIEW pdfmark\n";
close $f;

my @gs = ($ENV{GS} // 'gs', '-q', '-dNOPAUSE', '-dBATCH', '-dSAFER', '-sDEVICE=pdfwrite',
    '-dPDFSETTINGS=/prepress', '-dEmbedAllFonts=true', '-dSubsetFonts=true',
    "-dDEVICEWIDTHPOINTS=$L", "-dDEVICEHEIGHTPOINTS=$H", '-dFIXEDMEDIA',
    "-sOutputFile=$sortie", "$d/pages.ps", "$d/liminaires.pdf", @entrees, "$d/signets.ps");
system(@gs) == 0 or die "gs a échoué\n";

printf "%s : %d pages\n", $sortie, $total;
printf "  p. %3d  %-6s %3d p., échelle %.2f\n", $_->{debut}, $_->{signet} =~ s/ .*//r, $_->{pages}, $_->{echelle} for @docs;
