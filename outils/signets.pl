#!/usr/bin/perl
# Retouche les signets d'un PDF produit par gropdf, sur place.
#
#   outils/signets.pl livre.pdf
#
# 1. Les titres des signets passent en codage PDFDoc (antislashs compris) : gropdf écrit les
#    octets latin-1 tels quels, et md2mom remplace œ, le tiret cadratin et
#    les points de suspension, absents du latin-1, par ¤, ¦ et ¯, et les
#    crochets (que gropdf espace) par ¶ et ¬.
# 2. Le signet « Table des matières », que gropdf range en dernier (la
#    table est composée à la fin, puis placée avant la partie I), est
#    déplacé à la place de ses pages : avant la première partie.
# 3. Étiquettes de page (/PageLabels) : le lecteur PDF affiche le numéro
#    imprimé (vii, 7) et non le rang dans le fichier. Les folios sont lus
#    par pdftotext : chiffres romains à partir de l'avant-propos, arabes à
#    partir de la partie I ; les deux premières pages (titre, mentions
#    légales), sans folio, sont étiquetées « Titre » et « Mentions ».
# 4. Exigences de l'imprimeur (contrôle de Lulu, 16/12/2026) : la
#    déclaration de groupe de transparence que gropdf pose sur chaque page
#    est retirée (le livre n'a aucune transparence) ; dans les flots de
#    contenu, un trait plus fin que $TRAIT_MIN points (pointes de flèche
#    et pointillés de pic : 0,07 à 0,1 pt) est épaissi, et un texte plus
#    petit que $CORPS_MIN points (figures réduites) est grossi.
#
# Les objets changent de longueur : la table xref est récrite.
use strict;
use warnings;

use Compress::Zlib qw(compress uncompress);

my $TRAIT_MIN = 0.25;
my $CORPS_MIN = 5.5;
my $fichier = shift or die "usage : $0 livre.pdf\n";
open my $f, '<:raw', $fichier or die "$fichier : $!\n";
my $pdf = do { local $/; <$f> };
close $f;

# Les objets, découpés aux positions données par la table xref.
my ($xref) = $pdf =~ /startxref\s+(\d+)\s+%%EOF\s*$/ or die "startxref introuvable\n";
my $table = substr $pdf, $xref;
$table =~ /^xref\s+0 (\d+)\s+(.*?)trailer(.*)$/s or die "table xref illisible\n";
my ($n, $lignes, $trailer) = ($1, $2, $3);
my (%pos, @brut);
my $i = 0;
for my $l (split /\n/, $lignes) {
    my ($p, undef, $t) = split ' ', $l;
    $brut[$i] = "$l\n";
    $pos{$i} = $p + 0 if $t eq 'n';
    $i++;
}
my @ordre = sort { $pos{$a} <=> $pos{$b} } keys %pos;
my $tete = substr $pdf, 0, $pos{$ordre[0]};
my %obj;
for my $k (0 .. $#ordre) {
    my $fin = $k < $#ordre ? $pos{$ordre[$k + 1]} : $xref;
    $obj{$ordre[$k]} = substr $pdf, $pos{$ordre[$k]}, $fin - $pos{$ordre[$k]};
}

# Un objet sans flot : ses entrées se lisent et se changent par motif.
sub valeur { my ($o, $cle) = @_; $obj{$o} =~ m{/$cle (\d+) 0 R} ? $1 : undef }
sub pose {
    my ($o, $cle, $v) = @_;
    if (!defined $v) { $obj{$o} =~ s{/$cle \d+ 0 R\s*}{} }
    elsif (!($obj{$o} =~ s{/$cle \d+ 0 R}{/$cle $v 0 R})) {
        $obj{$o} =~ s{<<}{<< /$cle $v 0 R\n};
    }
}

# Transparence, traits fins, petits corps (voir 4. en tête).
for my $o (keys %obj) {
    $obj{$o} =~ s{/Group\s*<<\s*/CS\s*/DeviceRGB\s*/S\s*/Transparency\s*>>\s*}{}s
        if $obj{$o} =~ m{/Type\s*/Page\b};
    next unless $obj{$o} =~ m{^(\d+ 0 obj\s*<<\s*/Filter /FlateDecode\s*/Length )(\d+)(\s*>>\s*stream\n)}s;
    my ($avant, $long, $apres) = ($1, $2, $3);
    my $debut = length($avant) + length($long) + length($apres);
    my $flot = uncompress(substr $obj{$o}, $debut, $long);
    next unless defined $flot && $flot =~ /\b(?:Tf|w)\b/ && $flot =~ /\bBT\b|\bS\b/;
    my $neuf = $flot;
    $neuf =~ s{(?<![\w.])(\d*\.?\d+) w\b}{$1 < $TRAIT_MIN ? "$TRAIT_MIN w" : "$1 w"}ge;
    $neuf =~ s{(/\w+) (\d*\.?\d+) Tf\b}{$2 < $CORPS_MIN ? "$1 $CORPS_MIN Tf" : "$1 $2 Tf"}ge;
    next if $neuf eq $flot;
    my $z = compress($neuf);
    $obj{$o} = $avant . length($z) . $apres . $z . substr($obj{$o}, $debut + $long);
}

