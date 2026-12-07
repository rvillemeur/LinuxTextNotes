#!/usr/bin/env perl
# Convertit un brouillon Markdown du livre en source groff -mom.
#
# Cet outil sert à *mesurer*, pas à composer. Il existe parce que les
# chapitres sont rédigés en Markdown et que la question « combien de pages ? »
# n'a de réponse qu'après une compilation réelle. Il produit donc un .mom
# grossier mais compilable, dont le seul but est de faire tomber les pages au
# bon endroit.
#
# Les tableaux passent par tbl (groff -t). Ce qu'il ne fait pas, et qui reste
# pour la conversion définitive : les illustrations, la table des matières,
# les macros maison de style.mom, et les liens PDF. Les figures sont absentes,
# et le résultat est donc un plancher : la version composée sera un peu plus
# longue.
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
.QUOTE_INDENT 1
.BLOCKQUOTE_AUTOLEAD 3
.BLOCKQUOTE_QUAD JUSTIFY
.BLOCKQUOTE_INDENT 1
.PARA_INDENT 0
.PARA_SPACE .5v
.HEADERS OFF
.HEADING_STYLE 1 SIZE +5 UNDERSCORE .6 6p SPACE_AFTER
.\" Titres de niveau 3 hors de la table des matières : HD_TO_TOC est
.\" remplacé le temps du titre par md*pop, qui ne fait que rendre
.\" l'environnement que -mom a ouvert pour l'entrée.
.de md*pop
.  ev
..
.START
.nr md*hym \n[.hym]
.nr md*hys \n[.hys]
FIN

my ($CORPS, $PLOMB)      = (11, 4);   # taille et interligne du texte courant
my ($CODE, $PLOMB_CODE)  = (8, 2);    # taille et interligne des blocs de code
my $TABLEAU              = 10;        # taille des rangées de tableau

