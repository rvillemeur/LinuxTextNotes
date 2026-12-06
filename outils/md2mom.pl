#!/usr/bin/env perl
# Convertit un brouillon Markdown du livre en source groff -mom.
#
# Cet outil sert à *mesurer*, pas à composer. Il existe parce que les
# chapitres sont rédigés en Markdown et que la question « combien de pages ? »
# n'a de réponse qu'après une compilation réelle. Il produit donc un .mom
# grossier mais compilable, dont le seul but est de faire tomber les pages au
# bon endroit.
#
# Ce qu'il ne fait pas, et qui reste pour la conversion définitive : les
# tableaux en vrai tbl, les illustrations, la table des matières, les macros
# maison de style.mom, et les liens PDF. Les tableaux sortent en lignes
# simples, les figures sont absentes, et le résultat est donc un plancher : la
# version composée sera un peu plus longue.
#
# Il écarte ce qui ne sera pas imprimé : la bannière « Brouillon de
# rédaction » en tête de fichier et les notes de production en fin de
# chapitre.
#
# Usage :
#     outils/md2mom.pl chapitres/01-bash/chapitre-01-shell-session.md [sortie.mom]
#
# Sans fichier de sortie, le .mom part sur la sortie standard. La cible
# `pages` du Makefile compte les pages de tout le livre avec cet outil.

use strict;
use warnings;
use utf8;
use feature 'unicode_strings';

# Géométrie de CLAUDE.md : A4, marges 30 mm haut/bas et 25 mm gauche/droite,
# corps 11 pt, interligne 15 pt (11 + AUTOLEAD 4).
my $ENTETE = <<'FIN';
.PAPER A4
.PAGE 21c 29.7c 3c 3c 2.5c 2.5c
.FAMILY T
.PT_SIZE 11
.AUTOLEAD 4
.PRINTSTYLE TYPESET
.START
FIN

my ($CORPS, $PLOMB)      = (11, 4);   # taille et interligne du texte courant
my ($CODE, $PLOMB_CODE)  = (9, 2);    # taille et interligne des blocs de code
my $TABLEAU              = 10;        # taille des rangées de tableau

# Rend les marques Markdown de niveau caractère en escapes groff.
sub enligne {
    my ($t) = @_;
    $t =~ s/\\/\\e/g;
    $t =~ s/`([^`]*)`/\\f[CR]$1\\f[P]/g;
    $t =~ s/\*\*([^*]+)\*\*/\\f[B]$1\\f[P]/g;
    $t =~ s/(?<!\*)\*([^*]+)\*(?!\*)/\\f[I]$1\\f[P]/g;
    return $t;
}

# Empêche groff de lire une ligne de texte comme une requête.
sub protege {
    my ($ligne) = @_;
    return $ligne =~ /^[.']/ ? "\\&$ligne" : $ligne;
}

sub convertit {
    my ($md) = @_;
    my @lignes = split /\r\n|[\n\r\x0b\x0c\x1c-\x1e\x85\x{2028}\x{2029}]/, $md, -1;
    # Comme splitlines : une fin de ligne finale ne crée pas de ligne vide.
    pop @lignes if @lignes && $lignes[-1] eq q{};
    my (@sortie, @para);
    my ($dans_code, $banniere, $note, $citation) = (0, 0, 0, 0);

    my $vide_para = sub {
        if (@para) {
            push @sortie, '.PP', join(' ', @para);
            @para = ();
        }
    };
    my $ferme_citation = sub {
        if ($citation) {
            push @sortie, '.BLOCKQUOTE OFF';
            $citation = 0;
        }
    };

    LIGNE: for my $ligne (@lignes) {
        (my $s = $ligne) =~ s/^[\s\x1c-\x1f]+|[\s\x1c-\x1f]+$//g;

        if ($s =~ /^```/) {
            $dans_code = !$dans_code;
            if ($dans_code) {
                $vide_para->();
                $ferme_citation->();
                push @sortie, '.QUOTE', '.CODE',
                              ".PT_SIZE $CODE", ".AUTOLEAD $PLOMB_CODE";
            } else {
                push @sortie, ".PT_SIZE $CORPS", ".AUTOLEAD $PLOMB",
                              '.CODE OFF', '.QUOTE OFF';
            }
            next;
        }

        # La bannière de brouillon et les notes de production ne s'impriment
        # pas : elles s'adressent au rédacteur, non au lecteur.
        $banniere = 1 if !$dans_code && $s =~ /^> Brouillon/;
        if ($banniere) {
            $banniere = 0 if $s eq '';
            next;
        }
        $note = 1 if !$dans_code && $s =~ /^(?:## Note de production|> \*\*Note de production)/;
        if ($note) {
            $note = 0 if $s =~ /^---/;
            next;
        }

        if ($dans_code) {
            if ($s eq '') {
                push @sortie, '.SP 0.5v';
            } else {
                (my $code = $ligne) =~ s/\\/\\e/g;
                push @sortie, "\\&$code";
            }
            next;
        }

        if ($s eq '') {
            $vide_para->();
            $ferme_citation->();
            next;
        }

        if ($s =~ /^> (.*)/s) {
            $vide_para->();
            if (!$citation) {
                push @sortie, '.BLOCKQUOTE';
                $citation = 1;
            }
            push @sortie, protege(enligne($1));
            next;
        }

        $ferme_citation->();

        if ($s =~ /^(#{1,3}) (.*)/s) {
            my $niveau = length $1;
            $vide_para->();
            (my $titre = enligne($2)) =~ tr/"/'/;
            my $nomme = $niveau == 1 ? ' NAMED ch' : '';
            push @sortie, qq{.HEADING $niveau$nomme "$titre"};
        } elsif ($s =~ /^---/) {
            $vide_para->();
        } elsif ($s =~ /^\|/) {
            # Faute de tbl, une rangée devient une ligne non justifiée.
            next LIGNE if $s =~ /^[|\-: ]+$/;
            $vide_para->();
            (my $rangee = $s) =~ s/^\|+|\|+$//g;
            $rangee =~ s/\|/   /g;
            push @sortie, '.QUOTE', ".PT_SIZE $TABLEAU",
                          protege(enligne($rangee)),
                          ".PT_SIZE $CORPS", '.QUOTE OFF';
        } elsif ($s =~ /^[-*] (.*)/s) {
            $vide_para->();
            push @sortie, '.PP', '\[bu]\~' . enligne($1);
        } elsif ($s =~ /^\d+[.)] /) {
            $vide_para->();
            push @sortie, '.PP', enligne($s);
        } else {
            push @para, protege(enligne($s));
        }
    }

    $vide_para->();
    $ferme_citation->();
    return $ENTETE . join("\n", @sortie) . "\n";
}

binmode STDERR, q{:encoding(UTF-8)};
if (@ARGV < 1 || @ARGV > 2) {
    print STDERR "usage : $0 entrée.md [sortie.mom]\n";
    exit 1;
}
my ($entree, $sortie) = @ARGV;

open my $in, '<:encoding(UTF-8)', $entree or die "$0 : $entree : $!\n";
my $md = do { local $/; <$in> };
close $in;

my $mom = convertit($md);
if (defined $sortie) {
    open my $out, '>:encoding(UTF-8)', $sortie or die "$0 : $sortie : $!\n";
    print $out $mom;
    close $out or die "$0 : $sortie : $!\n";
} else {
    binmode STDOUT, ':encoding(UTF-8)';
    print $mom;
}
