#!/usr/bin/env perl
# Compose l'index du livre à partir des marques que md2mom.pl --index fait
# écrire à groff sur la sortie d'erreur : une ligne « IX<tab>entrée<tab>page »
# par occurrence. Lit ces lignes (les autres sont ignorées) et écrit la
# source -mom de l'index, sur deux colonnes : entrées triées sans tenir
# compte des accents ni de la casse, regroupées par lettre, pages
# consécutives réunies en intervalles.
#
# usage : outils/index.pl journal-groff > index.mom

use strict;
use warnings;
use utf8;
use Unicode::Normalize qw(NFD);

binmode STDOUT, ':encoding(UTF-8)';

my (%pages, %principal);
while (my $l = <>) {
    utf8::decode($l);
    chomp $l;
    next unless $l =~ /^IX\t([^\t]+)\t(\d+)(\tP)?$/;
    my ($e, $p, $p_principal) = ($1, $2, $3);
    # preconv a changé les lettres accentuées en \[uXXXX] : on les rétablit.
    $e =~ s/\\\[u([0-9A-F]{4,5})\]/chr hex $1/ge;
    $pages{$e}{$p}++;    # nombre de paragraphes de la page qui le citent
    $principal{$e}{$p} = 1 if $p_principal;
}

# Un terme cité sur plus de $SEUIL pages ne garde que ses passages
# principaux : les pages où il est dans un titre ou en gras, celles où trois
# paragraphes au moins le citent, et celles où il revient au moins trois
# pages de suite (un passage qui le développe). S'il en reste moins de
# $MINIMUM, les pages qui le citent le plus complètent la liste : sans cela,
# un terme partout présent mais jamais en titre (UTF-8, JSON) n'aurait plus
# qu'une page, ou aucune.
my $SEUIL = 12;
my $MINIMUM = 6;
for my $e (keys %pages) {
    my @p = sort { $a <=> $b } keys %{$pages{$e}};
    next if @p <= $SEUIL;
    my %garde = map { $_ => 1 }
                grep { $principal{$e}{$_} || $pages{$e}{$_} >= 3 } @p;
    for my $i (0 .. $#p - 2) {
        $garde{$p[$i + $_]} = 1 for $p[$i + 2] == $p[$i] + 2 ? (0 .. 2) : ();
    }
    for my $p (sort { $pages{$e}{$b} <=> $pages{$e}{$a} || $a <=> $b } @p) {
        last if keys %garde >= $MINIMUM;
        $garde{$p} = 1;
    }
    $pages{$e} = \%garde;
}

# Clé de tri : sans accents graves de code, tiret initial, diacritiques ni
# casse ; « -mom » se range à M, « `awk` » à A.
sub cle {
    my ($e) = @_;
    $e =~ s/`//g;
    $e =~ s/^-//;
    $e = NFD($e);
    $e =~ s/\pM//g;
    return lc $e;
}

# 3 4 5 9 → « 3-5, 9 », avec un tiret demi-cadratin.
sub intervalles {
    my @p = sort { $a <=> $b } @_;
    my @r;
    while (@p) {
        my $debut = my $fin = shift @p;
        $fin = shift @p while @p && $p[0] == $fin + 1;
        push @r, $debut == $fin ? $debut : "$debut\\[en]$fin";
    }
    return join ', ', @r;
}

# Le nom d'une commande en chasse fixe, à la taille du code.
sub nom {
    my ($e) = @_;
    $e =~ s/`([^`]+)`/\\f[CR]\\s[-1]$1\\s[+1]\\f[R]/g;
    return $e;
}

print <<'FIN';
.COLLATE
.COLUMNS 2 1c
.NO_TOC_ENTRY
.START
.HEADING 1 "Index"
.PT_SIZE 9
.AUTOLEAD 2
.QUAD LEFT
.HY OFF
.PARA_SPACE 0
.in 1m
FIN

my $lettre = '';
for my $e (sort { cle($a) cmp cle($b) or $a cmp $b } keys %pages) {
    my $initiale = uc substr(cle($e), 0, 1);
    if ($initiale ne $lettre) {
        print ".sp 0.6v\n" if $lettre ne '';
        print ".ne 3v\n.ti -1m\n\\f[B]$initiale\\f[R]\n.br\n";
        $lettre = $initiale;
    }
    printf ".ti -1m\n%s, %s\n.br\n", nom($e), intervalles(keys %{$pages{$e}});
}
