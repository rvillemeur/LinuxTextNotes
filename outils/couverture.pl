#!/usr/bin/env perl
# Compose la couverture complète du livre imprimé, d'un seul tenant comme
# la demande Lulu : quatrième à gauche, dos, première à droite, avec 3,175 mm
# de fond perdu tout autour. Couleurs Tokyo Night. Le dos a la largeur que
# donne Lulu pour un livre broché en papier standard :
# pages / 444 + 0,06 pouce. Le texte de la quatrième vient de
# quatrieme-de-couverture.md : le dernier paragraphe (le public visé) est
# mis en couleur ; une première ligne en italique, facultative, donne un
# titre et un sous-titre (une ligne par phrase). Le coin inférieur droit de
# la quatrième reste vide : Lulu y place le code-barres de l'ISBN. Sortie : source groff, à composer avec preconv, -Tpdf et
# -F polices (DejaVu Sans Mono en CR/CB) ; la première ligne de commentaire
# donne le format de page à passer à gropdf.
#
# usage : outils/couverture.pl PAGES quatrieme-de-couverture.md > couverture.groff

use strict;
use warnings;
use utf8;

binmode STDOUT, ':encoding(UTF-8)';
my $pages = shift // die "usage : $0 PAGES quatrieme-de-couverture.md\n";
my $md = do { local $/; my $f = shift // '-'; open my $in, '<:encoding(UTF-8)', $f or die "$f : $!\n"; <$in> };

# Dimensions en points : format Executive (7 × 10 pouces), fond perdu.
my ($l, $h, $fp) = (7 * 72, 10 * 72, 0.125 * 72);
my $dos = ($pages / 444 + 0.06) * 72;
my $largeur = 2 * $fp + 2 * $l + $dos;
my $hauteur = 2 * $fp + $h;
my $marge = 0.85 * 72;                      # au-delà des 0,5 pouce de Lulu
my $x_quatrieme = $fp + $marge;
my $x_dos = $fp + $l;
my $x_premiere = $x_dos + $dos + $marge;
my $ligne = $l - 2 * $marge;

my @paras = grep { /\S/ && !/^#/ } split /\n\s*\n/, $md;
my ($titre, $sous_titre);
if ($paras[0] =~ /^\*[^*]/) {
    (my $tete = shift @paras) =~ s/^\*|\*\s*$//g;
    ($titre, $sous_titre) = split /\.\s+/, $tete, 2;
}
my $public = pop @paras;

sub g {    # échappements groff et morceaux de code en couleur
    my ($t) = @_;
    $t =~ s/\s*\n\s*/ /g;
    $t =~ s/\\/\\e/g;
    $t =~ s/`([^`]+)`/\\m[ambre]$1\\m[]/g;
    $t =~ s/\*([^*]+)\*/$1/g;
    $t =~ s/^(?=[.'])/\\&/;
    $t =~ s/\b(inattendu)/\\%$1/g;
    return $t;
}

sub p { sprintf '%.2fp', @_ }
sub vpos { '.sp |' . p($fp + shift) }          # hauteur mesurée depuis la coupe

# Le curseur de l'invite, en violet.
my $curseur = "\\M[violet]\\D'P 0.24c 0 0 -0.4c -0.24c 0'\\M[]";

printf ".\\\" papier %.4fi,%.4fi\n", $hauteur / 72, $largeur / 72;
print <<"FIN";
.\\" Couverture produite par outils/couverture.pl pour $pages pages : ne pas modifier.
.pl ${\ p($hauteur)}
.po 0
.ll ${\ p($largeur)}
.defcolor fond rgb #1a1b26
.defcolor ambre rgb #7aa2f7
.defcolor gris rgb #565f89
.defcolor blanc rgb #c0caf5
.defcolor violet rgb #bb9af7
.defcolor sous rgb #9aa5ce
.nf
.sp |0
\\v'-1c'\\M[fond]\\D'P ${\ p($largeur + 30)} 0 0 ${\ p($hauteur + 60)} -${\ p($largeur + 30)} 0'\\M[]
FIN

# Première de couverture.
my $h1 = "\\h'" . p($x_premiere) . "'";
print vpos(3.2 * 72 / 2.54), "\n.ft CR\n.ps 11\n.vs 17p\n.gcolor gris\n";
print "${h1}\$ whatis texte\n.gcolor ambre\n";
print "${h1}texte (7)  \\- interface de travail d'Unix depuis 1971\n.gcolor gris\n";
print "${h1}\$ $curseur\n";
print vpos(9.5 * 72 / 2.54), "\n.ft CB\n.ps 34\n.vs 41p\n.gcolor blanc\n";
print "$h1$_\n" for "L'environnement", 'texte', 'sous Linux';
print ".sp 0.8c\n.ft CR\n.ps 12\n${h1}\\m[violet]\\D'l 2.6c 0'\\m[]\n.vs 17p\n.sp 0.5c\n.gcolor sous\n";
print "${h1}Bash, terminal et ligne de commande\n${h1}Plus de cinquante ans au compteur,\n${h1}toujours d'actualité à l'heure de l'IA\n.vs 41p\n";
# Nom et invite à 4 cm de la coupe basse : bien au-dessus de la zone de
# sécurité de Lulu (1,27 cm), avec une marge qui se voit sur l'aperçu.
my $bas = $h - 4 * 72 / 2.54;
print vpos($bas), "\n.ps 12\n.gcolor blanc\n${h1}Renaud de Villemeur\n";

# Quatrième de couverture.
my $h4 = "\\h'" . p($x_quatrieme) . "'";
if (defined $titre) {
    print vpos(2.8 * 72 / 2.54), "\n.ft CB\n.ps 14\n.vs 21p\n.gcolor blanc\n";
    print $h4, g($titre), "\n.sp 0.3c\n.ft CR\n.ps 10\n.gcolor sous\n";
    # Une phrase trop longue pour la ligne est coupée à sa dernière virgule.
    print map { $h4 . g($_) . "\n" }
          map { length > 45 && /, / ? /^(.*,)\s+(.*)$/ : $_ }
          split /\.\s+/, $sous_titre =~ s/\.$//r if defined $sous_titre;
    print ".sp 0.4c\n${h4}\\m[violet]\\D'l 2.6c 0'\\m[]\n.sp 0.9c\n";
} else {
    # Sans titre, le texte commence à la hauteur de l'invite de la première.
    print vpos(3.2 * 72 / 2.54), "\n";
}
# Texte justifié, avec la coupure des mots en français. Les mots que les
# motifs de groff coupent mal ne sont pas coupés (\% ; .hw n'y suffit pas).
print ".po ", p($x_quatrieme), "\n.ll ", p($ligne), "\n.fi\n.ad b\n";
print ".hla fr\n.hpf hyphen.fr\n.hy 4\n";
# 10,5/16 : un texte de chasse fixe, clair sur fond sombre, demande un
# corps plus fort qu'en noir sur blanc pour rester lisible imprimé.
print ".ft CR\n.ps 10.5\n.vs 16.5p\n.gcolor blanc\n";
print g($_), "\n.sp 0.5c\n" for @paras;
print ".gcolor ambre\n", g($public), "\n.br\n";
# Le texte doit finir au-dessus de la zone du code-barres (5,5 cm depuis la
# coupe basse) : sinon, groff le signale sur la sortie d'erreur.
print ".if \\n[nl]>", sprintf('%.0f', ($fp + $h - 5.5 * 72 / 2.54) * 1000), " .tm couverture.pl : la quatrième empiète sur la zone du code-barres\n";
print ".nf\n.po 0\n.ll ", p($largeur), "\n";
print vpos($bas), "\n.ps 12\n.gcolor gris\n$h4\$ $curseur\n";

# Dos : titre et auteur se lisent de bas en haut, à la française. Lulu
# déconseille le texte sur un dos de 80 pages ou moins.
if ($pages > 80) {
    my $tourne = "\\X'ps: exec gsave currentpoint 2 copy translate -90 rotate neg exch neg exch translate'";
    my $fin = "\\X'ps: exec grestore'";
    my $x = "\\h'" . p($x_dos + $dos / 2 + 3.5) . "'";   # 3,5 pt : demi-hauteur des capitales
    print vpos($h - 2.2 * 72 / 2.54), "\n.ft CB\n.ps 10\n.gcolor blanc\n";
    print "$x$tourne", "L'environnement texte sous Linux", "$fin\n";
    print ".ft CR\n.ps 9\n.gcolor sous\n";
    print vpos((2.2 + 3.8) * 72 / 2.54), "\n";   # place pour le nom, mesurée depuis le haut
    print "$x$tourne", 'Renaud de Villemeur', "$fin\n";
}
