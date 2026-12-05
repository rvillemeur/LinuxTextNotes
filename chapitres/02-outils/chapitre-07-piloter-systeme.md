# Chapitre 7 — Piloter le système

> Brouillon de rédaction. Ce fichier est la source de travail du chapitre ;
> la conversion vers `index.mom` (groff `-mom`) viendra ensuite.

La première moitié de ce chapitre a montré que le texte, malgré son dénuement,
suffit à extraire et à transformer de l'information. La seconde moitié fait
une affirmation plus forte, et c'est celle qu'annonce la partie consacrée à
groff : **tout ce qu'une machine Linux sait faire est accessible depuis la
ligne de commande**, des périphériques au réseau, du son au bureau graphique,
jusqu'à la création d'environnements isolés.

Ce n'est pas une affirmation de principe. C'est une conséquence
architecturale, et elle a deux causes.

La première est que le noyau n'expose pas d'interface graphique : il expose
des fichiers. `/proc`, `/sys`, `/dev` et les appels système sont la seule
porte d'entrée, et tout ce qui est graphique est bâti **au-dessus**. Un outil
en ligne de commande n'est donc jamais en train de contourner l'interface
normale ; il est au contraire plus proche d'elle que l'application graphique
qui l'appelle.

La seconde est que les services de l'espace utilisateur — le son, le réseau,
le bureau — exposent leur interface sur D-Bus ou par un socket, et qu'un
client en ligne de commande est un client comme un autre. Quand on clique sur
une icône de volume, un programme envoie un message ; `wpctl` envoie le même
message.

D'où la règle pratique qui structure cette moitié : **si une application
graphique sait le faire, il existe un moyen de le faire en ligne de
commande**, parce que l'application graphique elle-même passe par ce moyen.
La règle vaut sans réserve pour le noyau et les services système ; pour les
applications de bureau, elle a des trous, décrits dans la section *Ce que le
bureau n'expose pas*.

> **Note de vérification.** Le conteneur dans lequel ce livre est rédigé n'a
> pas `systemd` comme PID 1 et n'a pas de bus D-Bus : `systemctl`, `localectl`,
> `loginctl` et `busctl list` y échouent tous avec *« System has not been
> booted with systemd as init system »*. Les commandes de `rpm`, `lsblk`,
> `/proc` et `/sys` de cette moitié ont été exécutées ; celles qui concernent
> `systemd`, D-Bus, le réseau, le son et les conteneurs sont données d'après
> leur documentation. Le lecteur est invité à les essayer sur une machine
> complète, ce qui est de toute façon la seule façon d'apprendre.

---

## 7.1 L'inventaire, par domaine

Avant d'entrer dans les détails, voici la carte. Chaque ligne est un domaine,
et chaque domaine a son outil en ligne de commande de référence.

| Domaine | Outils |
|---|---|
| Processus | `ps`, `top`, `htop`, `pgrep`, `pkill`, `kill`, `nice`, `renice` |
| Services | `systemctl`, `journalctl`, `systemd-analyze`, `systemd-run` |
| Matériel | `lspci`, `lsusb`, `lscpu`, `lsblk`, `lsmod`, `dmidecode`, `sensors` |
| Noyau | `/proc`, `/sys`, `sysctl`, `dmesg`, `modprobe` |
| Disques | `lsblk`, `blkid`, `fdisk`, `parted`, `mkfs`, `mount`, `smartctl` |
| Réseau | `ip`, `ss`, `nmcli`, `dig`, `curl`, `ssh`, `tcpdump`, `nftables` |
| Son | `wpctl`, `pactl`, `amixer`, `aplay`, `sox`, `ffmpeg` |
| Paquets | `rpm`, `dnf`, `dpkg`, `apt`, `pacman`, `flatpak` |
| Bureau | `xdotool`, `wmctrl`, `kwriteconfig6`, `gsettings`, `dconf`, `qdbus6` |
| D-Bus | `busctl`, `gdbus`, `dbus-send`, `qdbus6`, `dbus-monitor` |
| Conteneurs | `podman`, `docker`, `buildah`, `systemd-nspawn`, `bwrap` |
| Utilisateurs | `useradd`, `passwd`, `id`, `getent`, `loginctl`, `sudo` |
| Heure et locale | `timedatectl`, `localectl`, `date`, `hwclock` |
| Secrets | `pass`, `gpg`, `secret-tool`, `ssh-agent` |

Quatorze domaines, près de quatre-vingts commandes, et aucune n'a besoin d'un
serveur graphique. Le reste de ce chapitre en détaille cinq : les paquets, le
réseau, le son et les périphériques, D-Bus, les conteneurs — parce que ce sont
ceux qui montrent le mieux comment le pilotage fonctionne.

### Les deux systèmes de fichiers qui ne sont pas des fichiers

Avant les domaines, un mot sur ce qui les rend tous accessibles. `/proc` et
`/sys` ne contiennent aucun fichier sur aucun disque : ce sont des vues du
noyau présentées sous la forme d'une arborescence de fichiers textes. Lire un
de ces fichiers appelle une fonction du noyau qui formate une réponse.

```
$ cat /proc/loadavg
1.88 2.10 1.87 2/2007 41959
$ awk '/MemTotal|MemAvailable/' /proc/meminfo
MemTotal:       15930048 kB
MemAvailable:    4398148 kB
```

```bash
cat /proc/cpuinfo                      # les processeurs
cat /proc/mounts                       # les montages, vus par le noyau
cat /proc/1234/cmdline | tr '\0' ' '   # la ligne de commande d'un processus
ls -l /proc/1234/fd/                   # les descripteurs ouverts
cat /proc/sys/net/ipv4/ip_forward      # un paramètre du noyau
cat /sys/class/power_supply/BAT0/capacity   # la charge de la batterie
cat /sys/class/thermal/thermal_zone0/temp   # une température, en milli-degrés
cat /sys/class/net/eth0/address             # l'adresse MAC
echo 1 | sudo tee /proc/sys/net/ipv4/ip_forward   # écrire un paramètre
```

C'est le choix de conception le plus conséquent de tout ce livre. Le noyau
aurait pu exposer une interface d'appels système typés, interrogeable par une
bibliothèque C et par elle seule. Il a exposé des fichiers textes, donc `cat`,
`grep` et `awk` savent lire l'état du noyau, et un script shell de trois
lignes surveille une température.

`sysctl` n'est rien d'autre qu'un emballage pour `/proc/sys` :

```bash
sysctl -a                              # tous les paramètres
sysctl net.ipv4.ip_forward             # équivaut à cat /proc/sys/net/ipv4/ip_forward
sudo sysctl -w vm.swappiness=10        # temporaire
echo 'vm.swappiness=10' | sudo tee /etc/sysctl.d/99-local.conf   # permanent
```

---

## 7.2 Paquets et provenance des fichiers

Le gestionnaire de paquets est l'exemple le plus net du pilotage complet :
tout ce que le centre de logiciels graphique propose, `dnf` et `rpm` le font,
et ils font en plus ce dont le centre de logiciels est incapable — répondre à
des questions.

### Les deux niveaux

`rpm` manipule la base de données locale des paquets installés : il sait ce
qui est là, à quel paquet appartient chaque fichier, et si un fichier a été
modifié. Il ne sait rien des dépôts et ne résout pas les dépendances. `dnf`
est le niveau au-dessus : il parle aux dépôts, résout les dépendances, et
appelle `rpm` pour l'installation.

Cette séparation est la même que celle de la première partie entre `bash`
et les
commandes : un outil qui décide, un outil qui exécute.

### Les questions que `rpm` sait répondre

```
$ rpm -qf /usr/bin/awk
gawk-5.3.2-3.fc44.x86_64
```

C'est la question la plus utile de toutes : « d'où vient ce fichier ? » Elle
n'a pas d'équivalent dans une interface graphique.

