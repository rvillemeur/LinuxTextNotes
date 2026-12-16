#!/usr/bin/env perl
# Compose la version HTML du livre, prête pour un site Jekyll (GitHub
# Pages) : une page par fichier Markdown (avant-propos, parties, chapitres,
# conclusion), un sommaire, la bibliographie, les figures en SVG et une
# feuille de style.
#
# La chaîne reste celle du livre imprimé, à la sortie près :
#   - le texte passe par pandoc (Markdown vers fragment HTML) ;
#   - chaque figure pic est composée seule par groff, comme dans le livre
#     (mêmes polices, voir outils/polices.sh), recadrée par gs puis
#     convertie en SVG par pdftocairo ; la variante x-couleur.pic est
#     préférée quand elle existe ;
#   - les exemples ```pic, ```eqn et ```ms sont suivis de leur rendu, comme dans
#     le livre ;
#   - le code est coloré par GNU source-highlight (classes CSS) ; dans une
#     session « $ commande », seules les commandes sont colorées ;
#   - la typographie française (espace insécable avant : ; ! ? » et après «)
#     est posée sur le HTML, hors du code.
# Comme pour le PDF, la bannière « Brouillon » et les notes de production
# sont écartées.
#
# Chaque page porte un en-tête Jekyll (layout: page, permalink explicite,
# le blog utilisant « permalink: pretty ») ; son contenu est protégé de
# Liquid par {% raw %}. Les liens entre pages et vers les figures sont
# relatifs : le dossier se copie tel quel sous le chemin choisi.
#
# usage : outils/site.pl DOSSIER CHEMIN fichier.md...
#   DOSSIER  dossier de sortie (créé), par exemple site/livre
#   CHEMIN   chemin du livre sur le site, par exemple /livre

use strict;
use warnings;
use utf8;
use File::Basename qw(basename dirname);
use File::Path qw(make_path);
use File::Temp qw(tempfile tempdir);
use Cwd qw(abs_path);

binmode STDOUT, ':encoding(UTF-8)';
binmode STDERR, ':encoding(UTF-8)';

my ($SORTIE, $CHEMIN, @SOURCES) = @ARGV;
die "usage : $0 DOSSIER CHEMIN fichier.md...\n" unless @SOURCES;
$CHEMIN =~ s{/$}{};
my $RACINE = abs_path(dirname($0) . '/..');
my $POLICES = "$RACINE/polices";
make_path("$SORTIE/figures");
my $TMP = tempdir(CLEANUP => 1);

my $TITRE_LIVRE = "L'environnement texte sous Linux";
my $SOUS_TITRE  = "Bash, terminal et ligne de commande. Plus de cinquante ans au compteur, toujours d'actualité à l'heure de l'IA";
my $AUTEUR      = 'Renaud de Villemeur';
my $DEPOT       = 'https://github.com/rvillemeur/LinuxTextNotes';

# Extensions de pandoc retirées : le livre est plein de $ (shell), de ~ et
# de ^, de @ et de lignes commençant par « : », qui ne sont ni des formules,
# ni des indices, ni des citations, ni des listes de définitions.
my $PANDOC = 'markdown+smart-tex_math_dollars-raw_tex-subscript-superscript'
           . '-citations-example_lists-definition_lists-yaml_metadata_block'
           . '-implicit_figures-pandoc_title_block';

# Langages des blocs de code, vers ceux de source-highlight.
my %LANGAGE = (bash => 'sh', sh => 'sh', awk => 'awk', m4 => 'm4',
               make => 'makefile', sql => 'sql', json => 'json',
               html => 'html', vim => 'vim', elisp => 'lisp', lisp => 'lisp', m4 => 'm4');

sub lire {
    my ($f) = @_;
    open my $h, '<:encoding(UTF-8)', $f or die "$0 : $f : $!\n";
    local $/;
    return scalar <$h>;
}

sub ecrire {
    my ($f, $t) = @_;
    open my $h, '>:encoding(UTF-8)', $f or die "$0 : $f : $!\n";
    print $h $t;
    close $h;
}

sub echappe {
    my ($t) = @_;
    $t =~ s/&/&amp;/g;
    $t =~ s/</&lt;/g;
    $t =~ s/>/&gt;/g;
    $t =~ s/"/&quot;/g;
    return $t;
}

