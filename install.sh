#!/bin/bash

# Text styles
bold=$(tput bold)
underline=$(tput sgr 0 1)
reset=$(tput sgr0)

red=$(		tput setaf 1)
green=$(	tput setaf 2)
yellow=$(	tput setaf 3)
blue=$(		tput setaf 4)
magenta=$(	tput setaf 5)
cyan=$(		tput setaf 6)
grey=$(		tput setaf 7)

# Functions
shw_norm () { echo -en "${bold}$(tput setaf 9)${@}${reset}";	}
shw_info () { echo -en "${bold}${cyan}${@}${reset}";		}
shw_OK ()   { echo -en "${bold}${green}OK!${@}${reset}";		}
shw_warn () { echo -en "${bold}${magenta}${@}${reset}";		}
shw_err ()  { echo -en "${bold}${red}${@}${reset}";		}
shw_grey () { echo -en "${bold}${grey}${@}${reset}";		}
header()    { echo -e "${bold}${yellow}$*${reset}";		}
headerU()   { echo -e "${underline}${bold}${yellow}$*${reset}";  }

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

# Stop at the first error from here on
set -eo pipefail

sudo apt update
sudo apt install ansible git -y

installdir="$(mktemp -d /tmp/pi-XXXXXX)"
# Remove the clone on exit, even after an error
trap 'shw_info "cleaning up...\n\n"; rm -rf "$installdir"' EXIT

if ! git clone https://github.com/atao/raspberrypi-setup.git "$installdir"; then
    shw_err "git clone failed\n"
    shw_err "exiting...\n"
    exit 1
fi

cd "$installdir"
# Extra arguments (e.g. -e ap_psk=...) are passed on to ansible-playbook
ansible-playbook playbook.yml -i hosts --tags "$1" "${@:2}"
cd - >/dev/null

# Package upgrade, skipped when the system was upgraded less than an hour
# ago (successive runs of the script, dist-upgrade of the standard role,
# unattended-upgrades...).
# The time comes from apt's log: date ("Start-Date:") of the last block
# containing an "Upgrade:" line. apt logs nothing when there is nothing to
# upgrade: the upgrade then runs again, with nothing to do.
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
