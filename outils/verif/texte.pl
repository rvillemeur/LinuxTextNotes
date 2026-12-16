#!/usr/bin/env perl
# Vérifie la prose du livre contre deux listes tenues à la main :
#
#   regles.txt  les règles de la maison (typographie choisie, vocabulaire
#               refusé, tournures à éviter, défauts déjà rencontrés) ;
#   faits.txt   les dates des outils et des normes : chaque fois que le
#               texte attache une année ou un âge à l'un de ces noms
#               (« troff (1973) », « groff, un formateur de 1990 »,
#               « pic, de 1982 », « trente ans de TeX »), l'année doit
#               être l'une de celles admises.
#
# La prose vient de prose.pl -b (code et notes de production écartés,
# italique gardé). Les lignes d'un paragraphe sont mises bout à bout avant
# la recherche, si bien qu'un motif coupé par un retour à la ligne
# (« un\nsocket ») est trouvé ; il est signalé à la ligne où il commence.
#
# Une occurrence examinée et jugée correcte (« l'auteur d'expat » n'est pas
# l'auteur du livre) se range dans acceptes.txt, sous la forme
# « règle<tab>fichier<tab>texte trouvé ». Toute autre fait échouer la
# vérification.
#
# Usage : texte.pl [--accepter] fichier.md...
use strict;
use warnings;
use utf8;
use open qw(:std :encoding(UTF-8));
use File::Basename qw(dirname basename);

my $dir = dirname($0);
my $accepter = @ARGV && $ARGV[0] eq '--accepter' ? shift : 0;
my $ANNEE = $ENV{VERIF_ANNEE} // 1900 + (localtime)[5];

# --- Règles -------------------------------------------------------------
# regles.txt : « identifiant<tab>motif Perl<tab>message », motifs
# insensibles à la casse sauf s'ils commencent par (?-i).
my @regles;
for (lit("$dir/regles.txt")) {
    my ($id, $motif, $msg) = split /\t+/, $_, 3;
    die "regles.txt : ligne mal formée : $_\n" unless defined $msg;
    push @regles, [$id, qr/(?i)$motif/, $msg];
}

