#!/usr/bin/env python3
"""Convertit un brouillon Markdown du livre en source groff -mom.

Cet outil sert à *mesurer*, pas à composer. Il existe parce que les chapitres
sont rédigés en Markdown et que la question « combien de pages ? » n'a de
réponse qu'après une compilation réelle. Il produit donc un .mom grossier mais
compilable, dont le seul but est de faire tomber les pages au bon endroit.

Ce qu'il ne fait pas, et qui reste pour la conversion définitive : les tableaux
en vrai tbl, les illustrations, la table des matières, les macros maison de
style.mom, et les liens PDF. Les tableaux sortent en lignes simples, les
figures sont absentes, et le résultat est donc un plancher : la version
composée sera un peu plus longue.

Il écarte ce qui ne sera pas imprimé : la bannière « Brouillon de rédaction »
en tête de fichier et les notes de production en fin de chapitre.

Usage :
    outils/md2mom.py chapitres/01-bash/chapitre-01-shell-session.md [sortie.mom]

Sans fichier de sortie, le .mom part sur la sortie standard. La cible `pages`
du Makefile compte les pages de tout le livre avec cet outil.
"""
import pathlib
import re
import sys

# Géométrie de CLAUDE.md : A4, marges 30 mm haut/bas et 25 mm gauche/droite,
# corps 11 pt, interligne 15 pt (11 + AUTOLEAD 4).
ENTETE = """.PAPER A4
.PAGE 21c 29.7c 3c 3c 2.5c 2.5c
.FAMILY T
.PT_SIZE 11
.AUTOLEAD 4
.PRINTSTYLE TYPESET
.START
"""

CORPS, PLOMB = 11, 4          # taille et interligne du texte courant
CODE, PLOMB_CODE = 9, 2       # taille et interligne des blocs de code
TABLEAU = 10                  # taille des rangées de tableau


def enligne(s):
    """Rend les marques Markdown de niveau caractère en escapes groff."""
    t = s.replace("\\", "\\e")
    t = re.sub(r"`([^`]*)`", r"\\f[CR]\1\\f[P]", t)
    t = re.sub(r"\*\*([^*]+)\*\*", r"\\f[B]\1\\f[P]", t)
    t = re.sub(r"(?<!\*)\*([^*]+)\*(?!\*)", r"\\f[I]\1\\f[P]", t)
    return t


def protege(ligne):
    """Empêche groff de lire une ligne de texte comme une requête."""
    return ("\\&" + ligne) if ligne[:1] in (".", "'") else ligne


def convertit(md):
    lignes = md.splitlines()
    sortie, para = [], []
    dans_code = banniere = note = citation = False

    def vide_para():
        if para:
            sortie.append(".PP")
            sortie.append(" ".join(para))
            para.clear()

    def ferme_citation():
        nonlocal citation
        if citation:
            sortie.append(".BLOCKQUOTE OFF")
            citation = False

    for ligne in lignes:
        s = ligne.strip()

        if s.startswith("```"):
            dans_code = not dans_code
            if dans_code:
                vide_para()
                ferme_citation()
                sortie += [".QUOTE", ".CODE",
                           f".PT_SIZE {CODE}", f".AUTOLEAD {PLOMB_CODE}"]
            else:
                sortie += [f".PT_SIZE {CORPS}", f".AUTOLEAD {PLOMB}",
                           ".CODE OFF", ".QUOTE OFF"]
            continue

        # La bannière de brouillon et les notes de production ne s'impriment
        # pas : elles s'adressent au rédacteur, non au lecteur.
        if not dans_code and s.startswith("> Brouillon"):
            banniere = True
        if banniere:
            if not s:
                banniere = False
            continue
        if not dans_code and (s.startswith("## Note de production")
                              or s.startswith("> **Note de production")):
            note = True
        if note:
            if s.startswith("---"):
                note = False
            continue

        if dans_code:
            sortie.append(".SP 0.5v" if not s
                          else "\\&" + ligne.replace("\\", "\\e"))
            continue

        if not s:
            vide_para()
            ferme_citation()
            continue

        if s.startswith("> "):
            vide_para()
            if not citation:
                sortie.append(".BLOCKQUOTE")
                citation = True
            sortie.append(protege(enligne(s[2:])))
            continue

        ferme_citation()

        for marque, niveau in (("# ", 1), ("## ", 2), ("### ", 3)):
            if s.startswith(marque):
                vide_para()
                titre = enligne(s[len(marque):]).replace('"', "'")
                nomme = " NAMED ch" if niveau == 1 else ""
                sortie.append(f'.HEADING {niveau}{nomme} "{titre}"')
                break
        else:
            if s.startswith("---"):
                vide_para()
            elif s.startswith("|"):
                # Faute de tbl, une rangée devient une ligne non justifiée.
                if set(s) <= set("|-: "):
                    continue
                vide_para()
                sortie += [".QUOTE", f".PT_SIZE {TABLEAU}",
                           protege(enligne(s.strip("|").replace("|", "   "))),
                           f".PT_SIZE {CORPS}", ".QUOTE OFF"]
            elif s.startswith(("- ", "* ")):
                vide_para()
                sortie += [".PP", "\\[bu]\\~" + enligne(s[2:])]
            elif re.match(r"^\d+[.)] ", s):
                vide_para()
                sortie += [".PP", enligne(s)]
            else:
                para.append(protege(enligne(s)))

    vide_para()
    ferme_citation()
    return ENTETE + "\n".join(sortie) + "\n"


def main(argv):
    if not 2 <= len(argv) <= 3:
        sys.exit(f"usage : {argv[0]} entrée.md [sortie.mom]")
    mom = convertit(pathlib.Path(argv[1]).read_text(encoding="utf-8"))
    if len(argv) == 3:
        pathlib.Path(argv[2]).write_text(mom, encoding="utf-8")
    else:
        sys.stdout.write(mom)


if __name__ == "__main__":
    main(sys.argv)