# Titre de niveau 1 d'un fichier, sans marques Markdown.
sub titre {
    my ($md) = @_;
    my ($t) = $md =~ /^# (.+)$/m;
    $t //= '';
    $t =~ s/`([^`]*)`/$1/g;
    $t =~ s/\*//g;
    return $t;
}

# Titre en HTML : le code reste du code.
sub titre_html {
    my ($t) = @_;
    my @p = split /(`[^`]*`)/, $t;
    return join '', map { /^`(.*)`$/ ? '<code>' . echappe($1) . '</code>' : echappe(s/\*//gr) } @p;
}

# ---------------------------------------------------------------- figures

# Compose une source groff (pic, eqn) seule, recadre la page sur le dessin
# et écrit le SVG. Renvoie la largeur en points, ou undef en cas d'échec.
sub svg {
    my ($source, $preproc, $nom) = @_;
    # Les schémas ont été dessinés pour Courier : DejaVu Sans Mono, comme
    # dans le livre (voir dessin() dans md2mom.pl).
    $source =~ s/\\f\[C(R|B|I|BI)\]/\\f[KC$1]/g;
    my $src = "$TMP/$nom.groff";
    ecrire($src, $source);
    my $pdf = "$TMP/$nom.pdf";
    system("preconv -e utf8 '$src' | groff $preproc -Tpdf -F '$POLICES' -P-e -P-p40c,40c > '$pdf' 2>'$TMP/$nom.log'") == 0
        or do { warn "$0 : groff a échoué pour $nom\n"; return };
    my $bb = `gs -q -dNOPAUSE -dBATCH -sDEVICE=bbox '$pdf' 2>&1`;
    my ($x0, $y0, $x1, $y1) = $bb =~ /HiResBoundingBox:\s+(\S+)\s+(\S+)\s+(\S+)\s+(\S+)/
        or do { warn "$0 : figure vide : $nom\n"; return };
    my $m = 3;    # marge, en points
    my ($l, $h) = ($x1 - $x0 + 2 * $m, $y1 - $y0 + 2 * $m);
    my ($dx, $dy) = ($m - $x0, $m - $y0);
    system('gs', '-q', '-dNOPAUSE', '-dBATCH', '-sDEVICE=pdfwrite',
           "-dDEVICEWIDTHPOINTS=$l", "-dDEVICEHEIGHTPOINTS=$h", '-dFIXEDMEDIA',
           '-o', "$TMP/$nom-cadre.pdf",
           '-c', "<</PageOffset [$dx $dy]>> setpagedevice", '-f', $pdf) == 0
        or do { warn "$0 : gs a échoué pour $nom\n"; return };
    system('pdftocairo', '-svg', "$TMP/$nom-cadre.pdf", "$SORTIE/figures/$nom.svg") == 0
        or do { warn "$0 : pdftocairo a échoué pour $nom\n"; return };
    return $l;
}

# Teintes des variantes x-couleur.pic : les mêmes que couleurs_pic() dans
# md2mom.pl (gris pour le matériel et les cadres, bleu pour l'espace
# utilisateur, ocre pour le noyau, vert pour les sorties, rouille pour
# l'accent).
sub couleurs_pic { return join '', map { ".defcolor $_->[0] rgb $_->[1]\n" }
    [fondbleu => '#dfe9f3'], [traitbleu => '#2b5b84'], [fondocre => '#f6e9cc'],
    [traitocre => '#8c6420'], [fondgris => '#eeeeee'], [traitgris => '#555555'],
    [fondvert => '#e3efdf'], [traitvert => '#3f6e3a'], [rouille => "#a03c22"] }

sub balise_figure {
    my ($nom, $largeur, $legende) = @_;
    my $alt = echappe($legende // '');
    # Un peu plus grande que nature (1 pt = 4/3 px, × 1,25) : le texte des
    # schémas, en corps 10, serait petit à l'écran. La feuille de style la
    # réduit si l'écran est plus étroit.
    my $px = int($largeur * 4 / 3 * 1.25 + .5);
    my $html = qq{<figure class="figure"><img src="figures/$nom.svg" alt="$alt" style="width:${px}px">};
    $html .= "<figcaption>$alt</figcaption>" if defined $legende && $legende ne '';
    return "$html</figure>";
}

# Figure du texte : ![légende](assets/x.png) → assets/x-couleur.pic ou x.pic.
sub figure {
    my ($dossier, $legende, $chemin) = @_;
    (my $base = "$dossier/$chemin") =~ s/\.\w+$//;
    my ($pic) = grep { -f } ("$base-couleur.pic", "$base.pic");
    unless ($pic) {
        warn "$0 : $base.pic introuvable, figure omise\n";
        return '';
    }
    my $nom = basename($base);
    my $l = svg(couleurs_pic() . lire($pic), '-p', $nom) or return '';
    $legende =~ s/\s+/ /g;
    return balise_figure($nom, $l, $legende);
}

# Rendu d'un exemple ```pic ou ```eqn, comme dans le livre.
my $exemples = 0;
sub rendu {
    my ($langage, $page, @l) = @_;
    my $nom = sprintf '%s-exemple-%d', $page, ++$exemples;
    my $src;
    if ($langage eq 'ms') {
        # Un document -ms : sa page entière, bordée, comme dans le livre
        # (outils/rendu-ms.sh), réduite à 0,8 comme dans le livre.
        ecrire("$TMP/$nom.ms", join("\n", @l) . "\n");
        system("$RACINE/outils/rendu-ms.sh", "$TMP/$nom.ms", "$TMP/$nom.pdf") == 0
            && system('pdftocairo', '-svg', "$TMP/$nom.pdf", "$SORTIE/figures/$nom.svg") == 0
            or do { warn "$0 : rendu -ms échoué pour $nom\n"; return '' };
        return balise_figure($nom, 297.64 * 0.8, undef) =~ s/class="figure"/class="figure rendu"/r;
    }
    if ($langage eq 'pic') {
        $src = join("\n", @l) . "\n";
    } else {
        $src = join "\n", grep { !/^\.PP\b/ } @l;
        $src .= "\n.EQ\ndelim off\n.EN" if $src =~ /^delim (?!off)/m;
        $src .= "\n";
    }
    my $l = svg($src, $langage eq 'pic' ? '-p' : '-e', $nom) or return '';
    return balise_figure($nom, $l, undef) =~ s/class="figure"/class="figure rendu"/r;
}

# ------------------------------------------------------------------ code

# Même découpage que le livre en couleur (colorise() dans md2mom.pl) :
# source-highlight marque chaque élément \x01classe\x02texte\x03
# (outils/coloration/), et la classe devient celle d'un <span> (kw, st, cm…),
# que livre.css teinte comme le PDF.
my $COLORATION = "$RACINE/outils/coloration";
sub colore {
    my ($texte, $langage) = @_;
    my ($fh, $f) = tempfile(DIR => $TMP);
    binmode $fh, ':encoding(UTF-8)';
    print $fh "$texte\n";
    close $fh;
    # Une définition propre au livre (outils/coloration/x.lang) passe avant
    # celle de source-highlight, comme dans md2mom.pl.
    my $choix = -f "$COLORATION/$langage.lang" ? "--lang-def=$COLORATION/$langage.lang" : "--src-lang=$langage";
    my $r = `source-highlight $choix --outlang-def=$COLORATION/marques.outlang --style-file=$COLORATION/classes.style -i '$f' 2>/dev/null`;
    return undef if $?;
    utf8::decode($r);
    $r =~ s/\n$//;
    $r = echappe($r);
    # source-highlight ne connaît que les lettres ASCII : le « fi » de
    # « fière » serait pris pour un mot-clé.
    $r =~ s{(?<=\w)\x01kw\x02(\w+)\x03|\x01kw\x02(\w+)\x03(?=\w)}{$1 // $2}ge;
    $r =~ s{\x01(\w+)\x02(.*?)\x03}{<span class="$1">$2</span>}gs;
    $r =~ s/[\x01-\x03]//g;
    return $r;
}

# Un bloc de code en HTML brut (bloc ```{=html} de pandoc).
sub bloc_code {
    my ($langage, @lignes) = @_;
    my $texte = join "\n", @lignes;
    my $sh = $langage ? $LANGAGE{$langage} : undef;
    my $corps;
    if ($sh && $sh eq 'sh' && grep { /^\$ / } @lignes) {
        # Session : l'invite et la sortie restent en noir, seules les
        # commandes (et leurs lignes de suite « > ») sont colorées.
        # Le corps d'un here-document (« > » après « <<FIN ») reste en noir.
        my @h;
        my ($suite, $document) = (0, undef);
        for my $l (@lignes) {
            if (defined $document && $l =~ /^> (.*)$/) {
                push @h, qq{<span class="invite">&gt; </span>} . echappe($1);
                undef $document if $1 =~ /^\s*\Q$document\E\s*$/;
                next;
            }
            undef $document;
            if ($l =~ /^(\$ |> )(.*)$/ && ($1 eq '$ ' || $suite)) {
                my ($invite, $cmd) = ($1, $2);
                my $c = colore($cmd, 'sh') // echappe($cmd);
                push @h, qq{<span class="invite">} . echappe($invite) . "</span>$c";
                $suite = $cmd =~ /\\$|\|$|&&$/ || $invite eq '> ' && $cmd !~ /^\s*$/ && $suite;
                ($document) = $cmd =~ /<<-?\s*\\?['"]?(\w+)['"]?\s*$/;
            } else {
                push @h, qq{<span class="sortie">} . echappe($l) . '</span>';
                $suite = 0;
            }
        }
        $corps = join "\n", @h;
    } elsif ($sh) {
        $corps = colore($texte, $sh);
    }
    $corps //= echappe($texte);
    my $classe = $langage ? " class=\"langage-$langage\"" : '';
    return qq{<pre class="code"><code$classe>$corps</code></pre>};
}

# ------------------------------------------------------------- une page

sub nbsp_html {
    my ($html) = @_;
    my @p = split /(<[^>]*>)/, $html;
    my $code = 0;
    for (@p) {
        if (/^<(\/?)(pre|code|script|style)\b/i) {
            $code += $1 ? -1 : 1;
            next;
        }
        next if /^</ || $code > 0;
        s/ (?=[:;!?\x{BB}])/\x{A0}/g;
        s/\x{AB} /\x{AB}\x{A0}/g;
        # Une marque en ligne (code, italique) avant « : » laisse l'espace
        # en tête du nœud de texte suivant.
        s/^ (?=[:;!?\x{BB}](?:\s|$))/\x{A0}/;
    }
    return join '', @p;
}

sub page {
    my ($md_fichier, $nom) = @_;
    my $dossier = dirname($md_fichier);
    my @lignes = split /\n/, lire($md_fichier), -1;
    my @sortie;
    my ($banniere, $note) = (0, 0);
    my ($code, $retrait, $langage, @bloc);
    my @para;
    for my $ligne (@lignes) {
        if (defined $code) {
            if ($ligne =~ /^\s*```\s*$/) {
                my @l = map { s/^\Q$retrait\E//r } @bloc;
                push @sortie, "$retrait```{=html}",
                              (map { "$retrait$_" } split /\n/, bloc_code($langage, @l)),
                              "$retrait```";
                if ($langage && $langage =~ /^(pic|eqn|ms)$/) {
                    my $r = rendu($langage, $nom, @l);
                    push @sortie, '', "$retrait```{=html}", "$retrait$r", "$retrait```" if $r;
                }
                undef $code;
            } else {
                push @bloc, $ligne;
            }
            next;
        }
        if ($ligne =~ /^(\s*)```\s*([\w+-]*)\s*$/) {
            ($code, $retrait, $langage, @bloc) = (1, $1, $2 || undef);
            next;
        }
        my $s = $ligne =~ s/^\s+|\s+$//gr;
        # Bannière de brouillon et notes de production : comme md2mom.pl.
        $banniere = 1 if $s =~ /^> Brouillon/;
        if ($banniere) {
            $banniere = 0 if $s eq '';
            next;
        }
        $note = 1 if $s =~ /^(?:## Note de production|> \*\*Note de production)/;
        if ($note) {
            $note = 0 if $s =~ /^---/;
            next;
        }
        # Un filet « --- » sépare les sections du brouillon : le livre
        # l'ignore (md2mom.pl), pandoc en ferait un trait ou un titre.
        $ligne = '' if $s =~ /^---+$/;
        push @sortie, $ligne;
    }
    my $md = join "\n", @sortie;
    # Figures : un paragraphe fait d'une seule image.
    $md =~ s{(^|\n\n)!\[([^\]]*)\]\(([^)\s]+)\)\s*(?=\n\n|\n?$)}{
        my ($avant, $l, $c) = ($1, $2, $3);
        my $f = figure($dossier, $l, $c);
        "$avant```{=html}\n$f\n```"
    }ge;
    my $tmp = "$TMP/$nom.md";
    ecrire($tmp, $md);
    my $html = `pandoc -f $PANDOC -t html5 --wrap=none '$tmp'`;
    die "$0 : pandoc a échoué sur $md_fichier\n" if $?;
    utf8::decode($html);
    # Le titre de niveau 1 passe dans l'en-tête de la page (title).
    $html =~ s{<h1[^>]*>.*?</h1>\s*}{}s;
    # Les titres internes (« # Incorrect » dans un bloc de code sont déjà
    # du HTML brut) : un autre h1 éventuel descend d'un cran.
    $html =~ s{<(/?)h1\b}{<$1h2}g;
    return nbsp_html($html);
}

# --------------------------------------------------------------- le site

# Le sommaire prend la mise en page « page » du blog, et paraît donc dans
# sa barre latérale (Lanyon y liste les pages « page ») ; les autres pages
# prennent « livre », une mise en page identique fournie avec le site
# (_layouts/livre.html), pour ne pas y ajouter vingt entrées.
sub en_tete {
    my ($titre, $permalien, $mise_en_page) = @_;
    (my $t = $titre) =~ s/(["\\])/\\$1/g;
    return "---\nlayout: $mise_en_page\ntitle: \"$t\"\npermalink: $permalien\n---\n";
}

sub enveloppe {
    my ($titre, $permalien, $corps, $mise_en_page) = @_;
    die "$0 : « endraw » dans le texte de $titre\n" if $corps =~ /endraw/;
    return en_tete($titre, $permalien, $mise_en_page // 'livre')
         . qq{{% raw %}<link rel="stylesheet" href="livre.css">\n}
         . qq{<div class="livre tex2jax_ignore" lang="fr">\n$corps\n</div>{% endraw %}\n};
}

sub navigation {
    my ($prec, $suiv) = @_;
    my $n = '<nav class="livre-nav">';
    $n .= $prec ? qq{<a class="prec" href="$prec->{fichier}">← } . titre_html($prec->{titre}) . '</a>'
                : '<span class="prec"></span>';
    $n .= '<a class="sommaire" href="./">Sommaire</a>';
    $n .= $suiv ? qq{<a class="suiv" href="$suiv->{fichier}">} . titre_html($suiv->{titre}) . ' →</a>'
                : '<span class="suiv"></span>';
    return "$n</nav>";
}

my @pages;
for my $md (@SOURCES) {
    my $nom = basename($md, '.md');
    push @pages, { source => $md, nom => $nom, fichier => "$nom.html",
                   titre => titre(lire($md)) };
}
push @pages, { nom => 'bibliographie', fichier => 'bibliographie.html',
               titre => 'Bibliographie' };

for my $i (0 .. $#pages) {
    my $p = $pages[$i];
    my $prec = $i > 0 ? $pages[$i - 1] : undef;
    my $suiv = $i < $#pages ? $pages[$i + 1] : undef;
    my $corps = $p->{source} ? page($p->{source}, $p->{nom}) : bibliographie("$RACINE/bibliographie.ref");
    my $nav = navigation($prec, $suiv);
    # La mise en page « livre » n'affiche pas le titre : il est dans la page,
    # avec son code éventuel (« Chapitre 5 — `grep`, `sed` et `awk` »).
    my $h = '<h1 class="titre-livre page-title">' . titre_html($p->{titre}) . "</h1>\n";
    ecrire("$SORTIE/$p->{fichier}",
           enveloppe($p->{titre}, "$CHEMIN/$p->{fichier}", "$nav\n$h$corps\n$nav"));
    print "$p->{fichier}\n";
}

# Sommaire : les parties et leurs chapitres, puis les pages hors partie.
my $s = '<p class="sous-titre">' . echappe($SOUS_TITRE) . "</p>\n"
      . '<p class="auteur">' . echappe($AUTEUR) . "</p>\n<ul class=\"sommaire\">\n";
my $ouvert = 0;
for my $p (@pages) {
    my $lien = qq{<a href="$p->{fichier}">} . titre_html($p->{titre}) . '</a>';
    if ($p->{nom} =~ /^partie-/) {
        $s .= "</ul></li>\n" if $ouvert;
        $s .= qq{<li class="partie">$lien\n<ul>\n};
        $ouvert = 1;
    } elsif ($p->{nom} =~ /^chapitre-/ && $ouvert) {
        $s .= "<li>$lien</li>\n";
    } else {
        $s .= "</ul></li>\n" if $ouvert;
        $ouvert = 0;
        $s .= "<li>$lien</li>\n";
    }
}
$s .= "</ul></li>\n" if $ouvert;
$s .= "</ul>\n";
$s .= <<"FIN";
<p class="mentions">Version PDF, au format du livre imprimé : <a href="$DEPOT/releases">$DEPOT/releases</a>.
Sources : <a href="$DEPOT">$DEPOT</a>.</p>
<p class="mentions">© 2026 $AUTEUR. Ce livre est diffusé sous licence
<a href="https://creativecommons.org/licenses/by-sa/4.0/deed.fr" rel="license">Creative Commons
Attribution – Partage dans les mêmes conditions 4.0 International (CC BY-SA 4.0)</a>.
Les outils qui le composent restent sous licence GNU AGPL v3.</p>
FIN
ecrire("$SORTIE/index.html", enveloppe($TITRE_LIVRE, "$CHEMIN/", nbsp_html($s), 'page'));
print "index.html\n";

ecrire("$SORTIE/livre.css", lire("$RACINE/outils/livre.css"));
print "livre.css\n";
make_path("$SORTIE/../_layouts");
ecrire("$SORTIE/../_layouts/livre.html", <<'FIN');
---
layout: default
---

<div class="page">
  {{ content }}
</div>
FIN
print "../_layouts/livre.html\n";

# ---------------------------------------------------------- bibliographie

# Même mise en forme qu'outils/bibliographie.pl, en HTML.
sub bibliographie {
    my ($ref) = @_;
    require Unicode::Normalize;
    my @fiches;
    for my $bloc (split /\n\s*\n/, lire($ref)) {
        my %f;
        for (split /\n/, $bloc) {
            push @{$f{$1}}, $2 if /^%(\w) (.*)/;
        }
        push @fiches, \%f if $f{T};
    }
    my $champ = sub { $_[0]{$_[1]} ? $_[0]{$_[1]}[0] : undef };
    my $np = sub { $_[0] =~ /^(.*\S)\s+(\S+)$/ ? "$2, $1" : $_[0] };
    my $cle = sub {
        my $f = shift;
        my $k = $f->{Q} ? $champ->($f, 'Q') : $f->{A} ? $np->($f->{A}[0]) : $champ->($f, 'T');
        $k = Unicode::Normalize::NFD($k);
        $k =~ s/\pM//g;
        return lc($k) . ' ' . ($champ->($f, 'D') // '');
    };
    my $html = "<ul class=\"bibliographie\">\n";
    for my $f (sort { $cle->($a) cmp $cle->($b) } @fiches) {
        my @m;
        my $a;
        if ($f->{Q}) { $a = $champ->($f, 'Q') }
        elsif ($f->{A}) {
            my @a = @{$f->{A}};
            $a[0] = $np->($a[0]);
            $a = @a == 1 ? $a[0] : join(', ', @a[0 .. $#a - 1]) . ' et ' . $a[-1];
        }
        push @m, echappe($a) if defined $a;
        my $t = echappe($champ->($f, 'T'));
        my ($ville, $editeur, $date) = map { $champ->($f, $_) } qw(C I D);
        my $lieu = join ', ', grep { defined }
            (defined $ville && defined $editeur ? echappe("$ville : $editeur")
             : defined $editeur ? echappe($editeur) : undef), $date;
        if ($f->{J}) {
            my @r = ('<i>' . echappe($champ->($f, 'J')) . '</i>');
            push @r, 'vol. ' . $champ->($f, 'V') if $f->{V};
            push @r, 'nº ' . $champ->($f, 'N') if $f->{N};
            push @r, $date if defined $date;
            push @r, 'p. ' . ($champ->($f, 'P') =~ s/-/–/r) if $f->{P};
            push @m, "« $t »", join(', ', @r);
        } elsif ($f->{R} || $f->{I}) {
            push @m, "<i>$t</i>";
            push @m, echappe($champ->($f, 'R')) if $f->{R};
            push @m, echappe($champ->($f, 'O')) =~ s/\.$//r if $f->{O};
            push @m, $lieu if $lieu ne '';
        } else {
            push @m, "« $t »";
            push @m, echappe($champ->($f, 'O')) =~ s/\.$//r if $f->{O};
            push @m, $date if defined $date;
        }
        if ($f->{u}) {
            my $u = echappe($champ->($f, 'u'));
            push @m, qq{En ligne : <a href="$u">$u</a>};
        }
        my $texte = join('. ', @m) . '.';
        $texte =~ s/([.?!])\./$1/g;
        $html .= "<li>$texte</li>\n";
    }
    return nbsp_html("$html</ul>");
}
