# Image de composition du livre : tous les outils de « make livre »,
# des variantes et du site, sans rien installer sur la machine hôte.
#
#   podman build -t linuxtextnotes .
#   podman run --rm -v "$PWD":"$PWD":Z -w "$PWD" linuxtextnotes make livre couverture
#
# ou plus court : make conteneur CIBLES="livre couverture" (voir le Makefile).
# Le dépôt est monté au même chemin que sur l'hôte : polices/devpdf/download
# contient des chemins absolus, qui restent ainsi valables des deux côtés.
FROM registry.fedoraproject.org/fedora:latest

RUN dnf install -y --setopt=install_weak_deps=False \
        make perl-interpreter perl-Encode perl-Unicode-Normalize perl-File-Temp \
        perl-File-Path perl-PathTools perl-Getopt-Long perl-Time-Local \
        groff groff-perl fontforge fontconfig \
        dejavu-sans-mono-fonts dejavu-sans-fonts urw-base35-fonts \
        poppler-utils ghostscript source-highlight pandoc \
        findutils diffutils which \
    && dnf clean all

ENV LANG=C.UTF-8
CMD ["make", "livre"]
