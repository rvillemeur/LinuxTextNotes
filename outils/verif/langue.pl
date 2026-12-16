#!/usr/bin/env perl
# Relecture grammaticale du livre par LanguageTool (français), hors ligne.
#
# La prose de chaque brouillon est extraite par prose.pl, mise bout à bout
# dans un seul fichier (une seule machine Java à lancer), puis chaque
# remarque de LanguageTool est ramenée à son fichier et à sa ligne.
#
# Le correcteur se trompe souvent sur un texte technique (noms de
# commandes pris pour des mots français, code en ligne). Les remarques déjà
# examinées et jugées sans objet sont rangées dans langue-acceptes.txt, une
# par ligne : « RÈGLE<tab>extrait ». Seules les nouvelles font échouer la
# vérification. Les règles de style ou de typographie que md2mom.pl règle
# lui-même (espaces insécables, tirets) sont coupées dans langue-regles.txt.
#
# Usage : langue.pl [--accepter] fichier.md...
#   --accepter : ajoute toutes les remarques actuelles à langue-acceptes.txt
#                (à n'utiliser qu'après les avoir relues).
use strict;
use warnings;
use utf8;
use open qw(:std :encoding(UTF-8));
use File::Basename qw(dirname);
use File::Temp qw(tempfile);

my $dir = dirname($0);
my $accepter = @ARGV && $ARGV[0] eq '--accepter' ? shift : 0;
my $lib = $ENV{LANGUAGETOOL_LIB} // '.verif/languagetool';
die "langue.pl : LanguageTool absent de $lib (make languagetool)\n"
    unless -d $lib && glob("$lib/*.jar");

# Texte mis bout à bout, et table ligne globale → (fichier, ligne).
my ($fh, $tmp) = tempfile(SUFFIX => '.txt', UNLINK => 1);
binmode $fh, ':encoding(UTF-8)';
my @origine;
for my $md (@ARGV) {
    open my $p, '-|', "$dir/prose.pl", $md or die "$md : $!\n";
    binmode $p, ':encoding(UTF-8)';
    my $n = 0;
    while (<$p>) { print $fh $_; push @origine, [$md, ++$n] }
    close $p;
    print $fh "\n"; push @origine, [$md, $n + 1];   # sépare les fichiers
}
close $fh;

my @coupees = lit_liste("$dir/langue-regles.txt");
my %accepte = map { $_ => 1 } lit_liste("$dir/langue-acceptes.txt");

my @cmd = ('java', '-Dfile.encoding=UTF-8', '-Dstdout.encoding=UTF-8',
           '-cp', "$lib/*", 'org.languagetool.commandline.Main',
           '-l', 'fr', '-c', 'UTF-8', '-d', join(',', @coupees), $tmp);
open my $lt, '-|', @cmd or die "LanguageTool : $!\n";
binmode $lt, ':encoding(UTF-8)';
local $/ = '';                                       # un paragraphe par remarque
my (@nouvelles, %vues);
while (my $r = <$lt>) {
    next unless $r =~ /Line (\d+), column \d+, Rule ID: (\w+)/;
    my ($ligne, $regle) = ($1, $2);
    # Répétitions d'un mot dans les phrases voisines : une règle par mot.
    next if $regle =~ /^FR_REPEATEDWORDS_/;
    my ($msg) = $r =~ /^Message: (.*)$/m;
    # L'extrait : la ligne de contexte et le soulignement qui la suit.
    my ($ctx, $soul) = $r =~ /^(.*)\n(\s*\^+\s*)$/m;
    next unless defined $ctx;
    my $deb = index($soul, '^');
    my $fin = rindex($soul, '^');
    my $mot = substr($ctx, $deb, $fin - $deb + 1);
    my $autour = substr($ctx, $deb > 25 ? $deb - 25 : 0, 60);
    $autour =~ s/^\.\.\.|\.\.\.$//g; $autour =~ s/^\s+|\s+$//g;
    my $cle = "$regle\t$autour";
    next if $accepte{$cle} || $vues{$cle}++;
    my ($f, $l) = @{ $origine[$ligne - 1] // ['?', $ligne] };
    push @nouvelles, [$cle, "$f:$l: $regle : « $mot » ($msg)\n    … $autour …\n"];
}
close $lt;

if ($accepter) {
    open my $a, '>>', "$dir/langue-acceptes.txt" or die $!;
    print $a "$_->[0]\n" for @nouvelles;
    printf "%d remarques ajoutées à langue-acceptes.txt\n", scalar @nouvelles;
    exit 0;
}
print $_->[1] for @nouvelles;
printf STDERR "langue : %d remarque(s) nouvelle(s)\n", scalar @nouvelles;
exit(@nouvelles ? 1 : 0);

sub lit_liste {
    my ($f) = @_;
    open my $h, '<:encoding(UTF-8)', $f or return ();
    local $/ = "\n";
    return grep { length && !/^#/ } map { chomp; $_ } <$h>;
}