```bash
rpm -qa                     # tous les paquets installés
rpm -qi gawk                # les informations détaillées d'un paquet
rpm -ql gawk                # tous les fichiers d'un paquet
rpm -qd gawk                # seulement la documentation
rpm -qc gawk                # seulement les fichiers de configuration
rpm -qR gawk                # ses dépendances
rpm -q --whatprovides awk   # qui fournit cette capacité
rpm -V gawk                 # vérifier l'intégrité des fichiers installés
rpm -qa --last              # les paquets, du plus récemment installé
```

```
$ rpm -ql gawk | head -4
/etc/profile.d/gawk.csh
/etc/profile.d/gawk.sh
/usr/bin/awk
/usr/bin/gawk
```

`rpm -V` mérite une mention à part. Il compare chaque fichier installé à
l'empreinte enregistrée dans la base et signale les différences : taille,
somme de contrôle, permissions, propriétaire, date. Silence veut dire « rien
n'a bougé ».

```
$ rpm -V gawk
$ echo $?
0
```

C'est un outil de diagnostic de première valeur — « cette machine a-t-elle été
modifiée ? » — et il est là, sans rien installer.

### Le format `--queryformat`

C'est le point qui relie cette section à la première moitié du chapitre. `rpm`
accepte un format de sortie, exactement comme `find -printf` et `stat -c` :

```
$ rpm -q --queryformat '%{NAME} %{VERSION}-%{RELEASE} %{SIZE}\n' gawk
gawk 5.3.2-3.fc44 1906093
```

À partir de là, les outils de la première moitié prennent le relais. Les trois
paquets les plus volumineux de la machine, par exemple :

```
$ rpm -qa --queryformat '%{SIZE} %{NAME}\n' | sort -rn | head -3
83033267 nodejs22-libs
52206135 nodejs22-docs
46230454 python3-libs
```

Et le total occupé par les paquets installés, en mégaoctets :

```bash
rpm -qa --queryformat '%{SIZE}\n' | awk '{s+=$1} END {printf "%.0f Mio\n", s/1048576}'
```

Ou la répartition par groupe de licences :

```bash
rpm -qa --queryformat '%{LICENSE}\n' | sort | uniq -c | sort -rn | head
```

Aucune de ces trois questions n'est prévue par `rpm`. Elles sont possibles
parce que `rpm` sait écrire du texte dans le format qu'on lui demande, et
parce que `sort`, `uniq` et `awk` savent lire du texte. C'est exactement
l'argument du chapitre *Fichiers, formats et objets* : une interface minimale,
mais composable avec ce qui n'avait pas été prévu.

### `dnf` et les dépôts

```bash
dnf search awk                    # chercher
dnf info gawk                     # décrire
dnf install gawk                  # installer
dnf remove gawk                   # retirer
dnf upgrade                       # mettre à jour
dnf list --installed              # lister
dnf provides '*/bin/awk'          # quel paquet fournit ce chemin, même non installé
dnf repoquery --requires gawk     # dépendances, sans installer
dnf repoquery --whatrequires gawk # qui en dépend
dnf repoquery -l gawk             # les fichiers d'un paquet non installé
dnf history                       # l'historique des transactions
dnf history undo 42               # annuler une transaction
dnf download gawk                 # récupérer le .rpm sans installer
dnf --setopt=install_weak_deps=False install paquet
```

Deux commandes valent d'être retenues. `dnf provides` répond à « quel paquet
devrais-je installer pour avoir cette commande ? », ce qui est la question du
débutant et aussi celle du script d'installation. Et `dnf history undo` est un
retour en arrière transactionnel : chaque opération est enregistrée, et
réversible.

> **Note.** `dnf repoquery` demande un accès en écriture au cache de
> métadonnées ; dans le conteneur de rédaction il échoue avec *« Failed to set
> up metadata download »*, faute de pouvoir créer `~/.cache/libdnf5`. Les
> commandes `rpm` ci-dessus, elles, ont toutes été exécutées — `rpm` lit une
> base locale et n'a besoin de rien.

### Les autres familles

| Famille | Bas niveau | Haut niveau |
|---|---|---|
| Red Hat, Fedora | `rpm` | `dnf` |
| Debian, Ubuntu | `dpkg` | `apt`, `apt-get` |
| Arch | `pacman` | `pacman`, `paru` |
| Alpine | `apk` | `apk` |
| openSUSE | `rpm` | `zypper` |
| Indépendant du système | — | `flatpak`, `snap`, `nix`, `guix` |

Les équivalences utiles, pour passer d'une famille à l'autre :

```bash
dpkg -S /usr/bin/awk              # équivaut à rpm -qf
dpkg -L gawk                      # équivaut à rpm -ql
dpkg -l                           # équivaut à rpm -qa
apt-file search bin/awk           # équivaut à dnf provides
pacman -Qo /usr/bin/awk           # équivaut à rpm -qf
pacman -Ql gawk                   # équivaut à rpm -ql
```

### La gestion de versions, en passant

Le même raisonnement s'applique au suivi des sources, et l'histoire est
instructive. `diff` et `patch`, décrits à la section *Fichiers, archives et
binaires*, ont suffi pendant dix ans : on s'échangeait des correctifs textuels
par courriel. `SCCS` (1972) puis `RCS` (1982) ont ajouté l'historique, fichier
par fichier. `CVS` (1990) a ajouté le projet entier et le travail à plusieurs.
`Subversion` (2000) a corrigé les défauts de CVS — les commits atomiques, les
renommages. `Git` (2005) a changé le modèle : chaque copie de travail contient
l'histoire complète.

Ce qui n'a pas changé en cinquante ans : l'unité d'échange reste un **diff
textuel**, au format unifié de 1990. Git stocke des objets compressés, mais il
montre et accepte des diffs, et c'est pourquoi `git format-patch` et
`git am` permettent encore aujourd'hui de développer le noyau Linux par
courriel.

Git ne sera pas décrit ici : c'est le sujet d'un livre entier, et il en existe
de bons — *Pro Git* de Scott Chacon est libre et complet. Ce qui importe pour
ce chapitre, c'est que l'outil le plus utilisé du développement moderne a pour
format d'échange un fichier texte lisible par `less`.

---

## 7.3 Réseau

Le réseau est le domaine où la ligne de commande garde l'avantage le plus net,
parce que les questions qu'on se pose en cas de panne sont des questions
précises, et qu'une interface graphique n'en montre que des réponses résumées.

Les exemples qui suivent utilisent un réseau local fictif mais réaliste :
`198.51.100.0/24`, passerelle en `.1`, serveur DNS local en `.53`, poste de
travail en `.25`. Les plages `192.0.2.0/24`, `198.51.100.0/24` et
`203.0.113.0/24` sont réservées par la RFC 5737 pour la documentation,
précisément pour cet usage.

### `ip`, la commande unique

`ifconfig`, `route` et `arp` sont obsolètes depuis plus de quinze ans, même
s'ils fonctionnent encore. `ip` les remplace tous, avec une grammaire
régulière : `ip OBJET COMMANDE`.

```bash
ip addr                             # les adresses de toutes les interfaces
ip -br addr                         # version compacte, une ligne par interface
ip -4 addr show dev eth0            # seulement IPv4, une interface
ip link                             # les interfaces, couche liaison
ip link set eth0 up                 # activer une interface
ip route                            # la table de routage
ip route get 203.0.113.9            # par où passerait ce paquet ?
ip neigh                            # le cache ARP, ex-arp -a
ip -s link show eth0                # les compteurs d'erreurs et de paquets
ip addr add 198.51.100.25/24 dev eth0   # adresse statique, non persistante
ip route add default via 198.51.100.1   # passerelle par défaut
ip netns list                       # les espaces de noms réseau
```

