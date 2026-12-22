#!/usr/bin/env perl
# Vérifie la mise en page du livre composé (livre.pdf), à partir de ce que
# pdftohtml -xml en lit : position, police et graisse de chaque morceau de
# texte. Les défauts cherchés sont ceux qu'une relecture a déjà trouvés :
#
#   titre-isole  un intertitre suivi de moins de trois lignes en bas de page ;
#   blanc        une page de chapitre vide sur plus d'un tiers de sa hauteur,
#                alors que le chapitre continue à la page suivante (simple
#                avertissement : c'est souvent le prix d'un tableau ou d'un
#                bloc de code qu'on refuse de couper) ;
#   police       une police hors de la liste admise (Bookman, venue d'une
#                figure pic qui demande une police que groff ne connaît pas) ;
#   espace       une espace avant une virgule ou après des points de
#                suspension collés au mot suivant (« join …produit ») ;
#   index        une entrée d'index sans numéro de page, ou un terme de
#                outils/index.txt absent de l'index ;
#   imprimeur    ce que refuse ou signale le contrôle de Lulu : groupe de
#                transparence, trait plus fin que 0,14 pt, texte de moins
#                de 5 pt (corrigés par outils/signets.pl), texte dans la
#                marge de sécurité de 0,5 in (36 pt) au bord de la page.
#
# Les défauts examinés et admis se rangent dans pdf-acceptes.txt
# (« contrôle<tab>texte »), sans numéro de page, qui change à chaque
# composition.
#
# Usage : pdf.pl [--accepter] livre.pdf
use strict;
use warnings;
use utf8;
use open qw(:std :encoding(UTF-8));
use File::Basename qw(dirname);
use List::Util qw(max min sum);

my $dir = dirname($0);
my $accepter = @ARGV && $ARGV[0] eq '--accepter' ? shift : 0;
my $pdf = shift // 'livre.pdf';
# NimbusMonoPS, StandardSymbolsPS : Courier et Symbol après Ghostscript (make impression). Courier : le code des figures pic (dessinées à sa chasse). NimbusRoman : les pages A6 qui montrent le rendu d'un exemple -ms.
my %POLICES = map { $_ => 1 } qw(Times DejaVuSansMono DejaVuSans Symbol NimbusRoman Courier NimbusMonoPS StandardSymbolsPS);
my $LIGNES_MIN = 3;          # lignes de texte exigées sous un intertitre
my $BLANC_MAX = 1 / 3;       # part de page vide tolérée en cours de chapitre

my %accepte = map { $_ => 1 } lit("$dir/pdf-acceptes.txt");
my (@defauts, %vu);

# --- Lecture du PDF -----------------------------------------------------
open my $x, '-|', 'pdftohtml', '-xml', '-i', '-stdout', '-q', $pdf
    or die "pdftohtml : $!\n";
binmode $x, ':encoding(UTF-8)';
my (%police, @pages, $page);
while (<$x>) {
    if (/<fontspec id="(\d+)" size="(\d+)" family="([^"]+)"/) {
        $police{$1} = { taille => $2, famille => $3 };
    } elsif (/<page number="(\d+)"[^>]*height="(\d+)"/) {
        $page = { num => $1, haut => $2, items => [] };
        push @pages, $page;
    } elsif (/<text top="(\d+)" left="(\d+)" width="(\d+)" height="(\d+)" font="(\d+)">(.*)<\/text>/) {
        my ($top, $left, $w, $h, $f, $t) = ($1, $2, $3, $4, $5, $6);
        my $gras = $t =~ /^\s*<b>.*<\/b>\s*$/s;
        $t =~ s/<[^>]+>//g;
        $t =~ s/&lt;/</g; $t =~ s/&gt;/>/g; $t =~ s/&quot;/"/g; $t =~ s/&#39;/'/g; $t =~ s/&amp;/&/g;
        push @{ $page->{items} }, { top => $top, bas => $top + $h, left => $left,
                                    f => $f, gras => $gras, t => $t };
    }
}
close $x;

