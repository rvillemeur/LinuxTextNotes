#!/usr/bin/env perl
# Convertit un brouillon Markdown du livre en source groff -mom.
#
# C'est le premier maillon de la composition du livre (voir outils/compose.sh
# et make livre) : les chapitres sont rédigés en Markdown, et ce script les
# traduit en -mom. L'en-tête qu'il écrit porte toute la mise en page :
# réglages de -mom et quelques macros (md*recto, md*filet...). Les tableaux
# passent par tbl (groff -t), les figures par pic (groff -p).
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

# Géométrie de base (A4) ; --papier la remplace par le format du livre.
# Corps 10,5 pt, interligne 13,5 pt (10,5 + AUTOLEAD 3), donnés après
# .PRINTSTYLE, qui sinon impose ses 12,5 pt.
my $ENTETE = <<'FIN';
.PAPER A4
.PAGE 21c 29.7c 3c 3c 2.5c 2.5c
.PRINTSTYLE TYPESET
.FAMILY T
.PT_SIZE 10.5
.AUTOLEAD 3
.QUOTE_INDENT 1
.BLOCKQUOTE_AUTOLEAD 3
.BLOCKQUOTE_QUAD JUSTIFY
.BLOCKQUOTE_INDENT 1
.PARA_INDENT 0
.PARA_SPACE .5v
.\" Table des matières : la place de quatre chiffres pour le numéro de page,
.\" pour qu'un numéro à trois chiffres ne touche pas les points de conduite
.\" (lu au moment de chaque titre, donc avant START).
.TOC_PADDING 4
.HEADERS OFF
.\" Saut vers une nouvelle page ; dans l'édition papier, vers une page de
.\" droite (impaire), en laissant au besoin une page blanche.
.de md*recto
.  NEWPAGE
..
.HEADING_STYLE 1 SIZE +5 UNDERSCORE .6 6p SPACE_AFTER
.\" Titres de niveau 3 hors de la table des matières : HD_TO_TOC est
.\" remplacé le temps du titre par md*pop, qui ne fait que rendre
.\" l'environnement que -mom a ouvert pour l'entrée.
.de md*pop
.  ev
..
.\" Filet sous un titre de niveau 1 sur deux lignes, que -mom ne sait pas
.\" souligner : il prend la largeur de la plus longue (arguments 1 et 2).
.de md*filet
.  ev md*filet
.  evc 0
.  in 0
.  nf
.  ft B
.  ps +5
.  nr md*l \\w"\\$1"
.  if \\w"\\$2">\\n[md*l] .nr md*l \\w"\\$2"
\v'-27p'\D't .6p'\D'l \\n[md*l]u 0'
.  ev
.  sp -1v
..
.\" Signets du PDF. -mom les tire du texte du titre, échappements compris
.\" (\~ y paraît tel quel), et décale tout d'un niveau sous un signet vide.
.\" md2mom pose avant chaque titre md*signet (texte propre) et
.\" md*signet-niv (partie 1, chapitre 2, section 3…). Sans eux, le niveau
.\" demandé perd le décalage ; un signet sans texte est omis.
.de PDF_BOOKMARK
.  ds md*bm-nm
.  if '\\$1'NAMED' \{\
.    ds md*bm-nm -T \\$2
.    shift 2
.  \}
.  nr md*bm-niv \\$1-1>?1
.  shift
.  ds md*bm-tx \\$*
.  \" Entrée de la table des matières propre au titre (code en CR).
.  if d md*tdm-tx \{\
.    ds $TOC_HEAD_\\n[#LEVEL]_ITEM "\\*[md*tdm-tx]
.    rm md*tdm-tx
.  \}
.  if d md*signet \{\
.    ds md*bm-tx \\*[md*signet]
.    nr md*bm-niv \\n[md*signet-niv]
.    rm md*signet
.  \}
.  \" START pose un signet vide (\\|) pour le titre du document.
.  if '\\*[md*bm-tx]'\\|' .ds md*bm-tx
.  length md*bm-lg \\*[md*bm-tx]
.  if \\n[md*bm-lg] .pdfbookmark \\*[md*bm-nm] \\n[md*bm-niv] \\*[md*bm-tx]
..
.START
.nr md*hym \n[.hym]
.nr md*hys \n[.hys]
FIN

my ($CORPS, $PLOMB)      = (10.5, 3);   # taille et interligne du texte courant
my ($CODE, $PLOMB_CODE)  = (8, 2);    # taille et interligne des blocs de code
my $CODE_INSECABLE = 15;              # un bloc de code jusqu'à 15 lignes ne se coupe pas
my $TABLEAU              = 9;         # taille des rangées de tableau

# Code en ligne, comme en CommonMark : ouvert et fermé par le même nombre
# d'accents graves, pour qu'un code puisse en contenir (`` `commande` ``).
# Une espace collée à chaque bord est retirée.
my $CODE_ENLIGNE = qr/(?<!`)(`+)(?!`)(.+?)(?<!`)\1(?!`)/;
sub contenu_code {
    my ($t) = @_;
    $t =~ s/^ (.*) $/$1/ if $t =~ /[^ ]/;
    return $t;
}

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
    # Une adresse <https://...> peut se couper après une barre ou un point :
    # entière, elle empêche de justifier sa ligne.
    $t =~ s{<(https?://[^>\s]+)>}{'<' . ($1 =~ s{(?<=[/.])(?=[^/])}{\\:}gr) . '>'}ge;
    $t =~ s/<\/?kbd>//gi;
    # Le code d'abord, mis de côté : un * dans `*.log` n'est pas une emphase.
    my @codes;
    $t =~ s/$CODE_ENLIGNE/push @codes, code(contenu_code($2)); "\x{E000}" . $#codes . "\x{E001}"/ge;
    $t =~ s/\*\*((?:[^*]|\*(?!\*))+?)\*\*/\x{E002}$1\x{E003}/g;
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
            # Dans un titre, la famille seule change : le code prend la
            # graisse du titre (gras dans le texte, romain dans la table).
            # Dans la table des matières (T), la police est choisie par son
            # nom (TR) : \F[C] n'y changerait rien, le code est nommé CR.
            $res .= $base eq 'T'
                ? "\\f[CR]\\s[-$ecart]$codes[$1]\\s[+$ecart]\\f[P]"
                : $base eq 'P'
                ? "\\F[C]\\s[-$ecart]$codes[$1]\\s[+$ecart]\\F[]"
                : "\\f[CR]\\s[-$ecart]$codes[$1]\\s[+$ecart]\\f[" . $style->(@marques) . ']';
        } elsif ($morceau eq "\x{E002}" || $morceau eq "\x{E004}") {
            push @marques, $morceau eq "\x{E002}" ? 'B' : 'I';
            $res .= '\f[' . ($base =~ /^[PT]$/ ? $marques[-1] : $style->(@marques)) . ']';
        } elsif ($morceau eq "\x{E003}" || $morceau eq "\x{E005}") {
            pop @marques;
            $res .= '\f[' . ($base =~ /^[PT]$/ ? 'P' : $style->(@marques)) . ']';
        } else {
            # Typographie française : l'espace avant : ; ! ? » et après «
            # ne se coupe pas (espace justifiante insécable, \~).
            $morceau =~ s/ (?=[:;!?\x{BB}])/\\~/g;
            $morceau =~ s/\x{AB} /\x{AB}\\~/g;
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
    my @gras = $t =~ /\*\*((?:[^*]|\*(?!\*))+)\*\*/g;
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
my $paragraphes = 0;
# Niveau de titre le plus bas qui entre dans la table des matières
# (--tdm N ; l'avant-propos n'y met que son titre).
our $TDM_MAX = 2;
# Largeur de la ligne, en pouces : une figure plus large est réduite.
our $LARGEUR = 15 / 2.54;
my $titres = 0;
# Texte et niveau du signet PDF d'un titre (voir PDF_BOOKMARK dans l'en-tête) :
# texte brut, sans échappements. gropdf écrit les octets latin-1 tels
# quels ; œ, — et …, absents du latin-1, passent par un octet de
# substitution qu'outils/signets.pl remplace dans le PDF (codage PDFDoc),
# de même que les crochets, que gropdf espacerait.
my $sous_chapitre = 0;
my $niveau_precedent = 0;
sub signet {
    my ($t, $niveau) = @_;
    my $brut_niveau = $niveau;
    if ($niveau == 1) {
        $sous_chapitre = $t =~ /^Chapitre / ? 1 : 0;
        $niveau = $sous_chapitre ? 2 : 1;
    } else {
        $niveau += $sous_chapitre;
    }
    # Un titre qui saute un niveau (#### sous ##) remonte d'un cran.
    $niveau = $niveau_precedent + 1
        if $brut_niveau > 1 && $niveau > $niveau_precedent + 1;
    $niveau_precedent = $niveau;
    $t =~ s/\[([^\]]*)\]\([^)]*\)/$1/g;
    # Échappements Markdown retirés, sauf dans le code (`\D`).
    my @c;
    $t =~ s/$CODE_ENLIGNE/push @c, contenu_code($2); "\x{E000}$#c\x{E001}"/ge;
    $t =~ s/\*//g;
    $t =~ s/\\([\\`*_{}\[\]()#+.!|-])/$1/g;
    $t =~ s/\x{E000}(\d+)\x{E001}/$c[$1]/g;
    $t =~ s/"/'/g;
    $t =~ s/\\/\\e/g;
    my %sub = ("\x{153}" => "\xA4", "\x{2014}" => "\xA6", "\x{2026}" => "\xAF",
               "[" => "\xB6", "]" => "\xAC");
    $t =~ s/([\x{153}\x{2014}\x{2026}\[\]])/$sub{$1}/g;
    $t =~ s/([^\x00-\x7F])/sprintf "\\[u%04X]", ord $1/ge;
    return (".ds md*signet \"$t", ".nr md*signet-niv $niveau");
}
sub figure {
    my ($legende, $chemin) = @_;
    (my $source = "$DOSSIER/$chemin") =~ s/\.\w+$/.pic/;
    my $teinte = $ENV{MD2MOM_COULEUR};
    if ($teinte) {
        (my $main = $source) =~ s/\.pic$/-couleur.pic/;
        $source = $main, $teinte = 0 if -e $main;
    }
    open my $f, '<:encoding(UTF-8)', $source or do {
        warn "$0 : $source introuvable, figure omise\n";
        return ();
    };
    my $pic = do { local $/; <$f> };
    close $f;
    $pic = teinte_pic($pic) if $teinte;
    $pic = couleurs_pic() . $pic if $ENV{MD2MOM_COULEUR};
    return dessin($pic, $source, $legende);
}

# Version couleur (MD2MOM_COULEUR=1, make livre-couleur). Une figure prend sa
# variante dessinée à la main (x-couleur.pic à côté de x.pic) ; une figure
# qui n'en a pas encore reçoit une teinte d'office : boîtes et cercles sur
# fond bleu pâle, traits et flèches en bleu sombre. Teintes des variantes :
# gris pour le matériel et les cadres, bleu pour l'espace utilisateur, ocre
# pour le noyau et le système, vert pour les sorties et les outils, rouille
# pour ce qui doit ressortir. Les cadres se dessinent avant leur contenu :
# leur fond le recouvrirait.
sub couleurs_pic { return join '', map { ".defcolor $_->[0] rgb $_->[1]\n" }
    [fondbleu => '#dfe9f3'], [traitbleu => '#2b5b84'], [fondocre => '#f6e9cc'],
    [traitocre => '#8c6420'], [fondgris => '#eeeeee'], [traitgris => '#555555'],
    [fondvert => '#e3efdf'], [traitvert => '#3f6e3a'], [rouille => '#a03c22'] }
sub teinte_pic {
    my ($pic) = @_;
    my $dedans = 0;
    my @l;
    for (split /\n/, $pic) {
        $dedans = 1 if /^\.PS/;
        $dedans = 0 if /^\.PE/;
        if ($dedans && !/^\./) {
            s{(^\s*|;\s*|\{\s*)((?:[A-Z]\w*:\s*)?)(box|circle|ellipse)\b(?![^#]*\b(?:invis|invisible|fill|filled|shaded)\b)}
             {$1$2$3 shaded "fondbleu" outline "traitbleu"}g;
            s{(^\s*|;\s*|\{\s*)((?:[A-Z]\w*:\s*)?)(arrow|line|spline|arc)\b(?![^#]*\b(?:outline|outlined|colou?r(?:ed)?)\b)}
             {$1$2$3 outline "traitbleu"}g;
        }
        push @l, $_;
    }
    return join("\n", @l) . "\n";
}

# Compose une source pic (une figure, ou un exemple du texte montré
# dessiné), centrée, avec sa légende s'il y en a une.
sub dessin {
    my ($pic, $source, $legende) = @_;
    my $f;
    # Les schémas ont été dessinés pour Courier (KCR, KCB...) en corps 10 :
    # DejaVu Sans Mono, plus large, déborderait des boîtes.
    $pic =~ s/\\f\[C(R|B|I|BI)\]/\\f[KC$1]/g;
    require File::Temp;
    my $tmp = File::Temp->new(SUFFIX => '.pic');
    binmode $tmp, ':encoding(UTF-8)';
    print $tmp $pic;
    close $tmp;
    my @sortie = `preconv -e utf8 $tmp | pic`;
    die "$0 : pic a échoué sur $source\n" if $?;
    # Trop large : pic réduit le dessin (maxpswid), mais pas le texte, dont
    # on réduit le corps dans la même proportion.
    my $corps = 10;
    # Les étiquettes posées hors des boîtes dépassent du dessin : on garde
    # un demi-pouce de marge.
    my $largeur = $LARGEUR - 0.5;
    my ($l) = map { /^\.PS\s+\S+\s+([\d.]+)/ ? $1 : () } @sortie;
    if (defined $l && $l > $largeur) {
        $corps = sprintf '%.1f', 10 * $largeur / $l;
        open $f, '>:encoding(UTF-8)', $tmp->filename or die;
        print $f $pic =~ s/^(\.PS.*\n)/$1maxpswid = $largeur\n/mr;
        close $f;
        @sortie = `preconv -e utf8 $tmp | pic`;
        die "$0 : pic a échoué sur $source\n" if $?;
    }
    chomp @sortie;
    my @l;
    for (@sortie) {
        next if /^\.lf\b/ || /^\.do if !dP/;
        # -mom impose des extrémités de trait plates (0 setlinecap) : les
        # pointillés de pic, des traits de longueur nulle, disparaîtraient.
        # Les extrémités rondes les rendent visibles.
        if (/^\.PS\s+(\S+)\s+(\S+)/) {
            push @l, '.br', '.sp .5v', ".ne $1+3v", "\\&\\X'ps: exec 1 setlinecap'", '.rs', '.sp -1v', ".in +(\\n[.l]u-$2)/2u",
                     ".ps $corps";
        } elsif (/^\.PE\b/) {
            push @l, '.ps', '.in';
            push @l, '.sp .4v', '.ps 10', '.ft I', '.ad c',
                     protege(enligne($legende, 'I', 1)), '.br', '.ad b', '.ft',
                     '.ps' if defined $legende;
            push @l, '.sp .5v';
        } else {
            push @l, $_;
        }
    }
    return @l;
}

# Rendu d'un exemple ```pic, ```eqn ou ```ms, composé sous sa source. pic
# passe par dessin() ; eqn tourne ici, sur le seul exemple : appliqué au
# livre entier, un « delim $$ » ferait des formules de tous les $ du shell.
# Les lignes de texte d'un exemple eqn sont gardées, sans ses .PP. Un
# document -ms est composé à part, sur une page A6 (outils/rendu-ms.sh),
# incluse réduite et centrée (gropdf, \X'pdf: pdfpic').
our $RENDU_MS_ECHELLE = 0.8;
sub rendu {
    my ($langage, @l) = @_;
    return dessin(join("\n", @l) . "\n", "un exemple $langage") if $langage eq 'pic';
    return rendu_ms(@l) if $langage eq 'ms';
    my $eqn = join "\n", grep { !/^\.PP\b/ } @l;
    $eqn .= "\n.EQ\ndelim off\n.EN" if $eqn =~ /^delim (?!off)/m;
    require File::Temp;
    my $tmp = File::Temp->new(SUFFIX => '.eqn');
    binmode $tmp, ':encoding(UTF-8)';
    print $tmp "$eqn\n";
    close $tmp;
    my @sortie = `preconv -e utf8 $tmp | eqn -Tpdf`;
    die "$0 : eqn a échoué sur un exemple\n" if $?;
    chomp @sortie;
    return '.br', '.sp .3v', grep({ !/^\.lf\b/ } @sortie), '.br', '.sp .5v';
}

sub rendu_ms {
    my @l = @_;
    require Digest::MD5;
    require Encode;
    require File::Temp;
    my $src = join("\n", @l) . "\n";
    mkdir '.rendus';
    my $pdf = '.rendus/ms-' . Digest::MD5::md5_hex(Encode::encode('UTF-8', $src)) . '.pdf';
    my $tmp = File::Temp->new(SUFFIX => '.ms');
    binmode $tmp, ':encoding(UTF-8)';
    print $tmp $src;
    close $tmp;
    (my $outils = $0) =~ s{[^/]*$}{};
    system("${outils}rendu-ms.sh", $tmp->filename, $pdf) == 0
        or die "$0 : groff -ms a échoué sur un exemple\n";
    # A6 : 10,5 × 14,8 cm, réduit.
    my ($l, $h) = map { sprintf '%.2fc', $_ * $RENDU_MS_ECHELLE } 10.5, 14.8;
    return '.br', '.sp .5v', ".nr md*ms-l (u;$l)", ".nr md*ms-h (u;$h)",
           '.ne \\n[md*ms-h]u+1v',
           "\\h'(\\n[.l]u-\\n[.i]u-\\n[md*ms-l]u)/2u'\\X'pdf: pdfpic $pdf -L \\n[md*ms-l]z \\n[md*ms-h]z'",
           '.br', '.sp \\n[md*ms-h]u', '.sp .5v';
}

# Une ligne de code plus longue que la ligne de texte est coupée. Un
# commentaire aligné (« commande   # commentaire ») se rapproche de la
# commande, ou passe à la ligne suivante, à sa colonne si possible ; une
# commande trop longue se coupe à la dernière espace et continue sur la
# ligne suivante, en retrait, derrière une flèche ↪.
sub coupe_code {
    my ($ligne) = @_;
    # Chasse de DejaVu Sans Mono : 0,602 cadratin.
    my $max = int($LARGEUR * 72 / ($CODE * 0.602));
    return $ligne if length $ligne <= $max;
    if ($ligne =~ /^(.*?\S)(\s{2,})(# .*)$/) {
        my ($commande, $blanc, $comm) = ($1, $2, $3);
        return "$commande  $comm" if length("$commande  $comm") <= $max;
        if (length $commande <= $max) {
            my $col = length($commande) + length($blanc);
            $col = $max - length $comm if $col + length $comm > $max;
            $col = 0 if $col < 0;
            return $commande, (' ' x $col) . $comm;
        }
    }
    my ($retrait) = $ligne =~ /^(\s*)/;
    my @l;
    while (length $ligne > $max) {
        my $p = rindex($ligne, ' ', $max);
        $p = $max if $p <= length($retrait) + 4;
        push @l, substr($ligne, 0, $p) =~ s/\s+$//r;
        $ligne = "$retrait  ↪ " . substr($ligne, $p) =~ s/^\s+//r;
    }
    return @l, $ligne;
}

# Colorisation syntaxique des blocs de code. MD2MOM_CODE vaut
# « couleur » (teintes, commentaires en italique) ou « relief » (monochrome :
# mots-clés en gras, commentaires en italique) ; absente, le code reste uni.
# GNU source-highlight découpe le bloc (déjà coupé à la largeur de la ligne)
# en éléments, marqués par des caractères de contrôle que l'on traduit
# ensuite en escapes groff.
my %LANGAGE = (bash => 'sh', sh => 'sh', awk => 'awk', make => 'makefile',
               sql => 'sql', json => 'json', html => 'html', vim => 'vim', m4 => 'm4');
my %TEINTE = (kw => '#1f4e8c', ty => '#1f4e8c', fn => '#1f4e8c', pp => '#2e6b30',
              st => '#8a3b12', sp => '#8a3b12', va => '#6a2c91', nb => '#2e6b30',
              cm => '#5f6b66');
my $DIR_SH = do { (my $d = __FILE__) =~ s{[^/]*$}{}; $d . 'coloration' };
sub colorise {
    my ($langage, @lignes) = @_;
    my $mode = $ENV{MD2MOM_CODE} // '';
    my @texte = map { $_ // '' } @lignes;
    my @marque = @texte;
    # Une session (lignes « $ commande » suivies de leur sortie) : seules les
    # commandes sont colorées, comme du shell, que le bloc soit marqué ou non.
    my $session = grep { /^\$ / } @texte;
    my $lang = $session ? 'sh' : ($langage // '');
    my @choix = $session ? grep { $texte[$_] =~ /^\$ / } 0 .. $#texte : 0 .. $#texte;
    if ($mode && $LANGAGE{$lang}) {
        $langage = $lang;
        require IPC::Open2;
        # Une définition propre au livre (outils/coloration/x.lang) passe
        # avant celle de source-highlight.
        my $def = "$DIR_SH/$LANGAGE{$langage}.lang";
        my $pid = IPC::Open2::open2(my $lit, my $ecrit, 'source-highlight',
            (-f $def ? "--lang-def=$def" : "--src-lang=$LANGAGE{$langage}"),
            "--outlang-def=$DIR_SH/marques.outlang",
            "--style-file=$DIR_SH/classes.style");
        binmode $ecrit, ':encoding(UTF-8)';
        binmode $lit, ':encoding(UTF-8)';
        print $ecrit "$_\n" for map { $texte[$_] =~ s/^\$ //r } @choix;
        close $ecrit;
        my @r = <$lit>;
        waitpid $pid, 0;
        chomp @r;
        @marque[@choix] = map { $session ? "\$ $_" : $_ } @r if @r == @choix;
    }
    my @l;
    push @l, map { ".defcolor md*$_ rgb $TEINTE{$_}" } sort keys %TEINTE
        if $mode eq 'couleur';
    for my $i (0 .. $#lignes) {
        if (!defined $lignes[$i]) { push @l, '.SP 0.5v'; next; }
        (my $c = $marque[$i]) =~ s/\\/\\e/g;
        $c = code($c);
        # Après une fin de phrase (« !! », « cd .. »), troff fond les
        # espaces suivantes en une espace de phrase, que -mom met à zéro :
        # un \& devant l'alignement le préserve.
        $c =~ s/(?<=\S)(  +)/\\&$1/g;
        $c =~ s{\x01(\w+)\x02(.*?)\x03}{ habille($mode, $1, $2) }ge;
        $c =~ s/[\x01-\x03]//g;
        push @l, '\\&' . $c;
    }
    return @l;
}
sub habille {
    my ($mode, $classe, $t) = @_;
    my $police = $classe eq 'cm' ? 'CI' : ($mode eq 'relief' && $classe eq 'kw') ? 'CB' : '';
    my $teinte = $mode eq 'couleur' && $TEINTE{$classe} ? "md*$classe" : '';
    my ($a, $b) = ('', '');
    ($a, $b) = ("\\f[$police]", '\\f[CR]') if $police;
    ($a, $b) = ("$a\\m[$teinte]", "\\m[]$b") if $teinte;
    return "$a$t$b";
}

# Un titre plus long que la ligne se coupe en deux lignes, la première la
# plus courte possible sans être plus courte que la seconde. Chasse moyenne
# d'un caractère en Times gras : 8 points au niveau 1, 6,3 au niveau 2.
sub deux_lignes {
    my ($titre, $niveau) = @_;
    return $titre if $niveau > 2;
    my $max = int($LARGEUR * 72 / ($niveau == 1 ? 8 : 6.3));
    return $titre if length $titre <= $max;
    for my $p (grep { substr($titre, $_, 1) eq ' ' } 0 .. length($titre) - 1) {
        my ($a, $b) = (substr($titre, 0, $p), substr($titre, $p + 1));
        return ($a, $b) if length $a >= length $b;
    }
    return $titre;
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
    # Seule la colonne au texte le plus long, élastique, reçoit des blocs
    # T{ T}. Un <br> ailleurs ouvre une rangée de suite : un bloc T{ T}
    # dans une colonne fixe fait déborder les calculs de tbl.
    my ($elastique, $plus_long) = ($n - 1, 0);
    for my $i (0 .. $n - 1) {
        for (@corps[1 .. $#corps]) {
            my $l = length($_->[$i] // '');
            ($elastique, $plus_long) = ($i, $l) if $l > $plus_long;
        }
    }
    my $cellule = sub {
        my ($t, $elastique, $base) = @_;
        $t = protege(enligne($t, $base, $TABLEAU - $CODE));
        return $elastique && length($t) > 30 ? "T{\n$t\nT}" : $t;
    };
    my $rangees = sub {
        my ($r, $base) = @_;
        my @col = map { [split /\s*<br\s*\/?>\s*/i, $r->[$_] // ''] } 0 .. $n - 1;
        my $h = 1;
        for (@col) { $h = @$_ if @$_ > $h }
        return map {
            my $i = $_;
            join "\t", map { $cellule->($col[$_][$i] // '', $_ == $elastique, $base) } 0 .. $n - 1;
        } 0 .. $h - 1;
    };
    my @f_tete = map { $_ eq 'l' ? 'lb' : "${_}b" } @aligne[0 .. $n - 1];
    my @f_corps = @aligne[0 .. $n - 1];
    $f_tete[$elastique] .= 'x';
    $f_corps[$elastique] .= 'x';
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
    # Les lignes d'un bloc T{ T} appartiennent à la rangée qui l'ouvre,
    # comptée pour deux : son texte peut passer sur deux lignes.
    my ($rangs, $bloc) = (0, 0);
    for (@t[8 .. $#t]) {
        if ($bloc) { $bloc = 0 if /^T\}/; next }
        $rangs++ unless /^[._]/;
        ($bloc, $rangs) = (1, $rangs + 1) if /T\{$/;
    }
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
    my ($dans_code, $banniere, $note, $citation, $code_cite) = (0, 0, 0, 0, 0);
    my ($rendu, @bloc);
    my ($langage_code, @lignes_code, $debut_code);
    # Liste en cours : '' ou le type d'énumérateur de -mom (BULLET, DIGIT).
    # Un élément s'étend sur ses lignes de suite ; une ligne blanche suivie
    # d'un nouvel élément prolonge la liste, toute autre ligne la ferme.
    my ($liste, $apres_vide) = ('', 0);
    # Texte brut du dernier paragraphe : un intertitre en gras
    # (« **Marquer** ») reste avec le tableau qu'il introduit.
    my $dernier_para = '';

    my $vide_para = sub {
        if (@para) {
            my $texte = join(' ', @para);
            $dernier_para = $texte;
            if ($texte =~ /^!\[(.*)\]\(([^)]+)\)$/s) {
                push @sortie, figure($1, $2);
            } else {
                # .ne 2v : pas de première ligne seule en bas de page. Les
                # marques PP (début, fin) servent à outils/veuves.pl, qui
                # repère les dernières lignes seules en haut de page.
                my $id = "$ANCRE-" . ++$paragraphes;
                push @sortie, '.PP', '.ne 2v',
                              qq{.tm1 "PP $id D \\n% \\n[nl] \\n[.t] \\n[.v]},
                              texte($texte), '.br', qq{.tm1 "PP $id F \\n% \\n[nl]};
            }
            @para = ();
        }
    };
    # Un titre suivi d'un paragraphe court (deux lignes au plus), puis d'un
    # bloc qui ne se coupe pas (code, tableau), resterait seul en bas de
    # page avec ce paragraphe si le bloc passait à la page suivante : la
    # réserve du bloc remonte alors jusqu'au titre. Rend la nouvelle
    # position de la réserve et le nombre de lignes à y ajouter.
    my $remonte_titre = sub {
        my ($at) = @_;
        my ($h) = grep { $sortie[$_] =~ /^\.HEADING / } reverse 0 .. $at - 1;
        return unless defined $h && $h >= $at - 40;
        my @entre = @sortie[$h + 1 .. $at - 1];
        return if grep { /^\./ && !/^\.(?:PP|ne 2v|tm1|nr md\*ix|br|rm HD_TO_TOC|rn md\*vrai HD_TO_TOC)(?:\s|$)/ } @entre;
        # Longueur de chaque paragraphe (les marques d'index coupent son texte
        # en plusieurs lignes de source), puis nombre de lignes composées,
        # à 95 caractères la ligne.
        my @textes;
        for (@entre) {
            if ($_ eq '.PP') { push @textes, 0 }
            elsif (!/^\./ && @textes) {
                $textes[-1] += length s/\\(?:[fFs]\[[^\]]*\]|s[-+]?[\d.]+|\[[^\]]*\]|.)//gr;
            }
        }
        @textes = grep { $_ } @textes;
        return unless @textes;
        my $lignes = 0;
        $lignes += 1 + int($_ / 95) for @textes;
        # Une annonce (« … : ») de trois lignes reste aussi avec son titre.
        my ($fin) = grep { !/^\./ } reverse @entre;
        return if $lignes > (($fin // '') =~ /:\s*$/ ? 3 : 2);
        # Un titre de section (niveau 2) prend plus de place qu'un intertitre.
        my $titre = $sortie[$h] =~ /^\.HEADING [12] / ? 6 : 4;
        my $i = $h;
        $i-- while $i > 0 && $sortie[$i - 1] =~ /^\.(?:rn HD_TO_TOC|als HD_TO_TOC|ne |ds md\*signet|nr md\*signet-niv)/;
        return ($i, $titre + $lignes + @textes);
    };
    my $vide_tableau = sub {
        return unless @tableau;
        my @t = tableau(@tableau);
        # Une phrase qui annonce le tableau (« … : »), ou un intertitre en
        # gras en tête de paragraphe (« **Marquer** »), reste avec lui : la
        # réservation .ne remonte avant son paragraphe, et avant le titre
        # qui précède directement le paragraphe ou le tableau, pour que ce
        # titre ne reste pas seul en bas de page.
        my ($ne) = grep { $t[$_] =~ /^\.ne \d+v$/ } 0 .. $#t;
        return push(@sortie, @t), @tableau = () unless defined $ne;
        my ($n) = $t[$ne] =~ /(\d+)/;
        my $at = @sortie;
        my ($pp) = grep { $sortie[$_] eq '.PP' } reverse 0 .. $#sortie;
        if (defined $pp && $pp >= $#sortie - 12
            && ((grep { !/^\./ } @sortie[$pp + 1 .. $#sortie])[-1] =~ /:\s*$/
                || ($dernier_para =~ /^\*\*/ && length($dernier_para) <= 200))
            && !grep { /^\.(?!tm1|nr md\*ix|ne 2v|br$)/ } @sortie[$pp + 1 .. $#sortie]) {
            ($at, $n) = ($pp, $n + 3);
        }
        my $i = $at;
        $i-- while $i > 0 && $sortie[$i - 1] =~ /^\.(?:tm1|nr md\*ix|rm HD_TO_TOC|rn md\*vrai)/;
        if ($i > 0 && $sortie[$i - 1] =~ /^\.HEADING /) {
            $i--;
            $i-- while $i > 0 && $sortie[$i - 1] =~ /^\.(?:rn HD_TO_TOC|als HD_TO_TOC|ne )/;
            ($at, $n) = ($i, $n + 4);
        } elsif (my ($t, $plus) = $remonte_titre->($at)) {
            ($at, $n) = ($t, $n + $plus);
        }
        if ($at < @sortie) {
            splice @sortie, $at, 0, ".ne ${n}v";
            splice @t, $ne, 1;
        }
        push @sortie, @t;
        @tableau = ();
    };
    my $ferme_citation = sub {
        if ($citation) {
            # Les marques sont résolues sur la note entière, comme pour un
            # paragraphe : un italique peut enjamber deux lignes.
            push @sortie, texte(join(' ', @cite)) if @cite;
            push @sortie, '.BLOCKQUOTE OFF';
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
            # Un bloc ```pic ou ```eqn est un exemple : sa source est
            # suivie de son rendu.
            if ($dans_code) {
                ($rendu) = $s =~ /^```(pic|eqn|ms)\s*$/;
                @bloc = ();
                ($langage_code) = $s =~ /^```(\w+)/;
                @lignes_code = ();
            }
            if ($dans_code) {
                $ferme_liste->();
                $vide_para->();
                $ferme_citation->();
                $debut_code = @sortie;
                push @sortie, '.SP 0.3v', '.QUOTE', '.CODE',
                              ".PT_SIZE $CODE", ".AUTOLEAD $PLOMB_CODE";
            } else {
                push @sortie, colorise($langage_code, @lignes_code);
                # Un bloc court, ou un schéma en traits de boîte (├─┐), ne se
                # coupe pas entre deux pages ; un bloc long garde au moins ses
                # quatre premières lignes ensemble (jamais un en-tête seul en
                # bas de page). La réserve se fait avant .QUOTE, que -mom
                # compose dans une diversion.
                my $n = @lignes_code;
                $n = 4 if $n > $CODE_INSECABLE
                    && !grep { defined && /[\x{2500}-\x{257F}]/ } @lignes_code;
                # Comme pour un tableau, une phrase d'annonce (« … : »), un
                # intertitre en gras ou un titre qui précède directement le
                # bloc reste avec lui : la réserve remonte avant eux, et
                # compte leur hauteur en plus de celle du bloc.
                my ($at, $v) = ($debut_code, 0);
                my ($pp) = grep { $sortie[$_] eq '.PP' } reverse 0 .. $at - 1;
                if (defined $pp && $pp >= $at - 13
                    && ((grep { !/^\./ } @sortie[$pp + 1 .. $at - 1])[-1] // '') =~ /:\s*$/
                    && length($dernier_para) <= 200
                    && !grep { /^\.(?!tm1|nr md\*ix|ne 2v|br$)/ } @sortie[$pp + 1 .. $at - 1]) {
                    ($at, $v) = ($pp, 3);
                }
                my $i = $at;
                $i-- while $i > 0 && $sortie[$i - 1] =~ /^\.(?:tm1|nr md\*ix|rm HD_TO_TOC|rn md\*vrai)/;
                if ($i > 0 && $sortie[$i - 1] =~ /^\.HEADING /) {
                    $i--;
                    $i-- while $i > 0 && $sortie[$i - 1] =~ /^\.(?:rn HD_TO_TOC|als HD_TO_TOC|ne )/;
                    ($at, $v) = ($i, $v + 4);
                } elsif (my ($t, $plus) = $remonte_titre->($at)) {
                    ($at, $v) = ($t, $v + $plus);
                }
                my $ne = ".ne " . ($n * ($PLOMB_CODE + $CODE) + 12) . "p" . ($v ? "+${v}v" : '');
                splice @sortie, $at, 0, $ne;
                push @sortie, ".PT_SIZE $CORPS", ".AUTOLEAD $PLOMB",
                              '.CODE OFF', '.QUOTE OFF';
                push @sortie, rendu($rendu, @bloc) if $rendu;
                $rendu = undef;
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

        push @bloc, $ligne if $dans_code;
        if ($dans_code) {
            if ($s eq '') {
                push @lignes_code, undef;
            } else {
                # Les tabulations deviennent des espaces (taquets de 8) :
                # groff les rendrait par ses propres taquets, bien plus larges.
                1 while $ligne =~ s/\t+/' ' x (length($&) * 8 - length($`) % 8)/e;
                push @lignes_code, coupe_code($ligne);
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
            # Un bloc de code dans une note : lignes sans remplissage, en
            # chasse fixe, entre le texte qui précède et celui qui suit.
            my $l = $1 // '';
            if ($l =~ /^```/) {
                if ($code_cite) {
                    push @sortie, '.fi', '.sp .3v';
                } else {
                    push @sortie, texte(join(' ', @cite)) if @cite;
                    @cite = ();
                    push @sortie, '.br', '.sp .3v', '.nf';
                }
                $code_cite = !$code_cite;
                next;
            }
            if ($code_cite) {
                1 while $l =~ s/\t+/' ' x (length($&) * 8 - length($`) % 8)/e;
                (my $c = $l) =~ s/\\/\\e/g;
                $c =~ s/(?<=\S)(  +)/\\&$1/g;
                my $e = $CORPS - $CODE;
                # Les guillemets droits restent droits (-mom les courbe).
                $c = code($c) =~ s/"/\\[dq]/gr;
                push @sortie, "\\&\\f[CR]\\s[-$e]$c\\s[+$e]\\f[P]";
                next;
            }
            push @cite, $l if $l ne '';
            next;
        }

        $ferme_citation->();

        if ($s =~ /^(#{1,4}) (.*)/s) {
            my $niveau = length $1;
            my $brut = $2;
            $vide_para->();
            # Polices des titres rétablies par \f[P] : dans la table des
            # matières, le titre est en romain, dans le texte en gras. Pas
            # de gras dans un titre, déjà gras.
            (my $titre = enligne($2 =~ s/\*\*//gr, 'P')) =~ tr/"/'/;
            my $nomme = $niveau == 1 ? ' NAMED ' . $ANCRE . ($titres++ ? $titres : '') : '';
            # Un titre de section ne reste pas seul en bas de page : il
            # passe à la suivante s'il n'a pas la place de deux lignes après.
            # Si le titre précédent n'est suivi que d'une phrase courte, la
            # réservation de ce titre-là grandit pour garder les deux.
            if ($niveau > 1) {
                my ($k) = grep { $sortie[$_] =~ /^\.ne (?!2v)\d+v$/ } reverse 0 .. $#sortie;
                my @apres = defined $k ? @sortie[$k + 1 .. $#sortie] : ();
                my @textes = grep { !/^\./ } @apres;
                if (defined $k && $k >= $#sortie - 14 && grep({ /^\.HEADING / } @apres)
                    && @textes <= 1 && length(join '', @textes) < 200
                    && !grep { /^\.(?!HEADING|PP|ds md\*signet|nr md\*signet|ds md\*tdm-tx|tm1|nr md\*ix|rn |als |rm HD_TO_TOC|ne 2v|br$)/ } @apres) {
                    my ($n) = $sortie[$k] =~ /(\d+)/;
                    $sortie[$k] = '.ne ' . ($n + 6) . 'v';
                } else {
                    push @sortie, '.ne 7v';
                }
            }
            push @sortie, signet($brut, $niveau);
            # Un titre qui contient du code a sa propre entrée dans la table
            # des matières, où le code doit être nommé CR (voir enligne).
            my $source = $2 =~ s/\*\*//gr;
            if ($niveau <= $TDM_MAX && index($source, "`") >= 0) {
                (my $tdm = enligne($source, 'T')) =~ tr/"/'/;
                push @sortie, qq{.ds md*tdm-tx "$tdm};
            }
            if ($niveau > $TDM_MAX) {
                push @sortie, '.rn HD_TO_TOC md*vrai', '.als HD_TO_TOC md*pop',
                              qq{.HEADING $niveau$nomme "$titre"},
                              '.rm HD_TO_TOC', '.rn md*vrai HD_TO_TOC';
            } elsif ((my @lignes = deux_lignes($2 =~ s/\*\*//gr, $niveau)) == 2) {
                # Titre trop long pour une ligne, que -mom ne coupe pas.
                my @t = map { (my $t = enligne($_, 'P')) =~ tr/"/'/; $t } @lignes;
                if ($niveau == 1) {
                    push @sortie, '.HEADING_STYLE 1 NO_UNDERSCORE',
                                  qq{.HEADING $niveau$nomme "$t[0]" "$t[1]"},
                                  qq{.md*filet "$t[0]" "$t[1]"},
                                  '.HEADING_STYLE 1 UNDERSCORE .6 6p';
                } else {
                    push @sortie, qq{.HEADING $niveau$nomme "$t[0]" "$t[1]"};
                }
            } else {
                push @sortie, qq{.HEADING $niveau$nomme "$titre"};
            }
            push @sortie, marques_titre($2);
        } elsif ($s =~ /^---/) {
            $vide_para->();
        } elsif ($s =~ /^\|/ && (!@para || @tableau)) {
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
# Options, dans n'importe quel ordre :
#   --index   pose les marques d'index (voir charge_index) ;
#   --papier  édition imprimée, 17,8 × 25,4 cm (Executive), marges
#             alternées (intérieure plus large), chaque partie et chapitre en page de droite ;
#   --tdm N   niveau de titre le plus bas dans la table des matières.
while (@ARGV && $ARGV[0] =~ /^--/) {
  my $option = shift @ARGV;
  if ($option eq '--index') {
    (my $outils = $0) =~ s{[^/]*$}{};
    charge_index($outils . 'index.txt');
  } elsif ($option eq '--papier') {
    # Après .PRINTSTYLE, qui rétablit sinon la largeur de page par défaut.
    $ENTETE =~ s{^\.PAPER A4\n\.PAGE .*\n}{}m;
    $LARGEUR = 13.5 / 2.54;
    $ENTETE =~ s{^(\.PRINTSTYLE TYPESET\n)}{$1.PAGEWIDTH 17.8c\n.PAGELENGTH 25.4c\n.PAGE 17.8c 25.4c 2.6c 1.7c 2c 2.2c\n.RECTO_VERSO\n}m;
    # md*decalage : parité du nombre de pages de la table des matières,
    # que pdfmom insère ensuite après l'avant-propos (voir compose.sh).
    # Si la page en cours est encore vide (le texte précédent a fini en bas
    # de page), c'est la parité de la page précédente qui compte.
    $ENTETE =~ s{^\.  NEWPAGE$}{.  br
.  ie \\\\n[nl]>\\\\n[#T_MARGIN] \\\\{\\\\
.    if (\\\\n%+\\\\n[md*decalage])%2 .BLANKPAGE 1
.    NEWPAGE
.  \\\\}
.  el .if !(\\\\n%+\\\\n[md*decalage])%2 \\\\{\\\\
\\\\&
.    NEWPAGE
.  \\\\}}m;
    # -mom réémet le format de page à .START : on fixe celui de gropdf après.
    $ENTETE =~ s{^\.START\n}{.START\n\\X'papersize=17.8c,25.4c'\\c\n}m;
  } elsif ($option eq '--tdm') {
    $TDM_MAX = shift @ARGV;
  } else {
    die "$0 : option inconnue : $option\n";
  }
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