`ip route get` est la commande de diagnostic que personne ne connaît et qui
répond directement à « pourquoi ce paquet ne part-il pas ? » : elle donne
l'interface, la source choisie et la passerelle pour une destination donnée.

L'option `-j` donne du JSON, et le pipeline du chapitre
*Fichiers, formats et objets* reprend la main :

```bash
ip -j addr | jq -r '.[] | "\(.ifname) \(.addr_info[0].local // "—")"'
ip -j route | jq -r '.[] | select(.dst=="default") | .gateway'
```

### `ss`, les sockets

`ss` remplace `netstat`, et il est beaucoup plus rapide parce qu'il interroge
le noyau par `netlink` au lieu de lire `/proc` ligne par ligne.

```bash
ss -tuln                   # TCP et UDP en écoute, sans résolution de noms
ss -tp                     # connexions TCP avec le processus propriétaire
ss -tn state established   # seulement les connexions établies
ss -s                      # le résumé des compteurs
ss -tn dst 198.51.100.0/24 # filtrer par destination
ss -lx                     # les sockets Unix en écoute
```

La question « quel programme écoute sur le port 8080 ? » se règle ainsi :

```bash
sudo ss -tlnp 'sport = :8080'
```

Et la liste des ports ouverts, triée, qui mérite d'être regardée de temps en
temps sur une machine qu'on croit connaître :

```bash
sudo ss -tlnp | awk 'NR>1 {print $4, $6}' | sort -t: -k2 -n
```

### `nmcli`, la configuration persistante

`ip` modifie l'état courant, qui disparaît au redémarrage. Pour une
configuration persistante, il faut parler au gestionnaire de connexions, et
`nmcli` est le client en ligne de commande de NetworkManager — le même service
que l'applet du bureau.

```bash
nmcli device status                 # l'état de chaque interface
nmcli connection show               # les profils de connexion
nmcli connection up "Maison"        # activer un profil
nmcli device wifi list              # les réseaux visibles
nmcli device wifi connect "SSID" password "secret"
nmcli connection add type ethernet con-name bureau ifname eth0 \
      ip4 198.51.100.25/24 gw4 198.51.100.1
nmcli connection modify bureau ipv4.dns "198.51.100.53"
nmcli connection modify bureau ipv4.method manual
nmcli general logging level DEBUG   # tracer le gestionnaire
nmcli -t -f NAME,DEVICE connection show   # sortie exploitable par un script
```

L'option `-t` donne une sortie délimitée par `:`, prévue pour les scripts, et
`-f` choisit les champs. C'est, une fois de plus, la même idée que
`rpm --queryformat`.

Le profil créé par la commande `nmcli connection add` ci-dessus est enregistré
dans un fichier texte sous `/etc/NetworkManager/system-connections/`. On peut
le lire, le copier sur une autre machine, le mettre dans un dépôt Git. Le
bureau graphique affichera exactement la même connexion, parce qu'il lit le
même fichier.

### Le DNS

```bash
dig exemple.org                        # la réponse complète
dig +short exemple.org                 # juste les adresses
dig @198.51.100.53 exemple.org         # interroger un serveur précis
dig -x 198.51.100.25                   # résolution inverse
dig exemple.org MX                     # un type d'enregistrement
dig +trace exemple.org                 # suivre la délégation depuis la racine
getent hosts exemple.org               # la résolution telle que la voit la libc
resolvectl status                      # ce que systemd-resolved utilise vraiment
resolvectl query exemple.org
```

La distinction entre `dig` et `getent hosts` est importante en cas de panne :
`dig` parle directement à un serveur DNS, `getent` suit la configuration de la
bibliothèque C — `/etc/hosts`, `/etc/nsswitch.conf`, mDNS, cache local. Quand
`dig` répond et que l'application échoue, la différence est là.

### Transférer et diagnostiquer

```bash
curl -I https://exemple.org              # juste les en-têtes
curl -sS -o fichier https://exemple.org/f  # silencieux mais signale les erreurs
curl -w '%{time_total} %{http_code}\n' -o /dev/null -s https://exemple.org
curl -X POST -H 'Content-Type: application/json' -d '{"a":1}' https://api.exemple.org
wget -c https://exemple.org/gros.iso     # reprendre un téléchargement
rsync -avz --partial source/ distant:/dest/   # synchroniser, reprenable
scp fichier distant:/tmp/                     # copier
ping -c4 198.51.100.1                         # joignabilité
mtr 203.0.113.9                               # traceroute continu
traceroute 203.0.113.9
sudo tcpdump -i eth0 -n 'port 53'             # capturer le DNS
sudo tcpdump -i eth0 -w capture.pcap 'host 198.51.100.25'
nc -zv 198.51.100.1 22                        # un port est-il ouvert ?
nmap -sn 198.51.100.0/24                      # qui répond sur le réseau local
```

Le format `-w` de `curl` est encore un format de sortie paramétrable, et il
transforme `curl` en sonde de mesure :

```bash
for i in $(seq 10); do
    curl -w '%{time_connect} %{time_total}\n' -o /dev/null -s https://exemple.org
done | awk '{c+=$1; t+=$2} END {printf "connect %.3f total %.3f\n", c/NR, t/NR}'
```

Dix mesures, deux moyennes, deux commandes. C'est le pipeline de la section
*Le texte comme interface commune* appliqué
à de la métrologie réseau.

### Un exemple complet : découper un réseau local

Voici un cas réel de planification, entièrement traitable en ligne de
commande. Un réseau `198.51.100.0/24` doit être séparé en deux moitiés : les
postes de travail d'un côté, les équipements de l'autre, pour pouvoir filtrer
entre les deux. Le découpage en deux `/25` donne `198.51.100.0/25` — adresses
`.1` à `.126` — et `198.51.100.128/25` — adresses `.129` à `.254`.

```bash
ipcalc 198.51.100.0/25          # vérifier le calcul
sipcalc 198.51.100.0/24 -s 25   # découper automatiquement
```

Reste à décider où placer les plages dynamiques. Si le serveur DHCP distribue
`.100` à `.199` sur le `/24` d'origine, ce choix devient invalide après le
découpage, parce que la plage chevauche la frontière des deux sous-réseaux. Il
faut deux plages, une par moitié : par exemple `.50` à `.120` d'un côté,
`.180` à `.250` de l'autre, en laissant les adresses basses aux équipements
fixes — passerelle, serveur DNS, imprimante.

```
198.51.100.0/25     postes de travail
  .1                passerelle
  .2 – .49          réservé, adresses fixes
  .50 – .120        plage DHCP
  .121 – .126       réservé

198.51.100.128/25   équipements
  .129              interface de la passerelle côté équipements
  .130 – .179       adresses fixes (DNS en .153, imprimante en .160)
  .180 – .250       plage DHCP
```

La vérification se fait aussi en ligne de commande : balayer la plage pour
voir ce qui répond déjà, et comparer à la liste prévue.

```bash
nmap -sn 198.51.100.0/24 -oG - \
  | awk '/Up$/ {print $2}' | sort -t. -k4 -n > presents.txt
comm -13 prevus.txt presents.txt      # ce qui répond sans être prévu
```

`comm -13`, de la section *Fichiers, archives et binaires*, appliqué à un
audit réseau. C'est encore le même
outil, sur des données qui n'ont rien à voir avec son usage d'origine.

---

## 7.4 Son, périphériques et bureau

Trois domaines qu'on croit réservés au graphique, et qui ne le sont pas.

### Le son

L'empilement sonore de Linux a trois couches : ALSA dans le noyau, qui parle à
la carte ; PipeWire en espace utilisateur, qui mélange et route ; et les
applications. Chaque couche a son client en ligne de commande.