# Dans le code, l'apostrophe et l'accent grave restent droits : groff les
# rendrait par les glyphes typographiques ’ et ‘ de la police.
sub code {
    my ($t) = @_;
    $t =~ s/'/\\[aq]/g;
    $t =~ s/`/\\[ga]/g;
    return $t;
}

# Rend les marques Markdown de niveau caractère en escapes groff. $base est
# la police du contexte (R pour le texte, B pour un titre). Chaque fin de
# marque rétablit explicitement la police englobante : \f[P] ne se souvient
# que d'une police, et un code dans un italique laisserait la chasse fixe
# active pour la suite du paragraphe.
sub enligne {
    my ($t, $base, $ecart) = @_;
    $base //= 'R';
    $ecart //= $CORPS - $CODE;
    $t =~ s/\\/\\e/g;
    $t =~ s/<\/?kbd>//gi;
    # Le code d'abord, mis de côté : un * dans `*.log` n'est pas une emphase.
    my @codes;
    $t =~ s/`([^`]*)`/push @codes, code($1); "\x{E000}" . $#codes . "\x{E001}"/ge;
    $t =~ s/\*\*([^*]+)\*\*/\x{E002}$1\x{E003}/g;
    $t =~ s/(?<!\*)\*([^*]+)\*(?!\*)/\x{E004}$1\x{E005}/g;
    $t =~ s/\x{1D49}/\\*[SUP]e\\*[SUPX]/g;    # 5ᵉ : e en exposant
    my @pile = ($base);
    my $style = sub {                          # police d'une pile de marques
        my %m = map { $_ => 1 } @_;
        return $m{B} && $m{I} ? 'BI' : $m{B} ? 'B' : $m{I} ? 'I' : 'R';
    };
    my @marques = $base eq 'R' ? () : ($base);
    my $res = '';
    for my $morceau (split /(\x{E000}\d+\x{E001}|[\x{E002}-\x{E005}])/, $t) {
        if ($morceau =~ /^\x{E000}(\d+)\x{E001}$/) {
            $res .= "\\f[CR]\\s[-$ecart]$codes[$1]\\s[+$ecart]\\f[" . ($base eq 'P' ? 'P' : $style->(@marques)) . ']';
        } elsif ($morceau eq "\x{E002}" || $morceau eq "\x{E004}") {
            push @marques, $morceau eq "\x{E002}" ? 'B' : 'I';
            $res .= '\f[' . ($base eq 'P' ? $marques[-1] : $style->(@marques)) . ']';
        } elsif ($morceau eq "\x{E003}" || $morceau eq "\x{E005}") {
            pop @marques;
            $res .= '\f[' . ($base eq 'P' ? 'P' : $style->(@marques)) . ']';
        } else {
            $res .= $morceau;
        }
    }
    return $res;
}

# Empêche groff de lire une ligne de texte comme une requête.
sub protege {
    my ($ligne) = @_;
    return $ligne =~ /^[.']/ ? "\\&$ligne" : $ligne;
}

# Index. outils/index.txt donne les entrées et leurs motifs. Dans un bloc de
# texte, la première occurrence de chaque entrée reçoit une marque : la ligne
# d'entrée est coupée sur l'espace qui précède le mot, et une requête
# « .tm1 IX… » y écrit l'entrée et le numéro de la page en cours sur la sortie
# d'erreur. Une requête au milieu d'un paragraphe ne coupe pas la ligne
# composée, et la page est celle où le mot est composé (sauf s'il tombe sur
# la dernière ligne d'une page). outils/index.pl trie ensuite ces marques.
our @INDEX;    # [entrée, motif compilé]
sub charge_index {
    my ($fichier) = @_;
    open my $f, '<:encoding(UTF-8)', $fichier or return;
    while (my $l = <$f>) {
        chomp $l;
        next if $l =~ /^\s*(?:#|$)/;
        my ($entree, @autres) = map { s/^\s+|\s+$//gr } split /\|/, $l;
        my @motifs;
        for my $m ($entree, @autres) {
            if ($m =~ /^`(.+)`$/) {     # commande : dans un morceau de code
                push @motifs, '`' . quotemeta($1) . '(?=[\s`])';
            } else {
                my $r = $m eq $entree ? quotemeta($m) : $m;
                push @motifs, "(?i)(?<![\\w-])(?:$r)(?:s|x)?(?![\\w-])";
            }
        }
        my $motif = join '|', map { "(?:$_)" } @motifs;
        push @INDEX, [$entree, qr/$motif/];
    }
}

# Rend un bloc de texte Markdown en lignes groff, avec les marques d'index.
sub texte {
    my ($t, $base) = @_;
    my (%pos, @entrees);
    # Les passages en gras définissent ou mettent en avant une notion : la
    # marque est alors « principale » (P), et l'index la garde même pour un
    # terme cité partout.
    my @gras = $t =~ /\*\*([^*]+)\*\*/g;
    for my $e (@INDEX) {
        next unless $t =~ $e->[1];
        my $p = $-[0];
        my $blanc = rindex(substr($t, 0, $p), ' ');
        $p = $blanc < 0 ? 0 : $blanc;
        my $rang = (grep { $_ =~ $e->[1] } @gras) ? "\tP" : '';
        push @{$pos{$p}}, [$e->[0] . $rang];
    }
    # De la fin vers le début, pour que les positions restent justes.
    my @marques;
    for my $p (sort { $b <=> $a } keys %pos) {
        my $n = @marques;
        push @marques, [map { $_->[0] } @{$pos{$p}}];
        my $long = substr($t, $p, 1) eq ' ' ? 1 : 0;
        substr($t, $p, $long) = "\x{E010}$n\x{E011}";
    }
    my @lignes;
    my @parts = split /\x{E010}(\d+)\x{E011}/, enligne($t, $base);
    while (@parts) {
        my $s = shift @parts;
        push @lignes, protege($s) if $s ne '';
        last unless @parts;
        my $n = shift @parts;
        push @lignes, marques(@{$marques[$n]});
    }
    return @lignes;
}

# Les requêtes qui écrivent les marques d'index : « IX entrée page [P] ».
sub marques {
    return () unless @_;
    # Le numéro imprimé, comme pour la table des matières : -mom le décale
    # de \n% (couverture, pages liminaires).
    my @l = ('.nr md*ix \n%+\n[#PAGE_NUM_ADJ]');
    for (@_) {
        my ($e, $rang) = split /\t/;
        $e =~ s/\\/\\e/g;
        push @l, ".tm1 \"IX\t$e\t\\n[md*ix]" . ($rang ? "\t$rang" : '');
    }
    return @l;
}

# Un titre qui nomme une entrée en est un passage principal. La marque suit
# le .HEADING : le titre est alors posé, sur sa page.
sub marques_titre {
    my ($t) = @_;
    return marques(map { "$_->[0]\tP" } grep { $t =~ $_->[1] } @INDEX);
}

# Une image Markdown ![légende](assets/x.png) : on compose la source pic
# voisine (assets/x.pic) à la place de son aperçu PNG. pic tourne ici, et
# non dans groff, pour que la figure et sa légende soient mises en page
# ensemble : .ne réserve leur hauteur (et .rs rétablit l'espacement, que le
# haut de page suspend), la figure est centrée sur la ligne,
# la légende centrée dessous. (Le .PS de -mom laisse flotter la figure
# seule et aligne sa légende à gauche.)
our $DOSSIER = '.';
# Préfixe des destinations PDF des titres de niveau 1, propre à chaque
# fichier : un nom partagé ferait pointer tous les liens de la table des
# matières vers le dernier chapitre.
our $ANCRE = 'ch';
# Niveau de titre le plus bas qui entre dans la table des matières
# (--tdm N ; l'avant-propos n'y met que son titre).
our $TDM_MAX = 2;
my $titres = 0;
sub figure {
    my ($legende, $chemin) = @_;
    (my $source = "$DOSSIER/$chemin") =~ s/\.\w+$/.pic/;
    open my $f, '<:encoding(UTF-8)', $source or do {
        warn "$0 : $source introuvable, figure omise\n";
        return ();
    };
    my $pic = do { local $/; <$f> };
    close $f;
    # Les schémas ont été dessinés pour Courier (KR, KB...) en corps 10 :
    # DejaVu Sans Mono, plus large, déborderait des boîtes.
    $pic =~ s/\\f\[C(R|B|I|BI)\]/\\f[K$1]/g;
    require File::Temp;
    my $tmp = File::Temp->new(SUFFIX => '.pic');
    binmode $tmp, ':encoding(UTF-8)';
    print $tmp $pic;
    close $tmp;
    my @sortie = `preconv -e utf8 $tmp | pic`;
    die "$0 : pic a échoué sur $source\n" if $?;
    chomp @sortie;
    my @l;
    for (@sortie) {
        next if /^\.lf\b/ || /^\.do if !dP/;
        if (/^\.PS\s+(\S+)\s+(\S+)/) {
            push @l, '.br', '.sp .5v', ".ne $1+3v", '\\&', '.rs', '.sp -1v', ".in +(\\n[.l]u-$2)/2u",
                     '.ps 10';
        } elsif (/^\.PE\b/) {
            push @l, '.ps', '.in', '.sp .4v', '.ps 10', '.ft I', '.ad c',
                     protege(enligne($legende, 'I', 1)), '.br', '.ad b', '.ft',
                     '.ps', '.sp .5v';
        } else {
            push @l, $_;
        }
    }
    return @l;
}

# Découpe une rangée Markdown en cellules. Un « \| » reste un caractère.
sub cellules {
    my ($rangee) = @_;
    $rangee =~ s/^\||\|$//g;
    return map { (my $c = $_) =~ s/\\\|/|/g; $c =~ s/^\s+|\s+$//g; $c }
           split /(?<!\\)\|/, $rangee, -1;
}

# Rend un tableau Markdown en tbl : en-tête en gras entre deux filets,
# filet de fin, colonnes alignées comme l'indique la ligne de séparation,
# la dernière occupant la largeur restante.
sub tableau {
    my @rangees = map { [cellules($_)] } @_;
    my @aligne;
    my @corps;
    for my $r (@rangees) {
        if (join('', @$r) =~ /^[\-: ]+$/) {
            @aligne = map { /^:.*:$/ ? 'c' : /:$/ ? 'r' : 'l' } @$r;
            next;
        }
        push @corps, $r;
    }
    return () unless @corps;
    my $n = 0;
    for (@corps) { $n = @$_ if @$_ > $n }
    @aligne = ('l') x $n unless @aligne;
    push @aligne, 'l' while @aligne < $n;
    # Seule la dernière colonne, élastique, reçoit des blocs T{ T}. Un <br>
    # ailleurs ouvre une rangée de suite : un bloc T{ T} dans une colonne
    # fixe fait déborder les calculs de tbl.
    my $cellule = sub {
        my ($t, $derniere, $base) = @_;
        $t = protege(enligne($t, $base, $TABLEAU - $CODE));
        return $derniere && length($t) > 30 ? "T{\n$t\nT}" : $t;
    };
    my $rangees = sub {
        my ($r, $base) = @_;
        my @col = map { [split /\s*<br\s*\/?>\s*/i, $r->[$_] // ''] } 0 .. $n - 1;
        my $h = 1;
        for (@col) { $h = @$_ if @$_ > $h }
        return map {
            my $i = $_;
            join "\t", map { $cellule->($col[$_][$i] // '', $_ == $n - 1, $base) } 0 .. $n - 1;
        } 0 .. $h - 1;
    };
    my @f_tete = map { $_ eq 'l' ? 'lb' : "${_}b" } @aligne[0 .. $n - 1];
    my @f_corps = @aligne[0 .. $n - 1];
    $f_tete[-1] .= 'x';
    $f_corps[-1] .= 'x';
    # Le tbl de groff 1.23 rend .hym et .hys sans unité en sortie de bloc
    # T{ T} : les valeurs sont multipliées et le tableau suivant déborde. On
    # rétablit avant et après chaque tableau celles relevées au .START.
    my @t = ('.SP 0.5v', ".PT_SIZE $TABLEAU", '.AUTOLEAD 3',
             '.hym \\n[md*hym]u', '.hys \\n[md*hys]u', '.TS H',
             join(' ', @f_tete), join(' ', @f_corps) . '.');
    my ($tete, @reste) = @corps;
    # .TS H et .TH : l'en-tête se répète si le tableau passe la page.
    push @t, '_', $rangees->($tete, 'B'), '_', '.TH';
    push @t, $rangees->($_) for @reste;
    # Un tableau court ne se coupe pas : .ne réserve sa hauteur (rangées,
    # filets, marge pour les cellules sur deux lignes) avant .TS. Au-delà
    # d'une vingtaine de rangées, il passe la page avec son en-tête.
    my $rangs = grep { !/^[._]/ } @t[6 .. $#t];
    splice @t, 5, 0, '.ne ' . ($rangs + 3) . 'v' if $rangs <= 20;
    push @t, '_', '.TE', '.hym \\n[md*hym]u', '.hys \\n[md*hys]u',
             ".PT_SIZE $CORPS", ".AUTOLEAD $PLOMB", '.SP 0.5v';
    return @t;
}

sub convertit {
    my ($md) = @_;
    my @lignes = split /\r\n|[\n\r\x0b\x0c\x1c-\x1e\x85\x{2028}\x{2029}]/, $md, -1;
    # Comme splitlines : une fin de ligne finale ne crée pas de ligne vide.
    pop @lignes if @lignes && $lignes[-1] eq q{};
    my (@sortie, @para, @tableau, @cite, @item);
    my ($dans_code, $banniere, $note, $citation) = (0, 0, 0, 0);
    # Liste en cours : '' ou le type d'énumérateur de -mom (BULLET, DIGIT).
    # Un élément s'étend sur ses lignes de suite ; une ligne blanche suivie
    # d'un nouvel élément prolonge la liste, toute autre ligne la ferme.
    my ($liste, $apres_vide) = ('', 0);

    my $vide_para = sub {
        if (@para) {
            my $texte = join(' ', @para);
            if ($texte =~ /^!\[(.*)\]\(([^)]+)\)$/s) {
                push @sortie, figure($1, $2);
            } else {
                push @sortie, '.PP', texte($texte);
            }
            @para = ();
        }
    };
    my $vide_tableau = sub {
        return unless @tableau;
        my @t = tableau(@tableau);
        # Une phrase qui annonce le tableau (« … : ») reste avec lui : la
        # réservation .ne remonte avant son paragraphe.
        my ($ne) = grep { $t[$_] =~ /^\.ne \d+v$/ } 0 .. $#t;
        my ($pp) = grep { $sortie[$_] eq '.PP' } reverse 0 .. $#sortie;
        if (defined $ne && defined $pp && $pp >= $#sortie - 12
            && $sortie[-1] =~ /:\s*$/
            && !grep { /^\.(?!tm1|nr md\*ix)/ } @sortie[$pp + 1 .. $#sortie]) {
            my ($n) = $t[$ne] =~ /(\d+)/;
            splice @sortie, $pp, 0, '.ne ' . ($n + 3) . 'v';
            splice @t, $ne, 1;
        }
        push @sortie, @t;
        @tableau = ();
    };
    my $ferme_citation = sub {
        if ($citation) {
            # Les marques sont résolues sur la note entière, comme pour un
            # paragraphe : un italique peut enjamber deux lignes.
            push @sortie, texte(join(' ', @cite)), '.BLOCKQUOTE OFF';
            @cite = ();
            $citation = 0;
        }
    };
    my $vide_item = sub {
        if (@item) {
            push @sortie, '.ITEM', texte(join ' ', @item);
            @item = ();
        }
    };
    my $ferme_liste = sub {
        $vide_item->();
        if ($liste) {
            push @sortie, '.LIST OFF';
            $liste = '';
        }
        $apres_vide = 0;
    };

    LIGNE: for my $ligne (@lignes) {
        (my $s = $ligne) =~ s/^[\s\x1c-\x1f]+|[\s\x1c-\x1f]+$//g;
        $vide_tableau->() if @tableau && ($dans_code || $s !~ /^\|/);

        # Ligne de suite d'un élément de liste : indentée, ou collée à
        # l'élément sans ligne blanche.
        if ($liste && !$dans_code && $s ne '' && $s !~ /^(?:[-*]|\d+[.)]) /) {
            if (@item && ($ligne =~ /^\s/ || !$apres_vide)) {
                push @item, $s;
                next;
            }
            $ferme_liste->();
        }

        if ($s =~ /^```/) {
            $dans_code = !$dans_code;
            if ($dans_code) {
                $ferme_liste->();
                $vide_para->();
                $ferme_citation->();
                push @sortie, '.SP 0.3v', '.QUOTE', '.CODE',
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
                # Les tabulations deviennent des espaces : groff les
                # rendrait par ses propres taquets, bien plus larges.
                1 while $ligne =~ s/\t+/" " x (length($&) * 8 - length($`) % 8)/e;
                # Les tabulations deviennent des espaces (taquets de 8) :
                # groff les rendrait par ses propres taquets, bien plus larges.
                1 while $ligne =~ s/\t+/' ' x (length($&) * 8 - length($`) % 8)/e;
                (my $code = $ligne) =~ s/\\/\\e/g;
                # Après une fin de phrase (« !! », « cd .. »), troff fond
                # les espaces suivantes en une espace de phrase, que -mom
                # met à zéro : un \& devant l'alignement le préserve.
                $code =~ s/(?<=\S)(  +)/\\&$1/g;
                push @sortie, '\\&' . code($code);
            }
            next;
        }

        if ($s eq '') {
            $vide_para->();
            $ferme_citation->();
            if ($liste) {
                $vide_item->();
                $apres_vide = 1;
            }
            next;
        }

        if ($s =~ /^>(?: (.*))?$/s) {
            $vide_para->();
            if (!$citation) {
                push @sortie, '.BLOCKQUOTE';
                $citation = 1;
            }
            push @cite, $1 if defined $1 && $1 ne '';
            next;
        }

        $ferme_citation->();

        if ($s =~ /^(#{1,3}) (.*)/s) {
            my $niveau = length $1;
            $vide_para->();
            # Polices des titres rétablies par \f[P] : dans la table des
            # matières, le titre est en romain, dans le texte en gras. Pas
            # de gras dans un titre, déjà gras.
            (my $titre = enligne($2 =~ s/\*\*//gr, 'P')) =~ tr/"/'/;
            my $nomme = $niveau == 1 ? ' NAMED ' . $ANCRE . ($titres++ ? $titres : '') : '';
            if ($niveau > $TDM_MAX) {
                push @sortie, '.rn HD_TO_TOC md*vrai', '.als HD_TO_TOC md*pop',
                              qq{.HEADING $niveau$nomme "$titre"},
                              '.rm HD_TO_TOC', '.rn md*vrai HD_TO_TOC';
            } else {
                push @sortie, qq{.HEADING $niveau$nomme "$titre"};
            }
            push @sortie, marques_titre($2);
        } elsif ($s =~ /^---/) {
            $vide_para->();
        } elsif ($s =~ /^\|/) {
            # Les rangées s'accumulent ; le tableau part dans tbl à la
            # première ligne qui n'en est plus une.
            $vide_para->();
            push @tableau, $s;
        } elsif ($s =~ /^(?:([-*])|(\d+)([.)])) (.*)/s
                 # Comme en CommonMark, seule une liste qui commence à 1
                 # interrompt un paragraphe : « (RFC\n5737) et… » reste
                 # du texte.
                 && !(@para && defined $2 && $2 != 1)) {
            $vide_para->();
            $vide_item->();
            my $type = defined $1 ? 'BULLET' : 'DIGIT';
            if ($liste ne $type) {
                $ferme_liste->();
                push @sortie, '.br', '.sp 0.5v',
                              $type eq 'BULLET' ? '.LIST BULLET' : ".LIST DIGIT $3";
                push @sortie, '.RESET_LIST ' . $2 if defined $2 && $2 != 1;
                $liste = $type;
            }
            $apres_vide = 0;
            @item = ($4);
        } else {
            push @para, $s;    # marques résolues sur le paragraphe entier
        }
    }

    $vide_para->();
    $ferme_liste->();
    $vide_tableau->();
    $ferme_citation->();
    return $ENTETE . join("\n", @sortie) . "\n";
}

binmode STDERR, q{:encoding(UTF-8)};
# --index : pose les marques d'index (voir charge_index).
if (@ARGV && $ARGV[0] eq '--index') {
    shift @ARGV;
    (my $outils = $0) =~ s{[^/]*$}{};
    charge_index($outils . 'index.txt');
}
if (@ARGV >= 2 && $ARGV[0] eq '--tdm') {
    shift @ARGV;
    $TDM_MAX = shift @ARGV;
}
if (@ARGV < 1 || @ARGV > 2) {
    print STDERR "usage : $0 [--index] entrée.md [sortie.mom]\n";
    exit 1;
}
my ($entree, $sortie) = @ARGV;
($DOSSIER = $entree) =~ s{/[^/]*$}{} or $DOSSIER = '.';
($ANCRE = $entree) =~ s{.*/|\.md$}{}g;
$ANCRE =~ s/\W/-/g;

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
