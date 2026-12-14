#!/usr/bin/env perl
# Repère, après une composition du livre, les paragraphes dont la dernière
# ligne se retrouve seule en haut de page (ligne veuve), et les paragraphes
# d'une ligne seuls sur la dernière page d'un chapitre ; corrige le source
# -mom en forçant le saut de page une ligne plus tôt (ou deux).
#
# Les marques viennent de md2mom.pl : « PP id D page nl t v » après .PP,
# « PP id F page nl » après le texte. groff coupe les lignes sans tenir
# compte de la suite du paragraphe : en interrompant le paragraphe par .brp
# (la ligne reste justifiée) juste avant le premier mot d'une ligne, les
# lignes qui suivent restent les mêmes et passent à la page suivante.
# Le texte des lignes de bas de page est lu dans le PDF (pdftotext).
#
# usage : outils/veuves.pl corps.mom marques.log livre.pdf
# Modifie corps.mom ; affiche le nombre de corrections.

use strict;
use warnings;
use utf8;

binmode STDOUT, ':encoding(UTF-8)';
binmode STDERR, ':encoding(UTF-8)';
my ($corps, $marques, $pdf) = @ARGV;

# Dernières valeurs de chaque marque (pdfmom compose deux fois).
my (%d, %f, @ordre, $partie1, $haut);
open my $m, '<:encoding(UTF-8)', $marques or die "$marques : $!\n";
while (<$m>) {
    if (/^PP (\S+) D (\d+) (\d+) (\d+) (\d+)/) {
        push @ordre, $1 unless $d{$1};
        $d{$1} = { page => $2, nl => $3, t => $4, v => $5 };
    } elsif (/^PP (\S+) F (\d+) (\d+)/) {
        $f{$1} = { page => $2, nl => $3 };
    } elsif (/^PARTIE1 (\d+) (\d+)/) {
        ($partie1, $haut) = ($1, $2);
    }
}
close $m;
exit print "0\n" unless @ordre;

