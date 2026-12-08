#!/usr/bin/env perl
# Compose la bibliographie du livre à partir de la base bibliographie.ref,
# au format de refer (%A auteur, %Q auteur collectif, %T titre, %J revue,
# %V volume, %N numéro, %P pages, %R rapport, %I éditeur, %C ville,
# %D date, %O mention libre, %u adresse web). La mise en forme suit l'usage
# français : premier auteur « Nom, Prénom », titres d'ouvrages en italique,
# titres d'articles entre guillemets, « Ville : Éditeur, année ».
#
# usage : outils/bibliographie.pl bibliographie.ref > bibliographie.mom

use strict;
use warnings;
use utf8;
use Unicode::Normalize qw(NFD);

binmode STDOUT, ':encoding(UTF-8)';
local $/ = '';    # une fiche par paragraphe
my @fiches;
while (my $bloc = <>) {
    utf8::decode($bloc);
    my %f;
    for (split /\n/, $bloc) {
        next unless /^%(\w) (.*)/;
        push @{$f{$1}}, $2;
    }
    push @fiches, \%f if $f{T};
}

sub champ { my ($f, $c) = @_; return $f->{$c} ? $f->{$c}[0] : undef }

sub nom_prenom {    # « Brian W. Kernighan » → « Kernighan, Brian W. »
    my ($n) = @_;
    return $n =~ /^(.*\S)\s+(\S+)$/ ? "$2, $1" : $n;
}

sub auteurs {
    my ($f) = @_;
    return champ($f, 'Q') if $f->{Q};
    my @a = @{$f->{A} || []};
    return undef unless @a;
    $a[0] = nom_prenom($a[0]);
    return $a[0] if @a == 1;
    return join(', ', @a[0 .. $#a - 1]) . ' et ' . $a[-1];
}

sub cle {
    my ($f) = @_;
    my $k = $f->{Q} ? champ($f, 'Q') : $f->{A} ? nom_prenom($f->{A}[0]) : champ($f, 'T');
    $k = NFD($k);
    $k =~ s/\pM//g;
    return lc($k) . ' ' . (champ($f, 'D') // '');
}

# Échappements groff : antislash, apostrophe en début de ligne, et points de
# coupure après les barres obliques des adresses.
sub g { my ($t) = @_; $t =~ s/\\/\\e/g; return $t }
sub url { my ($u) = @_; $u = g($u); $u =~ s{(?<!/)/(?=[^/])}{/\\:}g; return "\\f[CR]\\s[-2]$u\\s[+2]\\f[R]" }
sub ital { return '\f[I]' . g($_[0]) . '\f[R]' }

sub fiche {
    my ($f) = @_;
    my @morceaux;
    my $a = auteurs($f);
    push @morceaux, g($a) if defined $a;
    my $t = champ($f, 'T');
    my ($ville, $editeur, $date) = map { champ($f, $_) } qw(C I D);
    my $lieu = join ', ', grep { defined }
        (defined $ville && defined $editeur ? g($ville) . '\~: ' . g($editeur) : defined $editeur ? g($editeur) : undef),
        $date;
    if ($f->{J}) {                                   # article de revue
        my @r = (ital(champ($f, 'J')));
        push @r, 'vol.\~' . champ($f, 'V') if $f->{V};
        push @r, 'n\[u00BA]\~' . champ($f, 'N') if $f->{N};
        push @r, $date if defined $date;
        push @r, 'p.\~' . (champ($f, 'P') =~ s/-/\\[en]/r) if $f->{P};
        push @morceaux, '\[Fo]\~' . g($t) . '\~\[Fc]', join(', ', @r);
    } elsif ($f->{R} || $f->{I}) {                   # livre ou rapport
        push @morceaux, ital($t);
        push @morceaux, g(champ($f, 'R')) if $f->{R};
        push @morceaux, g(champ($f, 'O')) =~ s/\.$//r if $f->{O};
        push @morceaux, $lieu if $lieu ne '';
    } else {                                         # document en ligne
        push @morceaux, '\[Fo]\~' . g($t) . '\~\[Fc]';
        push @morceaux, g(champ($f, 'O')) =~ s/\.$//r if $f->{O};
        push @morceaux, $date if defined $date;
    }
    push @morceaux, 'En ligne\~: ' . url(champ($f, 'u')) if $f->{u};
    my $texte = join('. ', @morceaux) . '.';
    $texte =~ s/([.?!])\./$1/g;
    $texte =~ s/^(?=[.'])/\\&/;
    return $texte;
}

print <<'FIN';
.NEWPAGE
.HEADING 1 "Bibliographie"
.PT_SIZE 10
.AUTOLEAD 3
.QUAD LEFT
.HY OFF
.in 2m
FIN
for my $f (sort { cle($a) cmp cle($b) } @fiches) {
    print ".sp 0.35v\n.ti -2m\n", fiche($f), "\n.br\n";
}
print ".in 0\n.PT_SIZE 10.5\n.AUTOLEAD 3\n.HY\n.QUAD JUSTIFY\n";
