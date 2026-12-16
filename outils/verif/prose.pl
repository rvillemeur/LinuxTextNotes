#!/usr/bin/env perl
# Extrait la prose imprimée d'un brouillon Markdown, pour les vérifications
# (outils/verif/). Chaque ligne garde son numéro : ce qui ne s'imprime pas
# (bannière de brouillon, notes de production, blocs de code, lignes de
# séparation des tableaux) devient une ligne vide, si bien qu'un défaut
# signalé à la ligne N du texte extrait est à la ligne N du Markdown.
#
# Le balisage Markdown est retiré (titres, listes, citations, gras,
# italique, liens) ; le code en ligne est gardé s'il ressemble à un mot
# (`grep`), remplacé par « X » sinon (`2>&1`), pour ne pas égarer le
# correcteur grammatical.
#
# Avec -b, le code en ligne (`…`) et l'italique (*…*) sont gardés tels
# quels : regles.pl s'en sert pour distinguer un titre cité d'un mot.
#
# Usage : prose.pl [-b] fichier.md > fichier.txt
use strict;
use warnings;
use utf8;
use open qw(:std :encoding(UTF-8));

my $balises = @ARGV && $ARGV[0] eq '-b' ? shift : 0;

my ($code, $banniere, $note) = (0, 0, 0);
while (my $s = <>) {
    chomp $s;
    # Mêmes règles que md2mom.pl pour ce qui ne s'imprime pas.
    if (!$code && $s =~ /^> Brouillon/) { $banniere = 1 }
    if ($banniere) { $banniere = 0 if $s eq ''; print "\n"; next }
    if (!$code && $s =~ /^(?:## Note de production|> \*\*Note de production)/) { $note = 1 }
    if ($note) { $note = 0 if $s =~ /^---/; print "\n"; next }
    if ($s =~ /^\s*(?:>\s*)?```/) { $code = !$code; print "\n"; next }
    if ($code) { print "\n"; next }

    $s =~ s/^\s*(?:>\s*)+//;                     # citations, notes
    # Avec -b, un titre, un élément de liste ou une rangée de tableau
    # commence par « § » : regles.pl n'en fait pas la suite du paragraphe.
    my $seul = $s =~ /^(?:#+\s|\s*(?:[-*+]|\d+\.)\s|\s*\|)/ && $balises;
    $s =~ s/^#+\s+//;                            # titres
    $s =~ s/^\s*(?:[-*+]|\d+\.)\s+//;            # listes
    if ($s =~ /^\s*\|/) {                        # tableaux
        if ($s =~ /^\s*\|[\s:|-]+\|?\s*$/) { print "\n"; next }
        $s =~ s/^\s*\|\s*|\s*\|\s*$//g;
        $s =~ s/\s*\|\s*/ ; /g;
    }
    $s =~ s/!\[[^\]]*\]\([^)]*\)//g;             # images
    $s =~ s/\[([^\]]*)\]\([^)]*\)/$1/g;          # liens
    $s =~ s/<https?:[^>]*>/X/g;                  # adresses
    $s =~ s{`([^`]*)`}{ my $c = $1; $c =~ m{^[\w./-]+$} ? $c : "X" }ge unless $balises;
    $s =~ s/\*\*|__//g;                          # gras
    $s =~ s/(?<![\w*])\*(?!\s)([^*]+?)(?<!\s)\*(?![\w*])/$1/g unless $balises;   # italique
    $s =~ s/(?<!\w)_([^_]+)_(?!\w)/$1/g unless $balises;
    $s =~ s/\\([\\`*_{}\[\]()#+.!|-])/$1/g;      # échappements
    $s =~ s/^-{3,}$//;                           # filets
    $s = "§ $s" if $seul && $s ne '';
    print "$s\n";
}