# Page physique du PDF : la table des matières est insérée avant la partie I.
my $decalage = 0;
for my $p (1 .. 60) {
    my $t = `pdftotext -enc UTF-8 -f $p -l $p '$pdf' - 2>/dev/null`;
    utf8::decode($t);
    if ($t =~ /^\s*Partie I \x{2014}/ && $t !~ /\.\s*\.\s*\./) { $decalage = $p - ($partie1 // $p); last }
}
sub physique { my $p = shift; $p >= ($partie1 // 1e9) ? $p + $decalage : $p }

# Lignes de texte d'une page, sans le numéro de page.
sub lignes {
    my $p = physique(shift);
    my $t = `pdftotext -enc UTF-8 -f $p -l $p '$pdf' -`;
    utf8::decode($t);
    return grep { /\S/ && !/^\s*-\s*[ivxlc\d]+\s*-\s*$/ } split /\n/, $t;
}

# Le source : le texte de chaque paragraphe, entre ses deux marques.
open my $c, '<:encoding(UTF-8)', $corps or die "$corps : $!\n";
my @src = <$c>;
close $c;
my (%ligne_d, %ligne_f);
for my $n (0 .. $#src) {
    $ligne_d{$1} = $n if $src[$n] =~ /^\.tm1 "PP (\S+) D /;
    $ligne_f{$1} = $n if $src[$n] =~ /^\.tm1 "PP (\S+) F /;
}

# $haut : ligne de base de la première ligne d'une page (#T_MARGIN). Une
# marque de fin plus haute n'a rien sous elle : le paragraphe a fini en
# bas de la page précédente.
my $v = $d{$ordre[0]}{v};
for (values %f) { if ($_->{nl} < $haut) { $_->{page}--; $_->{nl} = 1e12 } }
my %corrections;    # id => nombre de lignes à faire passer à la page suivante
for my $i (0 .. $#ordre) {
    my $id = $ordre[$i];
    my ($a, $z) = ($d{$id}, $f{$id});
    next unless $a && $z && $z->{nl} >= $haut && $z->{nl} < $haut + $v / 2;
    if ($z->{page} > $a->{page}) {
        $corrections{$id} = 1;                     # dernière ligne seule
    } elsif ($i > 0 && (my @l = lignes($z->{page})) == 1) {
        my $avant = $ordre[$i - 1];               # paragraphe d'une ligne seul
        $corrections{$avant} = 2 if $f{$avant} && $f{$avant}{page} == $z->{page} - 1;
    }
}

# Une phrase d'annonce (« … : ») suivie d'un bloc de code ne reste pas seule
# en bas de page : si la dernière ligne de la page est la fin d'un tel
# paragraphe, ses deux dernières lignes passent à la page suivante, avec le
# code. (md2mom garde déjà ensemble le code et une annonce courte ; reste
# la fin d'un paragraphe long.)
my (%cache, %force);
for my $id (@ordre) {
    my ($a, $z, $k) = ($d{$id}, $f{$id}, $ligne_f{$id});
    next if $corrections{$id} || !$a || !$z || !defined $k || $z->{nl} == 1e12;
    my ($fin) = grep { $src[$_] !~ /^[.']/ } reverse $ligne_d{$id} .. $k - 1;
    next unless defined $fin && $src[$fin] =~ /:\s*$/;
    my $j = $k + 1;
    $j++ while $j < $#src && $src[$j] =~ /^\.(?!QUOTE|TS|PP|HEADING|START|NEWPAGE)/;
    next unless $src[$j] =~ /^\.(?:QUOTE|TS)/;
    my @l = @{ $cache{$z->{page}} //= [lignes($z->{page})] };
    next unless @l > 2;
    my $bout = substr(normalise($src[$fin] =~ s/\\(?:[fs]\[[^\]]*\]|s[-+]?\d+|f.|\*\[[^\]]*\]|[&:%~]|\(..|\[[^\]]*\])//gr), -8);
    next unless substr(normalise($l[-1]), -8) eq $bout;
    $corrections{$id} = 2;
    $force{$id} = 1;
}


# Texte sans échappements ni blancs, avec la position de chaque caractère.
sub normalise {
    my ($t) = @_;
    $t =~ s/[\x{2019}\x{2018}]/'/g;
    $t =~ s/\s+//g;
    return $t;
}

my $faites = 0;
for my $id (sort { $ligne_d{$b} <=> $ligne_d{$a} } grep { defined $ligne_d{$_} } keys %corrections) {
    my $n = $corrections{$id};
    my $page = $f{$id}{page} > $d{$id}{page} ? $f{$id}{page} - 1 : $f{$id}{page};
    my $debut = $ligne_d{$id};
    # Trop peu de lignes sur la page : le paragraphe entier passe à la suivante.
    if ($d{$id}{page} == $page && int($d{$id}{t} / $d{$id}{v}) <= $n + 1) {
        splice @src, $debut - 2, 0, ".NEWPAGE\n";
        $faites++;
        next;
    }
    my @l = lignes($page);
    my $fait = 0;
    while (!$fait && $n <= 3 && $n < @l) {
        my $cible = normalise($l[-$n]);
        $cible = substr($cible, 0, 24);
        # Les lignes de texte du paragraphe et leur version normalisée.
        my (@pos, $norm);
        for my $k ($debut + 1 .. $#src) {
            last if $src[$k] =~ /^\.tm1 "PP \Q$id\E F /;
            next if $src[$k] =~ /^[.']/;
            my $t = $src[$k];
            my $i = 0;
            while ($i < length $t) {
                my $reste = substr($t, $i);
                if ($reste =~ /^\\(?:[fs]\[[^\]]*\]|s[-+]?\d+|f.|\*\[[^\]]*\]|[&:%]|\(..|\[[^\]]*\])/) {
                    $i += length $&;
                    next;
                }
                my $ch = substr($t, $i, 1);
                $ch = "'" if $ch =~ /[\x{2019}\x{2018}]/;
                unless ($ch =~ /\s/) { $norm .= $ch; push @pos, [$k, $i] }
                $i++;
            }
        }
        my @trouves;
        my $o = -1;
        while (defined $norm && ($o = index($norm, $cible, $o + 1)) >= 0) { push @trouves, $o }
        if (@trouves == 1) {
            my ($k, $i) = @{$pos[$trouves[0]]};
            my $premiere = !grep { $src[$_] !~ /^[.']/ } $debut + 1 .. $k - 1;
            if ($i == 0 && $premiere) {
                # C'est la première ligne : tout le paragraphe passe.
                splice @src, $debut - 2, 0, ".NEWPAGE\n";
                $fait = 1;
            } elsif ($i == 0 || substr($src[$k], $i - 1, 1) =~ /\s/) {
                # Au début d'un mot seulement.
                # Pour une annonce, la coupure est forcée : il reste
                # souvent assez de place pour ses lignes, pas pour le code.
                my $coupe = ".brp\n.ne " . ($force{$id} ? '\\n[.t]u+1v' : ($n + 1) . "v") . "\n";
                if ($i == 0) {
                    splice @src, $k, 0, $coupe;
                } else {
                    my $t = $src[$k];
                    $src[$k] = substr($t, 0, $i) =~ s/\s+$//r . "\n" . $coupe . substr($t, $i);
                }
                $fait = 1;
            }
        }
        if ($fait) { $faites++; last }
        # Ligne introuvable ou commencée au milieu d'un mot : une de plus.
        $n++;
    }
    warn "veuves.pl : $id, page $page : non corrigé\n" unless $fait;
}

open $c, '>:encoding(UTF-8)', $corps or die "$corps : $!\n";
print $c @src;
close $c;
print "$faites\n";