```bash
wpctl status                        # l'état de PipeWire : nœuds, liens, défauts
wpctl get-volume @DEFAULT_SINK@     # le volume de la sortie par défaut
wpctl set-volume @DEFAULT_SINK@ 0.5 # régler à 50 %
wpctl set-volume @DEFAULT_SINK@ 5%+ # augmenter de 5 points
wpctl set-mute @DEFAULT_SINK@ toggle
wpctl set-default 42                # changer de sortie par défaut, par identifiant
pw-link -o                          # les ports de sortie disponibles
pw-link sortie_a entree_b           # connecter deux ports
pw-top                              # l'activité temps réel, comme top
pactl list sinks short              # compatibilité PulseAudio
amixer -c0 sset Master 50%          # directement ALSA, si PipeWire est absent
aplay -l                            # les périphériques ALSA
speaker-test -c2 -twav              # tester les enceintes
```

`pw-link` est celui qui mérite l'attention : PipeWire est un graphe de nœuds
reliés par des liens, et `pw-link` permet de reconfigurer ce graphe — router
la sortie d'une application vers un enregistreur, par exemple. C'est ce que
fait une table de mixage graphique, en montrant des câbles ; `pw-link` fait la
même chose, en nommant les ports.

Et la lecture, la conversion, l'analyse :

```bash
ffplay -nodisp -autoexit fichier.flac
ffmpeg -i entree.flac -b:a 192k sortie.mp3
ffmpeg -i video.mkv -vn -acodec copy piste.aac     # extraire la piste sonore
sox entree.wav sortie.wav norm -3                  # normaliser
soxi fichier.flac                                  # les métadonnées
ffprobe -v quiet -print_format json -show_format f.mp3 | jq .format.duration
```

La dernière ligne ferme la boucle avec la première moitié du chapitre :
`ffprobe` sait écrire du JSON, `jq` sait le lire, et la durée d'un fichier
sonore devient un nombre qu'un script peut additionner.

### Les périphériques

```
$ lsblk -o NAME,SIZE,FSTYPE,MOUNTPOINT
NAME          SIZE FSTYPE MOUNTPOINT
zram0           8G        [SWAP]
nvme0n1     476.9G
├─nvme0n1p1   318M
```

```bash
lsblk -f                            # avec les systèmes de fichiers et les UUID
lsblk -J | jq -r '.blockdevices[].name'   # en JSON
lspci -nnk                          # les périphériques PCI, avec le pilote utilisé
lsusb -tv                           # l'arborescence USB
lscpu                               # le processeur, synthétique
lsmod                               # les modules chargés
dmidecode -t memory                 # les barrettes, depuis le BIOS
sensors                             # les températures et ventilateurs
smartctl -H /dev/nvme0n1            # l'état de santé du disque
hdparm -I /dev/sda                  # les capacités déclarées
blkid                               # les UUID et les types
findmnt                             # les montages, en arbre
```

Le `-k` de `lspci -nnk` est le détail qui résout les problèmes de matériel :
il indique **quel pilote est effectivement attaché**, ce qui distingue « le
noyau ne voit pas la carte » de « le noyau la voit mais aucun pilote ne la
prend ».

`udevadm` descend d'un cran et montre comment le noyau décrit un
périphérique :

```bash
udevadm info --query=property --name=/dev/sda
udevadm info -a -n /dev/sda          # toute la chaîne des parents
udevadm monitor                      # suivre les événements en direct
udevadm trigger --subsystem-match=usb  # rejouer les règles
```

`udevadm monitor` pendant qu'on branche une clé USB est l'un des meilleurs
exercices pour comprendre comment Linux découvre son matériel : les événements
défilent en texte, avec leurs propriétés, et ce sont ces propriétés que les
règles `udev` filtrent pour décider du nom du périphérique et de ses
permissions.

> **Note.** `udevadm info --name=/dev/nvme0n1` échoue dans le conteneur de
> rédaction avec *« Unknown device: No such device »*, parce que le nœud de
> périphérique n'y est pas exposé, alors que `lsblk` lit `/sys` et répond. La
> différence illustre bien la séparation entre les deux sources d'information.

Les journaux du noyau complètent le tableau :

```bash
sudo dmesg -T | tail -40                 # les derniers messages, datés
sudo dmesg -w                            # en continu
journalctl -k -b -1                      # le noyau, démarrage précédent
journalctl -f -u nom.service             # suivre un service
journalctl -p err -S "2 hours ago"       # les erreurs des deux dernières heures
journalctl -u nom.service -o json | jq -r .MESSAGE   # en JSON
```

`journalctl -o json` est encore une interface minimale qui sait se présenter
de façon plus riche quand on le demande. Le journal de `systemd` est un format
binaire indexé, et il consent pourtant à sortir en JSON, en texte simple, ou
au format syslog — parce que ses auteurs savaient qu'un pipeline voudrait le
lire.

### Le bureau

C'est le cas le plus contre-intuitif : même l'environnement graphique se
pilote en texte.

KDE enregistre sa configuration dans des fichiers `.ini` sous
`~/.config/`. Pas de base de données binaire, pas de registre : des fichiers
texte, modifiables avec `sed` si on y tient, et avec `kreadconfig6` et
`kwriteconfig6` si on veut que le bureau soit prévenu du changement.

```bash
kreadconfig6 --file kdeglobals --group General --key ColorScheme
kwriteconfig6 --file kdeglobals --group General --key ColorScheme BreezeDark
kwriteconfig6 --file kwinrc --group Desktops --key Number 4
qdbus6 org.kde.KWin /KWin reconfigure     # demander à KWin de relire
```

Le fichier modifié est lisible, versionnable, et comparable d'une machine à
l'autre avec `diff`. C'est ce qui permet de garder sa configuration de bureau
dans un dépôt Git, à côté de ses fichiers de configuration de shell.

GNOME a fait l'autre choix : la configuration vit dans `dconf`, une base de
données binaire. Le pilotage reste possible, mais il passe obligatoirement par
un outil :

```bash
gsettings list-recursively org.gnome.desktop.interface
gsettings get org.gnome.desktop.interface color-scheme
gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark'
dconf dump /org/gnome/desktop/ > sauvegarde.ini     # exporter en texte
dconf load /org/gnome/desktop/ < sauvegarde.ini     # réimporter
```

La comparaison est instructive, et elle rejoint la section *Texte contre
objets : la comparaison honnête*. `dconf` est plus rapide qu'un fichier
`.ini`, il notifie les changements, il valide les types grâce à un schéma. Il
est techniquement meilleur. Mais il faut `dconf dump` pour regarder ce qu'il
contient, et un `diff` entre deux machines demande deux exports. Le fichier
texte de KDE est plus lent et moins sûr ; il est inspectable avec `cat`.

Et le reste du bureau se pilote aussi :

```bash
wmctrl -l                               # lister les fenêtres (X11)
wmctrl -a "Firefox"                     # activer une fenêtre par son titre
xdotool key ctrl+alt+t                  # simuler une frappe (X11)
xdotool search --name Firefox windowsize 1200 800
xrandr --output HDMI-1 --mode 1920x1080 --right-of eDP-1   # agencer les écrans
wlr-randr --output HDMI-A-1 --mode 1920x1080               # équivalent Wayland
notify-send "Titre" "Message"           # une notification de bureau
xdg-open document.pdf                   # ouvrir avec l'application par défaut
xclip -selection clipboard < fichier    # mettre dans le presse-papiers (X11)
wl-copy < fichier                       # équivalent Wayland
wl-paste > fichier
playerctl play-pause                    # contrôler le lecteur multimédia
brightnessctl set 50%                   # la luminosité de l'écran
bluetoothctl                            # un shell interactif pour le Bluetooth
bluetoothctl devices
bluetoothctl connect AA:BB:CC:DD:EE:FF
```

`xdg-open` mérite d'être signalé : il lit les fichiers `.desktop` et la base
des types MIME pour décider quelle application ouvre quel fichier. Cette base
est, elle aussi, un ensemble de fichiers texte sous `/usr/share/applications/`
et `~/.local/share/applications/`. L'association entre un type de fichier et
une application — fonctionnalité qu'on configure dans un panneau de réglages —
est une ligne dans un fichier `.ini`.