my ($catalogue) = grep { $obj{$_} =~ m{/Type\s*/Catalog} } keys %obj;

# Premier folio romain et premier folio arabe, et leur page dans le fichier.
{
    my ($romain, $arabe);
    my %r = (i => 1, v => 5, x => 10, l => 50, c => 100);
    for my $p (1 .. 40) {
        my $t = `pdftotext -f $p -l $p '$fichier' - 2>/dev/null`;
        last if $? || $t eq '';
        my ($folio) = $t =~ /^\s*-\s*([0-9ivxlc]+)\s*-\s*$/m or next;
        if ($folio =~ /^\d+$/) { $arabe = $p - $folio; last }
        next if defined $romain;
        my ($v, $prec) = (0, 0);
        for (reverse split //, $folio) { my $c = $r{$_}; $v += $c < $prec ? -$c : $c; $prec = $c if $c > $prec }
        $romain = $p - $v;
    }
    if (defined $romain && defined $arabe && $romain >= 0 && $arabe > $romain) {
        my @nums;
        push @nums, '0 << /P (Titre) >>' if $romain > 0;
        push @nums, '1 << /P (Mentions) >>' if $romain > 1;
        push @nums, "$romain << /S /r >>", "$arabe << /S /D >>";
        $obj{$catalogue} =~ s{/PageLabels\s*<<.*?>>\s*\]\s*>>}{}s;
        $obj{$catalogue} =~ s{<<}{<< /PageLabels << /Nums [ @nums ] >>\n};
    }
}

my $racine = valeur($catalogue, 'Outlines');
if (!defined $racine) { ecrit(); exit 0 }

# Un antislash qui n'ouvre pas un échappement PDF est doublé (gropdf le
# laisse seul : « \\D » se lirait « D »).
sub titre {
    my ($t) = @_;
    $t =~ tr/\xA4\xA6\xAF\xB6\xAC/\x9C\x84\x83[]/;
    $t =~ s/\\(.)/my $c = $1; $c =~ m{[nrtbf()\\0-7]} ? "\\$c" : "\\\\$c"/ge;
    return $t;
}

for my $o (keys %obj) {
    next if $obj{$o} =~ /stream/;
    $obj{$o} =~ s{(/Title \()(.*?)(\)\s*\n)}{$1 . titre($2) . $3}e;
}

my @premier;
for (my $s = valeur($racine, 'First'); defined $s; $s = valeur($s, 'Next')) {
    my ($t) = $obj{$s} =~ m{/Title \((.*?)\)\s*\n};
    push @premier, [$s, $t // ''];
}
my ($tdm) = grep { $_->[1] eq "Table des mati\xE8res" } @premier;
my ($partie) = grep { $_->[1] =~ /^Partie / } @premier;
if ($tdm && $partie && $tdm->[0] != (valeur($partie->[0], 'Prev') // 0)) {
    my ($t, $p) = ($tdm->[0], $partie->[0]);
    # Retrait de la liste…
    my ($avant, $apres) = (valeur($t, 'Prev'), valeur($t, 'Next'));
    if (defined $avant) { pose($avant, 'Next', $apres) } else { pose($racine, 'First', $apres) }
    if (defined $apres) { pose($apres, 'Prev', $avant) } else { pose($racine, 'Last', $avant) }
    # …puis insertion avant la première partie.
    my $prec = valeur($p, 'Prev');
    pose($t, 'Prev', $prec);
    pose($t, 'Next', $p);
    pose($p, 'Prev', $t);
    if (defined $prec) { pose($prec, 'Next', $t) } else { pose($racine, 'First', $t) }
}

ecrit();

# Réécriture : objets dans l'ordre d'origine, nouvelle table xref.
sub ecrit {
my $sortie = $tete;
my %nouv;
for my $o (@ordre) { $nouv{$o} = length $sortie; $sortie .= $obj{$o} }
my $debut = length $sortie;
$sortie .= "xref\n0 $n\n";
for my $o (0 .. $n - 1) {
    $sortie .= defined $nouv{$o} ? sprintf("%010d 00000 n \n", $nouv{$o})
                                 : $brut[$o];
}
$sortie .= "trailer$trailer";
$sortie =~ s/startxref\s+\d+\s+%%EOF\s*$/startxref\n$debut\n%%EOF\n/;
open $f, '>:raw', $fichier or die "$fichier : $!\n";
print $f $sortie;
close $f;
}