# --- Faits --------------------------------------------------------------
# faits.txt : « nom<tab>années admises (séparées par des virgules)
# [<tab>remarque] ». Le nom est cherché tel quel, casse comprise.
my @faits;
for (lit("$dir/faits.txt")) {
    my ($nom, $annees, $rem) = split /\t+/, $_, 3;
    die "faits.txt : ligne mal formée : $_\n" unless defined $annees;
    my %ok = map { $_ => 1 } split /\s*,\s*/, $annees;
    push @faits, [$nom, \%ok, $rem // ''];
}

my %accepte = map { $_ => 1 } lit("$dir/acceptes.txt");
my (@defauts, %vu);

for my $md (@ARGV) {
    my $court = $md =~ s{^.*?chapitres/}{}r;
    for my $p (paragraphes($md)) {
        my ($texte, $debuts) = @$p;
        for my $r (@regles) {
            my ($id, $re, $msg) = @$r;
            while ($texte =~ /$re/g) {
                my ($pos, $trouve) = ($-[0], $&);
                $trouve = substr($texte, $-[0], 60) if $trouve eq '';
                signale($id, $court, ligne($debuts, $pos), $trouve, $msg);
                pos($texte) = $+[0] + ($+[0] == $-[0]);
            }
        }
        verifie_faits($court, $texte, $debuts);
        verifie_deux_points($court, $texte, $debuts);
    }
}

if ($accepter) {
    open my $a, '>>:encoding(UTF-8)', "$dir/acceptes.txt" or die $!;
    print $a "$_->[0]\n" for @defauts;
    printf "%d occurrence(s) ajoutée(s) à acceptes.txt\n", scalar @defauts;
    exit 0;
}
print $_->[1] for @defauts;
printf STDERR "texte : %d défaut(s)\n", scalar @defauts;
exit(@defauts ? 1 : 0);

# ------------------------------------------------------------------------

sub signale {
    my ($id, $fichier, $ligne, $trouve, $msg) = @_;
    $trouve =~ s/\s+/ /g;
    my $cle = "$id\t$fichier\t$trouve";
    return if $accepte{$cle} || $vu{$cle}++;
    push @defauts, [$cle, "chapitres/$fichier:$ligne: [$id] « $trouve » : $msg\n"];
}

# Paragraphes d'un fichier : texte d'un seul tenant, et pour chaque ligne
# son numéro et sa position de départ dans ce texte.
sub paragraphes {
    my ($md) = @_;
    open my $p, '-|', "$dir/prose.pl", '-b', $md or die "$md : $!\n";
    binmode $p, ':encoding(UTF-8)';
    my (@res, $texte, @debuts);
    my $n = 0;
    my $fin = sub { push @res, [$texte, [@debuts]] if defined $texte; $texte = undef; @debuts = () };
    while (my $l = <$p>) {
        chomp $l; $n++;
        # Le code en ligne : un nom (`pic`) reste, pour que les faits le
        # trouvent ; le reste (`2>&1`) devient X.
        $l =~ s/`([\w.\/+-]+)`/$1/g;
        $l =~ s/`[^`]*`/X/g;
        if ($l =~ /^\s*$/) { $fin->(); next }
        $fin->() if $l =~ s/^§ //;
        $texte = defined $texte ? "$texte " : '';
        push @debuts, [length $texte, $n];
        $texte .= $l;
    }
    $fin->();
    close $p;
    return @res;
}

sub ligne {
    my ($debuts, $pos) = @_;
    my $n = $debuts->[0][1];
    for (@$debuts) { last if $_->[0] > $pos; $n = $_->[1] }
    return $n;
}

# Une phrase qui contient deux deux-points se lit mal : le second
# explique-t-il le premier ou la phrase entière ?
sub verifie_deux_points {
    my ($fichier, $texte, $debuts) = @_;
    my $pos = 0;
    for my $phrase (split /(?<=[.!?…])\s+/, $texte) {
        # Les deux-points d'un titre cité ou d'une citation ne comptent pas.
        (my $nu = $phrase) =~ s/\*[^*]+\*|«[^»]*»/X/g;
        my $n = () = $nu =~ /\s:(?:\s|$)/g;
        if ($n >= 2) {
            signale('deux-points', $fichier, ligne($debuts, index($texte, $phrase, $pos)),
                    substr($phrase, 0, 70),
                    'deux deux-points dans la même phrase');
        }
        $pos += length $phrase;
    }
}

# Années et âges attachés à un nom de faits.txt.
sub verifie_faits {
    my ($fichier, $texte, $debuts) = @_;
    for my $f (@faits) {
        my ($nom, $ok, $rem) = @$f;
        my $n = qr/(?<![\w\/.-])\Q$nom\E(?![\w\/-])/;
        my @formes = (
            # pic (1982), troff (Ossanna, 1973)
            qr/$n\s*\((?:[^()]{0,30}?\b)?(\d{4})\)/,
            # groff, un formateur de 1990 ; pic, un petit langage de 1982
            qr/$n,\s+(?:une?|le|la|l')\s*[^,.;:()]{0,50}?\s(?:de|en|né en|apparu en|depuis)\s+(\d{4})\b/,
            # pic, de 1982 ; troff date de 1973 ; Typst sort en 2023
            qr/$n,?\s+(?:de|date de|datent de|naît en|apparaît en|arrive en|sort en|paraît en|est né en|est apparu en|en)\s+(\d{4})\b/,
            # en 1982, pic
            qr/\b(?:[Ee]n|[Dd]epuis)\s+(\d{4}),\s+$n\b/,
            # tableaux : « pic ; 1982 »
            qr/$n\s+;\s+(\d{4})\b/,
        );
        for my $re (@formes) {
            while ($texte =~ /$re/g) {
                # « un noyau Linux de 2026 » : une version récente, pas l'origine.
                next if $ok->{$1} || $1 >= $ANNEE - 2;
                signale('fait', $fichier, ligne($debuts, $-[0]), $&,
                        "$nom date de " . join(' ou ', sort keys %$ok) . ($rem ? " ($rem)" : ''));
            }
        }
        # trente ans de TeX ; TeX, depuis quarante ans
        my @ages = (
            qr/\b((?:plus\s+de\s+)?[\w-]+(?:\s+et\s+un)?)\s+ans\s+(?:de|d')\s*$n/,
            qr/$n[^.;:]{0,40}?\bdepuis\s+(?:plus\s+de\s+)?([\w-]+(?:\s+et\s+un)?)\s+ans\b/,
        );
        for my $re (@ages) {
            while ($texte =~ /$re/g) {
                my $brut = $1;
                (my $dit = $brut) =~ s/^plus\s+de\s+//;
                my $plus = $dit ne $brut;
                my $age = nombre($dit);
                next unless defined $age;
                my ($min) = sort { $a <=> $b } keys %$ok;
                my $vrai = $ANNEE - $min;
                # « plus de quarante ans » : vrai dès que l'âge réel dépasse.
                next if $plus ? $vrai >= $age && $vrai - $age < 10
                              : abs($vrai - $age) <= 5;
                signale('age', $fichier, ligne($debuts, $-[0]), $&,
                        "$nom date de $min, soit $vrai ans");
            }
        }
    }
}

# « quarante-cinq » → 45. Rend undef pour ce qui n'est pas un nombre.
sub nombre {
    my ($s) = @_;
    return $s if $s =~ /^\d+$/;
    my %v = (un => 1, deux => 2, trois => 3, quatre => 4, cinq => 5, six => 6,
             sept => 7, huit => 8, neuf => 9, dix => 10, onze => 11,
             douze => 12, treize => 13, quatorze => 14, quinze => 15,
             seize => 16, vingt => 20, trente => 30, quarante => 40,
             cinquante => 50, soixante => 60, cent => 100, et => 0);
    my $t = 0;
    for my $m (split /[-\s]+/, lc $s) {
        return undef unless exists $v{$m};
        $t += $v{$m};
    }
    return $t || undef;
}

sub lit {
    my ($f) = @_;
    open my $h, '<:encoding(UTF-8)', $f or return ();
    return grep { length && !/^#/ } map { chomp; $_ } <$h>;
}