Le point d'ensemble de cette section tient en une phrase : les bureaux ne sont
pas des systèmes fermés qui *tolèrent* une ligne de commande. Ils sont bâtis
sur des fichiers de configuration et sur un bus de messages, et la ligne de
commande accède aux deux. La section suivante décrit ce bus.

---

## 7.5 D-Bus, le bus de l'espace utilisateur

Si tout se pilote en ligne de commande, ce n'est pas par accident ni par
gentillesse des auteurs d'environnements de bureau. C'est parce qu'il existe
un mécanisme général d'appel entre programmes, que presque tous les services
de l'espace utilisateur exposent leur interface dessus, et qu'il a des clients
en ligne de commande.

Ce mécanisme s'appelle D-Bus. Il mérite une section parce qu'il est la réponse
à la question « comment est-ce possible ? ».

### Le modèle

D-Bus est un bus de messages. Il y en a deux : le **bus système**, unique sur
la machine, pour les services privilégiés — réseau, alimentation, montages —
et un **bus de session** par utilisateur connecté, pour les applications de
bureau.

Quatre notions suffisent à s'en servir.

| Notion | Ce que c'est | Exemple |
|---|---|---|
| Nom de service | qui on appelle | `org.freedesktop.NetworkManager` |
| Chemin d'objet | quel objet, chez lui | `/org/freedesktop/NetworkManager` |
| Interface | quel jeu de méthodes | `org.freedesktop.DBus.Properties` |
| Membre | quelle méthode, propriété ou signal | `GetAll`, `StateChanged` |

Un appel D-Bus se résume donc à : « sur ce bus, au service X, à l'objet Y, par
l'interface Z, appelle la méthode M avec ces arguments ». Et le bus permet
aussi la diffusion de **signaux** : un service annonce un événement, et tous
les abonnés le reçoivent.

### Explorer

Le point crucial est que D-Bus est **introspectable** : un service décrit ses
propres interfaces, et un client peut donc découvrir ce qui est appelable sans
documentation.

```bash
busctl list                           # tous les services du bus système
busctl --user list                    # ceux du bus de session
busctl tree org.freedesktop.NetworkManager        # les objets d'un service
busctl introspect org.freedesktop.NetworkManager \
       /org/freedesktop/NetworkManager            # méthodes, propriétés, signaux
busctl get-property org.freedesktop.NetworkManager \
       /org/freedesktop/NetworkManager \
       org.freedesktop.NetworkManager State
busctl monitor                        # observer tout le trafic du bus
busctl --user monitor org.kde.KWin    # observer un service précis
```

`busctl introspect` est l'équivalent, pour D-Bus, du `Get-Member` de
PowerShell cité à la section *Texte contre objets : la comparaison honnête* :
une interface qui se décrit elle-même, consultable depuis un terminal. La
différence avec un pipeline d'objets est que l'introspection porte ici sur un
**service**, pas sur une donnée en transit.

`busctl monitor` est l'outil de découverte le plus efficace qui existe pour
comprendre un bureau. On le lance, on clique sur le bouton de volume, et on
lit le message qui part. Ce message, on peut ensuite le réémettre soi-même.

### Appeler

```bash
# le bus système : redémarrer un service
busctl call org.freedesktop.systemd1 /org/freedesktop/systemd1 \
       org.freedesktop.systemd1.Manager RestartUnit ss "sshd.service" "replace"

# mettre en veille
busctl call org.freedesktop.login1 /org/freedesktop/login1 \
       org.freedesktop.login1.Manager Suspend b true

# le bus de session : une notification de bureau
gdbus call --session \
  --dest org.freedesktop.Notifications \
  --object-path /org/freedesktop/Notifications \
  --method org.freedesktop.Notifications.Notify \
  "monscript" 0 "" "Titre" "Corps du message" "[]" "{}" 5000

# demander à KWin de se reconfigurer
qdbus6 org.kde.KWin /KWin reconfigure

# la syntaxe historique
dbus-send --session --print-reply \
  --dest=org.freedesktop.DBus / org.freedesktop.DBus.ListNames
```

Les lettres après le nom de la méthode — `ss`, `b` — sont la **signature** des
arguments : `s` pour une chaîne, `b` pour un booléen, `i` pour un entier, `a`
pour un tableau, `v` pour une variante. C'est un système de types, et c'est la
seule partie de D-Bus qui demande un peu d'attention.

Quatre clients pour le même bus : `busctl` vient de systemd, `gdbus` de GLib,
`qdbus6` de Qt, `dbus-send` de l'implémentation de référence. Ils font tous la
même chose avec des syntaxes différentes — un rappel que D-Bus est un
protocole, pas un programme.

### Ce que cela permet

L'intérêt pratique est qu'un script shell devient un client de plein droit des
services du bureau. Quelques exemples qui marchent :

```bash
# empêcher la mise en veille pendant une tâche longue
systemd-inhibit --what=idle:sleep make -j8

# l'état de la batterie, par le service UPower
busctl get-property org.freedesktop.UPower \
       /org/freedesktop/UPower/devices/battery_BAT0 \
       org.freedesktop.UPower.Device Percentage

# le titre du morceau en cours, par l'interface MPRIS, quel que soit le lecteur
playerctl metadata --format '{{artist}} — {{title}}'

# verrouiller la session
loginctl lock-session

# monter un disque sans droits root, par udisks2
udisksctl mount -b /dev/sdb1
```

`playerctl` mérite une remarque, parce qu'il illustre la force du mécanisme.
MPRIS est une interface D-Bus standardisée que les lecteurs multimédias
implémentent — VLC, Spotify, Firefox, un lecteur de podcast. `playerctl` parle
à n'importe lequel d'entre eux, sans rien savoir d'aucun. Une interface
commune, une implémentation par programme, un client unique : c'est la
philosophie du chapitre, appliquée à des messages plutôt qu'à du texte.

### D-Bus et l'idée du chapitre

D-Bus n'est pas du texte. Son protocole filaire est binaire, typé, et il
utilise un socket plutôt qu'un tube. À première vue, il contredit l'idée de
ce livre.

Il la confirme en réalité sur le point essentiel. Ce qui compte n'est pas que
l'interface soit faite de caractères, mais qu'elle soit **publique,
documentée, introspectable, et accessible sans privilège particulier**. Un
service de bureau ne cache rien : il annonce ses méthodes, et quiconque sait
parler le protocole peut les appeler. Le fait qu'un client en ligne de
commande existe pour chaque implémentation du protocole en découle.

La leçon est la même que celle de la partie *Le terminal* sur la séparation
des couches du terminal : ce qui rend un système pilotable n'est pas la
simplicité de son interface, c'est l'absence de porte réservée.

### Ce que le bureau n'expose pas

L'absence de porte réservée ne garantit pas qu'il y ait une porte partout.
Pour le noyau et les services système, les interfaces sont documentées et
stables. Pour les applications de bureau, le pilotage en ligne de commande se
heurte à trois obstacles pratiques :

- leurs interfaces D-Bus ne sont pas des contrats publics, et changent sans
  préavis d'une version à l'autre ;
- elles ne sont presque jamais documentées : on les découvre avec `busctl
  monitor`, ce qui tient plus de la rétro-ingénierie que de la lecture d'une
  spécification ;
- certaines fonctions ne sont pas exposées du tout, parce que personne n'a eu
  besoin de les appeler de l'extérieur.

Rien n'est réservé par conception, mais certaines pièces n'ont pas encore de
porte. Le système n'exclut personne ; il manque un correctif, et rien
n'empêche de l'écrire.

---

## 7.6 Conteneurs : isoler sans virtualiser

Le dernier domaine est celui qui paraît le plus éloigné des outils de texte,
et qui en est le plus proche.

