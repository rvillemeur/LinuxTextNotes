#!/usr/bin/env perl
# Compose la quatrième de couverture à partir de quatrieme-de-couverture.md,
# dans les couleurs Tokyo Night de la couverture (couverture.groff). La
# première ligne en italique donne le titre et le sous-titre ; les
# paragraphes suivants forment le texte, le dernier (le public visé) est mis
# en couleur. Sortie : source groff brute, à composer avec preconv et
# -F polices (DejaVu Sans Mono en CR/CB).
#
# usage : outils/quatrieme.pl quatrieme-de-couverture.md > quatrieme.groff

use strict;
use warnings;
use utf8;

binmode STDOUT, ':encoding(UTF-8)';
my $md = do { local $/; my $f = shift // '-'; open my $in, '<:encoding(UTF-8)', $f or die "$f : $!\n"; <$in> };

my @paras = grep { /\S/ && !/^#/ } split /\n\s*\n/, $md;
my $tete = shift @paras;
$tete =~ s/^\*|\*\s*$//g;
my ($titre, $sous_titre) = split /\.\s+/, $tete, 2;

sub g {    # échappements groff et morceaux de code en couleur
    my ($t) = @_;
    $t =~ s/\s*\n\s*/ /g;
    $t =~ s/\\/\\e/g;
    $t =~ s/'/\\[aq]/g if 0;
    $t =~ s/`([^`]+)`/\\m[ambre]$1\\m[]/g;
    $t =~ s/\*([^*]+)\*/$1/g;
    $t =~ s/^(?=[.'])/\\&/;
    return $t;
}

my $public = pop @paras;

print <<'FIN';
.\" Quatrième de couverture, produite par outils/quatrieme.pl : ne pas modifier.
.pl 29.7c
.po 0
.ll 21c
.defcolor fond rgb #1a1b26
.defcolor ambre rgb #7aa2f7
.defcolor gris rgb #565f89
.defcolor blanc rgb #c0caf5
.defcolor violet rgb #bb9af7
.defcolor sous rgb #9aa5ce
.nf
.sp |0
\v'-2c'\M[fond]\D'P 21c 0 0 32c -21c 0'\M[]
.sp |3.5c
.ft CB
.ps 16
.vs 24p
.gcolor blanc
FIN
printf "\\h'2.5c'%s\n", g($titre);
print ".sp 0.4c\n.ft CR\n.ps 11\n.gcolor sous\n";
printf "\\h'2.5c'%s\n", g($sous_titre =~ s/\.$//r) if defined $sous_titre;
print <<'FIN';
.sp 0.5c
\h'2.5c'\m[violet]\D'l 3c 0'\m[]
.sp 1c
.po 2.5c
.ll 16c
.fi
.ad l
.hy 0
.ft CR
.ps 10.5
.vs 16.5p
.gcolor blanc
FIN
for my $p (@paras) {
    print g($p), "\n.sp 0.6c\n";
}
print ".gcolor ambre\n", g($public), "\n.br\n";
print <<'FIN';
.nf
.po 0
.ll 21c
.sp |25.5c
.ps 13
.gcolor gris
\h'2.5c'$ \M[violet]\D'P 0.28c 0 0 -0.45c -0.28c 0'\M[]
FIN