# Regroupe les morceaux d'une page en lignes (même hauteur à 3 points près).
for my $p (@pages) {
    my @l;
    for my $i (sort { $a->{top} <=> $b->{top} || $a->{left} <=> $b->{left} } @{ $p->{items} }) {
        if (@l && abs($l[-1]{top} - $i->{top}) <= 3) { push @{ $l[-1]{items} }, $i }
        else { push @l, { top => $i->{top}, items => [$i] } }
    }
    for my $l (@l) {
        my @i = sort { $a->{left} <=> $b->{left} } @{ $l->{items} };
        $l->{texte} = join ' ', map { $_->{t} } @i;
        $l->{bas}   = max map { $_->{bas} } @i;
        $l->{gras}  = !grep { !$_->{gras} } @i;
        $l->{taille} = max map { $police{$_->{f}}{taille} } @i;
        $l->{times} = !grep { $police{$_->{f}}{famille} ne 'Times' } @i;
    }
    # Le folio, « - 12 - » ou « - xii - », n'est pas du texte.
    $p->{folio} = "PDF $p->{num}";
    if (@l && $l[-1]{texte} =~ /^\s*-\s*([\dxvil]+)\s*-\s*$/) {
        $p->{folio} = "p. $1 (PDF $p->{num})"; pop @l;
    }
    $p->{lignes} = \@l;
}

# Corps du texte : taille la plus fréquente, et bas de page habituel.
my %n;
$n{$_->{taille}}++ for map { @{ $_->{lignes} } } @pages;
my ($CORPS) = sort { $n{$b} <=> $n{$a} } keys %n;
my @bas = sort { $a <=> $b } map { $_->{lignes}[-1]{bas} } grep { @{ $_->{lignes} } > 10 } @pages;
my $BAS = $bas[int(@bas * 0.9)];
my @hauts = sort { $a <=> $b } map { $_->{lignes}[0]{top} } grep { @{ $_->{lignes} } > 10 } @pages;
my $HAUT = $hauts[int(@hauts * 0.1)];

# Une page commence un chapitre (ou une partie, une annexe…) si un titre
# plus grand que le corps y figure en haut.
sub debut_chapitre {
    my ($p) = @_;
    return 1 unless $p && @{ $p->{lignes} };
    my ($l) = @{ $p->{lignes} };
    return $l->{taille} >= $CORPS * 1.35;
}

my $index_debut;
for my $k (0 .. $#pages) {
    my $p = $pages[$k];
    my @l = @{ $p->{lignes} };
    next unless @l;
    my $pg = $p->{folio};
    $index_debut //= $k if $l[0]{texte} =~ /^\s*Index\s*$/;

    # Intertitre : ligne entièrement en gras, en Times, de la taille du corps
    # au moins, qui n'est pas un titre de chapitre.
    for my $i (0 .. $#l) {
        my $l = $l[$i];
        next unless $l->{gras} && $l->{times} && $l->{taille} >= $CORPS
                    && $l->{taille} < $CORPS * 1.35 && $l->{texte} =~ /\pL{3}/;
        # Un titre long tient sur deux lignes : on compte depuis la dernière.
        my $j = $i;
        $j++ while $j < $#l && $l[$j + 1]{gras} && $l[$j + 1]{times}
                   && $l[$j + 1]{taille} == $l->{taille};
        my $reste = $#l - $j;
        next if $reste >= $LIGNES_MIN || $i == 0 && $j == $#l;
        signale('titre-isole', $pg, $l->{texte},
                "intertitre suivi de $reste ligne(s) en bas de page");
        last;
    }

    # Blanc en bas de page, hors fin de chapitre et hors pages liminaires.
    if (!defined $index_debut && $pg =~ /^p\. \d/ && $k < $#pages && !debut_chapitre($pages[$k + 1])) {
        my $vide = ($BAS - $l[-1]{bas}) / ($BAS - $HAUT);
        if ($vide > $BLANC_MAX && @l > 3) {
            signale('blanc', $pg, $l[-1]{texte},
                    sprintf("page vide sur %d %% de sa hauteur", 100 * $vide));
        }
    }

    for my $l (@l) {
        # Polices.
        for my $i (@{ $l->{items} }) {
            my $fam = $police{$i->{f}}{famille} =~ s/^[A-Z]{6}\+//r;
            next if $POLICES{$fam};
            signale('police', $pg, $fam, "police inattendue ($fam) : « $i->{t} »");
        }
    }
}