### Ce qu'est un conteneur

Un conteneur est un ensemble de processus que le noyau a placés dans des vues
séparées du système. Il n'y a pas de machine émulée, pas de second noyau, pas
de matériel virtuel. Les processus du conteneur tournent sur le noyau de
l'hôte, visibles dans son `ps`, ordonnancés par son ordonnanceur. Seulement,
ils voient un autre système de fichiers racine, une autre liste de processus,
un autre réseau.

Deux mécanismes du noyau produisent cet effet, et ce sont les seuls.

Les **espaces de noms** (*namespaces*) cloisonnent la vue :

| Espace de noms | Ce qu'il isole |
|---|---|
| `mount` | l'arborescence des systèmes de fichiers |
| `pid` | la liste des processus et leur numérotation |
| `net` | les interfaces, les routes, les ports |
| `uts` | le nom d'hôte |
| `ipc` | les files de messages et la mémoire partagée |
| `user` | la correspondance des identifiants d'utilisateurs |
| `cgroup` | la vue de la hiérarchie des groupes de contrôle |
| `time` | l'horloge de référence |

Les **groupes de contrôle** (*cgroups*) limitent la consommation : processeur,
mémoire, entrées-sorties, nombre de processus.

Et ces deux mécanismes s'observent — comme le reste du noyau — à travers des
fichiers :

```bash
ls -l /proc/$$/ns/                  # les espaces de noms du shell courant
cat /proc/$$/cgroup                 # son groupe de contrôle
lsns                                # tous les espaces de noms de la machine
lsns -t net                         # seulement les espaces réseau
systemd-cgls                        # la hiérarchie des cgroups, en arbre
systemd-cgtop                       # la consommation par cgroup, comme top
```

La conséquence, qui surprend souvent : on peut créer un conteneur à la main,
sans aucun logiciel de conteneurisation.

```bash
unshare --pid --fork --mount-proc bash     # un espace de processus
unshare --net bash                          # un espace réseau, sans interface
unshare --uts bash -c 'hostname essai; hostname'
unshare --user --map-root-user bash         # être root, sans l'être
```

Dans le shell ouvert par la première commande, `ps aux` ne montre que deux
processus, et `bash` y porte le numéro 1. Aucun démon, aucune image, aucun
registre : juste un appel système.

> **Note.** `unshare` fait partie de `util-linux` et est présent partout. Les
> quotas d'espaces de noms se lisent dans `/proc/sys/user/` —
> `max_user_namespaces`, `max_pid_namespaces`, `max_net_namespaces` et leurs
> voisins —, et ils sont larges par défaut sur les distributions récentes. Le
> `kernel.unprivileged_userns_clone` qu'on voit souvent cité est un ajout de
> Debian et d'Ubuntu ; il n'existe pas sur Fedora ni dans le noyau amont.
>
> Ces commandes demandent surtout de ne pas être déjà enfermé. Depuis
> l'intérieur d'un conteneur, seul `unshare --user` passe en général ;
> `--pid`, `--net` et `--uts` sont refusés par la politique du conteneur
> englobant, avec `unshare: unshare failed: Operation not permitted`, et le
> quota du noyau n'y est pour rien.

### `podman` et `docker`

Les outils de conteneurisation ajoutent à ces deux mécanismes trois choses qui
ne sont pas dans le noyau : un format d'image en couches, un registre pour les
distribuer, et un langage pour les construire.

`docker` est le plus connu. `podman` fait la même chose avec deux différences
qui comptent : il n'a **pas de démon** — chaque conteneur est un processus
fils de la commande qui l'a lancé — et il fonctionne **sans privilèges root**,
grâce aux espaces de noms d'utilisateurs. Sa ligne de commande est compatible
avec celle de Docker, au point que `alias docker=podman` suffit généralement.

```bash
podman run -it --rm fedora:latest bash         # un conteneur jetable
podman run -d --name web -p 8080:80 nginx      # en arrière-plan, avec un port
podman run -v "$PWD:/travail:Z" -w /travail fedora make  # monter le répertoire courant
podman ps                                      # les conteneurs en cours
podman ps -a                                   # y compris ceux arrêtés
podman images                                  # les images locales
podman exec -it web bash                       # entrer dans un conteneur
podman logs -f web                             # suivre sa sortie
podman inspect web                             # tout savoir, en JSON
podman stop web && podman rm web
podman system prune -a                         # nettoyer
podman generate systemd --new --name web       # produire une unité systemd
```

L'option `:Z` du montage est propre aux systèmes à SELinux : elle réétiquette
le répertoire pour que le conteneur y accède. C'est la première chose à
essayer quand un montage échoue avec « permission denied » sur Fedora.

Et `podman inspect` donne du JSON, donc `jq` reprend la main :

```bash
podman inspect web | jq -r '.[0].NetworkSettings.IPAddress'
podman ps --format json | jq -r '.[] | "\(.Names[0]) \(.State)"'
podman ps --format '{{.Names}} {{.Status}}'     # ou le format intégré
```

Les commandes modernes ont presque toutes `--format json`, et c'est le signe
d'un écosystème qui a tiré la leçon du chapitre *Fichiers, formats et
objets* : la sortie lisible pour
l'humain reste la sortie par défaut, et une sortie structurée est disponible
pour les programmes.

### Construire une image

Le fichier de construction s'appelle `Containerfile` — ou `Dockerfile`, les
deux noms sont reconnus. C'est une suite d'instructions, et chacune produit
une couche du système de fichiers de l'image.

```dockerfile
FROM fedora:43

RUN dnf install -y gcc make git vim-enhanced \
    && dnf clean all

COPY ./scripts/install-outils.sh /tmp/install-outils.sh
RUN chmod +x /tmp/install-outils.sh \
    && /tmp/install-outils.sh \
    && rm -f /tmp/install-outils.sh

WORKDIR /travail
ENV LANG=fr_FR.UTF-8
CMD ["bash"]
```

```bash
podman build -t mon-env:1 .
podman build -t mon-env:1 -f Containerfile.dev .
podman history mon-env:1          # les couches, avec leur taille
```

Deux points de méthode, qui sont les seuls pièges réels de cet exercice.

**Une couche est immuable.** Un fichier supprimé par une instruction `RUN`
ultérieure reste dans la couche où il a été créé, et continue d'occuper de la
place dans l'image — et d'être extractible. D'où l'enchaînement avec `&&`
ci-dessus : la copie, l'exécution et la suppression doivent tenir dans **la
même instruction** `RUN` pour que le fichier n'existe dans aucune couche
finale. C'est aussi pourquoi un secret passé par `COPY` reste dans l'image
pour toujours, même supprimé ensuite.

**L'ordre détermine le cache.** Chaque instruction est mise en cache, et la
première qui change invalide toutes les suivantes. On place donc ce qui change
rarement — l'installation des paquets — avant ce qui change souvent — la copie
du code source.

### Les environnements de développement en conteneur

C'est l'usage qui a le plus progressé ces dernières années, et il vaut d'être
décrit parce qu'il résout un vrai problème : séparer les outils de
développement de la machine qui les héberge.

Le constat de départ est banal. Un projet Python demande une version précise
de l'interpréteur ; un autre en demande une incompatible. Un projet Rust a
besoin d'une version de la chaîne de compilation ; un autre d'une plus
ancienne. Les installer tous sur la même machine finit par produire un
environnement que personne ne sait reproduire, et le classique « ça marche
chez moi ».

Un conteneur de développement contient la chaîne de compilation et les
bibliothèques du projet, et rien d'autre. La machine hôte garde l'éditeur, le
terminal et la configuration personnelle. La séparation est nette : **la
chaîne de construction est propre au projet, les outils d'édition restent
locaux.**

