#!/bin/bash

# Typo
bold=$(tput bold)
underline=$(tput sgr 0 1)
reset=$(tput sgr0)

rouge=$(	tput setaf 1)
vert=$(		tput setaf 2)
jaune=$(	tput setaf 3)
bleu=$(		tput setaf 4)
violet=$(	tput setaf 5)
cyan=$(		tput setaf 6)
gris=$(		tput setaf 7)

# Fonctions
shw_norm () { echo -en "${bold}$(tput setaf 9)${@}${reset}";	}
shw_info () { echo -en "${bold}${cyan}${@}${reset}";		}
shw_OK ()   { echo -en "${bold}${vert}OK!${@}${reset}";		}
shw_warn () { echo -en "${bold}${violet}${@}${reset}";		}
shw_err ()  { echo -en "${bold}${rouge}${@}${reset}";		}
gris() 	    { echo -en "${bold}${gris}${@}${reset}";		}
header()    { echo -e "${bold}${jaune}$*${reset}";		}
headerU()   { echo -e "${underline}${bold}${jaune}$*${reset}";  }

clear && echo -e "\n\n"
header "======================================================="
header "===          Setting up your Raspberry Pi           ==="
headerU "=======================================================\n"

if [ $# -eq 0 ]
  then
    shw_warn "No arguments supplied, please choose the roles to install\n"
    shw_warn "exiting...\n"
    exit 1
fi

# Arrêt à la première erreur à partir d'ici
set -eo pipefail

sudo apt update
sudo apt install ansible git -y

installdir="$(mktemp -d /tmp/pi-XXXXXX)"
# Nettoyage du clone à la sortie, même en cas d'erreur
trap 'shw_info "cleaning up...\n\n"; rm -rf "$installdir"' EXIT

if ! git clone https://github.com/atao/raspberrypi-setup.git "$installdir"; then
    shw_err "git clone failed\n"
    shw_err "exiting...\n"
    exit 1
fi

cd "$installdir"
# Les arguments suivants (ex. -e ap_psk=...) sont transmis à ansible-playbook
ansible-playbook playbook.yml -i hosts --tags "$1" "${@:2}"
cd - >/dev/null

# Mise à jour des paquets, sautée si le système a été mis à jour il y a
# moins d'une heure (relances successives du script, dist-upgrade du rôle
# standard, unattended-upgrades...).
# L'heure vient du journal d'apt : date (« Start-Date: ») du dernier bloc
# contenant une ligne « Upgrade: ». apt n'écrit rien quand il n'y a rien à
# mettre à jour : l'upgrade est alors relancé, sans effet.
apt_history="${APT_HISTORY_LOG:-/var/log/apt/history.log}"
upgrade_interval=3600

last_upgrade=$(
    awk '/^Start-Date:/ {date = $2 " " $3} /^Upgrade:/ {last = date}
         END {print last}' "$apt_history" 2>/dev/null || true
)
last_upgrade_epoch=$(date -d "$last_upgrade" +%s 2>/dev/null || echo 0)
[ -n "$last_upgrade" ] || last_upgrade_epoch=0

if [ $(( $(date +%s) - last_upgrade_epoch )) -lt "$upgrade_interval" ]; then
    shw_info "Packages upgraded less than an hour ago ($last_upgrade), skipping upgrade.\n\n"
else
    shw_info "Upgrade packages...\n\n"
    sudo apt upgrade -y
fi

shw_OK " Enjoy!\n"
exit 0