# Espaces fautives : lues par pdftotext, qui rend les espaces telles que
# le PDF les place (pdftohtml découpe le texte en morceaux).
{
    open my $t, '-|', 'pdftotext', '-q', $pdf, '-' or die "pdftotext : $!\n";
    binmode $t, ':encoding(UTF-8)';
    local $/ = "\f";
    my $k = 0;
    while (my $page = <$t>) {
        my $pg = $pages[$k++]{folio} // '?';
        for my $l (split /\n/, $page) {
            while ($l =~ /\S\s+,(?!\d)|…\pL/g) {
                my $ctx = substr($l, max(0, $-[0] - 25), 50);
                signale('espace', $pg, $ctx, 'espace avant une virgule, ou absente après « … »');
            }
        }
    }
}

# --- Exigences de l'imprimeur ----------------------------------------------
{
    use Compress::Zlib qw(uncompress);
    open my $b, '<:raw', $pdf or die "$pdf : $!\n";
    my $brut = do { local $/; <$b> };
    my $groupes = () = $brut =~ m{/S\s*/Transparency}g;
    signale('imprimeur', 0, 'transparence', "$groupes groupe(s) de transparence") if $groupes;
    my (%fin, %petit);
    while ($brut =~ m{/Filter /FlateDecode\s*/Length (\d+)\s*>>\s*stream\n}g) {
        my $flot = uncompress(substr $brut, pos($brut), $1) // next;
        $fin{$_}++   for grep { $_ < 0.14 } $flot =~ /(?<![\w.])(\d*\.?\d+) w\b/g;
        $petit{$_}++ for grep { $_ < 5 }    $flot =~ m{/\w+ (\d*\.?\d+) Tf\b}g;
    }
    signale('imprimeur', 0, "trait de $_ pt", "trait plus fin que 0,14 pt ($fin{$_} fois)") for sort keys %fin;
    signale('imprimeur', 0, "texte de $_ pt", 'texte de moins de 5 pt') for sort keys %petit;
    # Corps réel, matrices comprises (texte d'une page incluse réduite) :
    # hauteur des mots selon pdftotext -bbox.
    open my $bb, '-|', "pdftotext -q -bbox '$pdf' - 2>/dev/null" or die "pdftotext : $!\n";
    binmode $bb, ':encoding(UTF-8)';
    # Marge de sécurité : la boîte d'un mot va de la hampe à la queue des
    # lettres ; en bas, on mesure à la ligne de base (environ un
    # quart de la boîte au-dessus du bas), pour que les folios, dont
    # aucun chiffre ne descend, ne soient pas signalés.
    my ($pg, $larg, $haut) = (0, 0, 0);
    my $securite = 36;
    while (<$bb>) {
        if (/<page width="([\d.]+)" height="([\d.]+)"/) { $pg++; ($larg, $haut) = ($1, $2); }
        next unless /xMin="([\d.]+)" yMin="([\d.]+)" xMax="([\d.]+)" yMax="([\d.]+)">(.*?)<\/word>/;
        my ($x0, $y0, $x1, $y1, $mot) = ($1, $2, $3, $4, $5);
        my $folio = $pages[$pg - 1]{folio} // $pg;
        signale('imprimeur', $folio, $mot, sprintf('texte de %.1f pt de haut', $y1 - $y0))
            if $y1 - $y0 < 4.9;
        signale('imprimeur', $folio, $mot, 'texte dans la marge de sécurité de 0,5 in')
            if $y0 < $securite || $x0 < $securite || $x1 > $larg - $securite
               || $y1 - 0.25 * ($y1 - $y0) > $haut - $securite;
    }
}