Les prérequis sont modestes — SSH suffit, et il est déjà installé partout. Le
code peut être partagé par un montage du répertoire local, ou vivre
entièrement dans le conteneur. Dans le premier cas, l'éditeur de l'hôte
travaille sur les fichiers normalement ; dans le second, on y accède par
SSHFS, ou on édite à distance avec les fonctions intégrées de l'éditeur —
`netrw` et `:e scp://…` pour Vim.

Deux manières de mettre cela en place.

**Avec `devcontainer.json`.** Microsoft a popularisé un fichier de description
que l'éditeur lit pour construire ou rejoindre l'environnement. La
spécification est publique, et documentée sur `containers.dev`. VS Code le
gère par une extension ; d'autres éditeurs par un greffon. Le fichier décrit
l'image, les montages, les ports, les variables d'environnement, et les
extensions à charger dans l'éditeur. Derrière, l'éditeur appelle `docker` ou
`podman` avec un `Containerfile`.

```json
{
  "name": "projet-rust",
  "build": { "dockerfile": "Containerfile" },
  "workspaceFolder": "/travail",
  "mounts": ["source=${localWorkspaceFolder},target=/travail,type=bind,Z"],
  "forwardPorts": [8080],
  "postCreateCommand": "cargo fetch"
}
```

**Sans `devcontainer.json`.** Rien n'oblige à passer par ce fichier. Un
`Containerfile` et une commande suffisent, et le résultat est plus
transparent :

```bash
podman build -t dev-rust .
podman run -it --rm \
    -v "$PWD:/travail:Z" -w /travail \
    -p 8080:8080 \
    dev-rust bash
```

Dans un environnement purement textuel, c'est la voie à préférer : il n'y a
rien à installer dans un éditeur, et la commande est lisible. Deux détails de
confort valent d'être prévus.

Le premier est la configuration du terminal. Si le conteneur héberge le
travail plutôt que de simplement le compiler, il faut y retrouver son
`.bashrc`, son `.vimrc` et son `.tmux.conf`. Deux solutions : les inclure dans
l'image à la construction, ou les monter depuis l'hôte, ce qui permet de les
modifier sans reconstruire.

```bash
podman run -it --rm \
    -v "$HOME/.vimrc:/root/.vimrc:ro,Z" \
    -v "$HOME/.tmux.conf:/root/.tmux.conf:ro,Z" \
    -v "$PWD:/travail:Z" -w /travail \
    dev-rust bash
```

Le second est l'outillage d'édition. Le `devcontainer.json` sert, entre
autres, à charger dans l'éditeur un serveur de langage — un programme qui
fournit complétion, navigation et diagnostics selon le protocole LSP. En
console, il faut l'installer dans le conteneur et le configurer dans son
éditeur. Le site `langserver.org` recense les serveurs disponibles par
langage, et il y en a pour tous les langages courants.

Le reste est à l'avenant. Le débogueur se connecte par SSH à la cible, la
compilation se fait dans le conteneur à la demande de l'hôte, le formatage
peut être local ou distant selon ce qui est installé où. Chaque pièce est un
programme séparé, reliée aux autres par un protocole texte ou par un socket.

> **Note.** `podman` et `docker` ne sont pas installés dans le conteneur de
> rédaction — on ne lance pas facilement un conteneur depuis l'intérieur d'un
> autre. Les commandes de cette section sont données d'après la documentation
> de Podman, qui est l'outil installé par défaut sur Fedora. `lsns` et la
> lecture de `/proc/$$/ns/` fonctionnent, elles, dans un shell ordinaire ;
> d'`unshare`, seule la forme `--user` passe ici, pour la raison dite plus
> haut.

### Les autres façons d'isoler

Les conteneurs ne sont pas le seul outil d'isolation, et ils ne sont pas
toujours le bon.

| Outil | Pour quoi |
|---|---|
| `podman`, `docker` | applications et environnements complets, images distribuables |
| `systemd-nspawn` | un système complet dans un répertoire, sans image |
| `bwrap` (bubblewrap) | isoler un seul programme, finement ; la base de Flatpak |
| `firejail` | isoler une application de bureau, par profils |
| `chroot` | l'ancêtre : changer la racine, sans autre isolation |
| `flatpak` | distribuer une application de bureau avec son isolation |
| `toolbox`, `distrobox` | un conteneur intégré à l'hôte, pour le développement |
| machine virtuelle (`qemu`) | quand il faut un autre noyau, ou une isolation forte |

`distrobox` mérite une mention pour l'usage quotidien : il crée un conteneur
dont le répertoire personnel est celui de l'hôte et dont les applications
graphiques s'affichent normalement. On y installe une distribution différente
— une Debian stable sur une Fedora, par exemple — et on l'utilise comme un
shell de plus.

Et la distinction avec une machine virtuelle doit rester claire. Un conteneur
partage le noyau de l'hôte : il est léger, il démarre en quelques
millisecondes, et son isolation dépend de la correction du noyau. Une machine
virtuelle émule le matériel : elle est lourde, elle démarre en quelques
secondes, et son isolation est beaucoup plus forte. Pour isoler un
environnement de développement, le conteneur suffit. Pour exécuter du code
dont on se méfie, la machine virtuelle est le bon outil.

---

## 7.7 Ce que les outils nous apprennent

Ce chapitre a parcouru deux territoires. Il faut maintenant dire ce qu'ils ont
en commun, parce que c'est le véritable sujet du livre.

### Cinq constats

**Un : l'interface minimale est ce qui rend la composition possible.** Un flux
d'octets ne porte ni type, ni schéma, ni nom de champ. C'est un défaut, mesuré
au chapitre *Fichiers, formats et objets*. C'est aussi la raison pour laquelle
`jq`, écrit en 2012, s'emboîte derrière `curl`, publié sous ce nom en 1998,
sans qu'aucun des deux n'ait eu à connaître l'autre. Une interface riche
demande une convention préalable ; une interface minimale n'en demande aucune.
Le prix est payé à chaque étage, le bénéfice est perçu à chaque outil nouveau.

**Deux : chaque outil sait formater sa sortie.** `find -printf`, `stat -c`,
`rpm --queryformat`, `nmcli -t -f`, `podman --format`, `ip -j`, `curl -w`,
`journalctl -o json`, `ffprobe -print_format json`. Ce n'est pas une
coïncidence : c'est la conséquence obligée du choix de l'interface texte. Un
outil qui écrit dans un tube doit laisser l'appelant décider de la forme,
sinon il force l'appelant à l'analyser. Les outils des années 2010 et 2020 ont
poussé l'idée jusqu'au JSON, ce qui est l'aveu que le texte brut avait une
limite — et la preuve qu'on pouvait la dépasser sans changer le tube.

**Trois : le noyau n'a pas d'interface réservée.** `/proc` et `/sys` exposent
l'état du système sous forme de fichiers textes, pas sous forme d'une
bibliothèque. Toute application graphique qui affiche une température lit le
même fichier qu'un `cat`. Il n'existe pas de porte dérobée par laquelle les
programmes graphiques auraient un accès privilégié, parce qu'il n'y a qu'une
porte.