# --- Index ----------------------------------------------------------------
if (defined $index_debut) {
    my (@entrees, %termes);
    for my $p (@pages[$index_debut .. $#pages]) {
        my @items = grep { $_->{t} =~ /\S/ && $_->{t} !~ /^\s*Index\s*$/ } @{ $p->{items} };
        next unless @items;
        my $milieu = (min(map { $_->{left} } @items) + max(map { $_->{left} } @items)) / 2;
        for my $col (0, 1) {
            my @c = sort { $a->{top} <=> $b->{top} }
                    grep { ($_->{left} > $milieu) == $col } @items;
            # Morceaux d'une même ligne réunis (le nom d'une commande est
            # composé à part, en chasse fixe).
            my @groupes;
            for my $i (@c) {
                if (@groupes && abs($groupes[-1][0]{top} - $i->{top}) <= 5) { push @{ $groupes[-1] }, $i }
                else { push @groupes, [$i] }
            }
            my @lignes = map {
                my @g = sort { $a->{left} <=> $b->{left} } @$_;
                { top => $g[0]{top}, t => join('', map { $_->{t} } @g),
                  gras => !grep { !$_->{gras} } @g }
            } @groupes;
            for my $i (@lignes) {
                my $t = $i->{t};
                next if $t =~ /^\s*\p{Lu}\s*$/ && $i->{gras};          # lettre
                next if $t =~ /^\s*-\s*\d+\s*-\s*$/;                     # folio
                if ($t =~ /^\s*[\d–]/ && @entrees) { $entrees[-1][1] .= " $t"; next }
                push @entrees, [$p->{folio}, $t];
            }
        }
    }
    for (@entrees) {
        my ($pg, $e) = @$_;
        my ($terme) = $e =~ /^\s*(.*?),\s*(?:\d|$)/;
        $terme //= $e;
        $termes{lc($terme =~ tr/’/'/r)} = 1;
        signale('index', $pg, $e, 'entrée d\'index sans numéro de page')
            unless $e =~ /,\s*\d/;
    }
    for (lit('outils/index.txt')) {
        my ($t) = split /\s*\|\s*/;
        $t =~ s/`//g;
        signale('index', 0, $t, 'terme de outils/index.txt absent de l\'index')
            unless $termes{lc $t};
    }
} elsif (@pages > 20) {                       # pas la couverture
    signale('index', 0, 'Index', 'pas d\'index trouvé');
}

if ($accepter) {
    open my $a, '>>:encoding(UTF-8)', "$dir/pdf-acceptes.txt" or die $!;
    print $a "$_->[0]\n" for @defauts;
    printf "%d défaut(s) ajouté(s) à pdf-acceptes.txt\n", scalar @defauts;
    exit 0;
}
print $_->[1] for @defauts;
my @graves = grep { $_->[0] !~ /^blanc\t/ } @defauts;
printf STDERR "pdf : %d défaut(s), %d avertissement(s)\n",
    scalar @graves, @defauts - @graves;
exit(@graves ? 1 : 0);

sub signale {
    my ($id, $pg, $texte, $msg) = @_;
    $texte =~ s/\s+/ /g; $texte =~ s/^ | $//g;
    my $cle = "$id\t$texte";
    return if $accepte{$cle} || $vu{$cle}++;
    push @defauts, [$cle, sprintf("%s:%s: [%s] « %s » : %s\n",
                                  $pdf, $pg || 'index', $id, $texte, $msg)];
}

sub lit {
    my ($f) = @_;
    open my $h, '<:encoding(UTF-8)', $f or return ();
    return grep { length && !/^#/ } map { chomp; $_ } <$h>;
}