**Quatre : les services de l'espace utilisateur annoncent leur interface.**
D-Bus est introspectable : un service décrit ses méthodes, et un client en
ligne de commande les appelle comme n'importe quel autre client. `busctl
monitor` pendant un clic sur une icône montre le message qui part — et ce
message, on peut le réémettre. Ce n'est pas du texte, et cela ne contredit pas
l'idée du livre : ce qui compte est l'absence d'accès réservé.

**Cinq : les mécanismes sont plus petits qu'on ne croit.** Un conteneur, c'est
deux fonctionnalités du noyau, observables dans `/proc` et déclenchables par
`unshare`. La gestion de paquets, c'est une base de données locale et un
format de requête. La configuration de KDE, c'est des fichiers `.ini`. Chaque
fois qu'on descend d'un cran, on trouve quelque chose de plus simple que
l'interface qui le présente — et de pilotable.

### La conséquence pratique

Ces cinq constats produisent une méthode, et c'est elle qu'il faut retenir du
chapitre.

Quand on se demande si une chose est automatisable sous Linux, la réponse est
presque toujours oui, et le chemin pour la trouver est toujours le même :
identifier le service ou le fichier qui porte l'état, trouver le client en
ligne de commande qui lui parle, lui demander une sortie structurée, et
laisser les outils de la première moitié de ce chapitre faire le reste.

C'est ce que faisait le pipeline d'exemple de la section *Le texte comme
interface commune*, et c'est ce que faisait le `comm -13` de l'audit réseau de
la section *Réseau*. Le même `awk` qui calcule un salaire moyen compte les
codes de réponse HTTP, et le même `sort` trie des noms de paquets par taille.
Les outils n'ont pas de domaine : ils ont une forme d'entrée.

### Le lien avec le reste du livre

La première partie a présenté `bash` comme un langage d'ordonnancement de
commandes — un chef de gare qui aiguille des flux sans savoir ce qu'ils
contiennent. Cette partie a montré les trains. La partie *Le terminal*
montrera que le terminal lui-même est fait de couches qu'on peut remplacer
sans que les autres s'en aperçoivent, et la partie consacrée à groff montrera
qu'un flux de texte suffit à produire un livre composé.

Les quatre chapitres décrivent la même architecture vue de quatre endroits :
des programmes petits, une interface commune, aucune porte réservée, et une
compatibilité qui se compte en décennies. Ce n'est pas de la nostalgie pour
des outils anciens. C'est le constat qu'un choix de conception fait en 1973 —
faire circuler des octets plutôt que des structures — produit encore
aujourd'hui des possibilités que ses auteurs n'avaient pas imaginées, et que
`jq`, `podman` et `wpctl` sont la preuve que le mécanisme accepte toujours des
outils neufs.

---

## Pour aller plus loin

**Les outils de texte.** *The AWK Programming Language*, d'Aho, Weinberger et
Kernighan, deuxième édition en 2023 : soixante pages pour tout `awk`, par ses
auteurs, et c'est le meilleur livre technique court jamais écrit. *sed & awk*
de Dougherty et Robbins, chez O'Reilly, pour le détail de `sed`. *Mastering
Regular Expressions* de Jeffrey Friedl pour les expressions régulières, y
compris les moteurs et leurs performances. Les manuels GNU de `grep`, `sed` et
`gawk` sont complets et bien écrits : `info gawk` en particulier.

**La ligne de commande en général.** *The Linux Command Line* de William
Shotts, libre et régulièrement mis à jour, est la meilleure introduction
d'ensemble ; une copie est dans les références de ce livre. *Classic Shell
Scripting* de Robbins et Beebe pour l'écriture de scripts portables. *The Art
of Unix Programming* d'Eric Raymond pour la philosophie, à lire avec un peu de
recul critique.

**Les formats structurés.** Le manuel de `jq` (`jqlang.github.io/jq`), celui
de Miller (`miller.readthedocs.io`), et le livre de Nushell
(`nushell.sh/book`) pour l'approche par tables typées.

**Le système.** La documentation de `systemd` sur
`freedesktop.org/software/systemd`, la spécification D-Bus sur
`dbus.freedesktop.org/doc/dbus-specification.html`, et le tutoriel D-Bus sur
la même adresse. `man 7 namespaces` et `man 7 cgroups` pour les mécanismes
d'isolation, qui sont parmi les pages de manuel les mieux écrites du système.

**Les conteneurs.** La documentation de Podman
(`docs.podman.io/en/stable/Commands.html`), celle de Docker
(`docs.docker.com/reference/cli/docker/`) qui éclaire parfois les subtilités
des commandes de Podman, la spécification des conteneurs de développement sur
`containers.dev`, et `langserver.org` pour choisir un serveur de langage.

**La gestion de versions.** *Pro Git* de Scott Chacon, libre sur
`git-scm.com/book/fr`, en français.

---

## Note de production

Ce chapitre est un brouillon, et l'état de vérification de ses exemples est le
suivant.

**Exécutés et vérifiés** sur la machine de rédaction — gawk 5.3.2, GNU sed
4.9, GNU grep 3.12, jq 1.8.1, coreutils, `rpm`, `tar` avec `zstd`, `lsblk`,
`od`, `xxd` : tous les exemples des chapitres *Le texte comme interface
commune*, *`grep`, `sed` et `awk`* et *Fichiers, formats et objets*, ceux de
la section *Paquets et provenance des fichiers* qui utilisent `rpm`, plus les
lectures de `/proc` de la section *L'inventaire, par domaine*. Les sorties
reproduites dans le texte sont les sorties réelles.

**Donnés d'après la documentation**, non exécutés, faute d'un environnement
complet : les exemples des sections *Réseau*, *Son, périphériques et bureau*,
*D-Bus, le bus de l'espace utilisateur* et *Conteneurs : isoler sans
virtualiser*. Le conteneur de rédaction n'a pas `systemd` comme PID 1, n'a
pas de bus D-Bus, et n'a ni `nmcli`, ni `pactl`, ni `podman`. `ip` et `ss`,
en revanche, y ont été installés pour la relecture, et toutes leurs formes de
lecture ont été exécutées : `ip addr`, `ip -br addr`, `ip link`, `ip route`,
`ip route get`, `ip neigh`, `ip -s link`, `ip netns list`, les deux
`ip -j … | jq`, et `ss` avec `-tuln`, `-tp`, `-tn state established`, `-s`,
`-lx` et le filtre `dst`. Les formes qui écrivent — `ip addr add`,
`ip link set`, `ip route add` — n'ont volontairement pas été lancées : le
conteneur partage la pile réseau de l'hôte. Ces sections doivent être relues
sur une machine Fedora complète avant publication.

**Points à vérifier** à cette relecture :

- le comportement exact de `wpctl set-volume` avec la syntaxe `5%+`, qui a
  changé entre les versions de WirePlumber ;
- la disponibilité de `kreadconfig6` et `kwriteconfig6` selon la version de
  Plasma, et le nom exact du service `org.kde.KWin` ;
- la signature de `org.freedesktop.Notifications.Notify`, stable depuis
  longtemps mais à confirmer ;
- les quotas d'espaces de noms de `/proc/sys/user/` sur une Fedora complète,
  `kernel.unprivileged_userns_clone` n'existant ni sur Fedora ni dans le
  noyau amont ;
- le nom du dépôt et la version de `fedora:43` dans le `Containerfile`, à
  aligner sur la version courante à la publication ;
- ~~la collation `fr_FR.UTF-8` de la note de la section *Les filtres, un par
  un*~~ : vérifiée, la locale française ayant été installée dans le conteneur
  pour la relecture. `Avion` passe bien avant `banane`, et les mots accentués
  se classent avec leur lettre de base et non après `z`.

**Illustrations à produire** pour ce chapitre :

1. l'entonnoir du pipeline de la section *Le texte comme interface commune* —
   produire, réduire, transformer, agréger, présenter — avec les débits
   indicatifs à chaque étage ;
2. le cycle d'exécution de `sed` : espace de travail, espace de réserve, et les
   six commandes qui les relient ;
3. le modèle d'`awk` : enregistrement, champs, règles, et les deux blocs
   `BEGIN` et `END` ;
4. les deux pipelines comparés de la section *Texte contre objets : la
   comparaison honnête* : texte réanalysé à chaque étage, contre objets
   traversants ;
5. les couches du son de la section *Son, périphériques et bureau* : ALSA,
   PipeWire, applications, avec le client en ligne de commande de chacune ;
6. les espaces de noms d'un conteneur de la section *Conteneurs : isoler sans
   virtualiser* : ce qui est partagé avec l'hôte, ce qui est cloisonné.
