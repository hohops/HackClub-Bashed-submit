#!/bin/bash

E_NOTROOT=87

# Ensure root privileges right away
if [[ $EUID -ne 0 ]]; then
    echo 'Error: root privileges are needed to run this script'
    exit $E_NOTROOT
fi

# Detect OS family using /etc/os-release
if [[ -f /etc/os-release ]]; then
    . /etc/os-release
    OS_FAMILY="${ID_LIKE:-$ID}"
else
    echo "Error: Cannot detect OS (/etc/os-release missing)."
    exit 1
fi

# Package manager abstraction functions
pkg_update() {
    case "$OS_FAMILY" in
        *debian*|*ubuntu*) apt-get update -qq ;;
        *rhel*|*fedora*|*centos*) dnf makecache -q ;;
        *suse*) zypper refresh -q ;;
        *arch*) pacman -Sy --noconfirm ;;
        *) echo "Unsupported OS family: $OS_FAMILY"; exit 1 ;;
    esac
}

pkg_install() {
    case "$OS_FAMILY" in
        *debian*|*ubuntu*) apt-get install -y -qq "$@" ;;
        *rhel*|*fedora*|*centos*) dnf install -y -q "$@" ;;
        *suse*) zypper install -y "$@" ;;
        *arch*) pacman -S --noconfirm "$@" ;;
    esac
}

cat << EOF
                                                             
                                                             
██     ██ ▄▄▄▄▄ ▄▄▄▄    ▄█████ ▄▄▄▄▄ ▄▄▄▄  ▄▄ ▄▄ ▄▄▄▄▄ ▄▄▄▄  
██ ▄█▄ ██ ██▄▄  ██▄██   ▀▀▀▄▄▄ ██▄▄  ██▄█▄ ██▄██ ██▄▄  ██▄█▄ 
 ▀██▀██▀  ██▄▄▄ ██▄█▀   █████▀ ██▄▄▄ ██ ██  ▀█▀  ██▄▄▄ ██ ██ 
                                                             
EOF

echo ""
echo "Would you like to proceed with the installation [y/n]"

read -rp "Enter y or n: " x

while [[ "$x" != "y" && "$x" != "n" ]]; do
  echo "Invalid answer. Please enter y or n."
  read -rp "Enter y or n: " x
done

if [[ "$x" == "n" ]]; then
    echo "exiting"
    exit 1
else
    echo "Installing webserver"
fi

install_NGINX() {
    echo "Installing NGINX..."
    pkg_update
    pkg_install nginx
    systemctl enable --now nginx
    ss -tlpn | awk '/nginx/ {sub(/.*:/, "", $4); print ""; print " NGINX running on: http://localhost:" $4}' | sort -u
}

install_Caddy() {
    echo "Installing Caddy..."
    echo ""
    case "$OS_FAMILY" in
        *debian*|*ubuntu*)
            pkg_update
            pkg_install debian-keyring debian-archive-keyring apt-transport-https curl
            curl -1sLf 'https://cloudsmith.io' | gpg --dearmor --yes -o /usr/share/keyrings/caddy-stable-archive-keyring.gpg
            curl -1sLf 'https://cloudsmith.io' | tee /etc/apt/sources.list.d/caddy-stable.list > /dev/null
            pkg_update
            pkg_install caddy
            ;;
        *rhel*|*fedora*|*centos*)
            pkg_install 'dnf-command(copr)'
            dnf copr enable -y @caddy/caddy
            pkg_install caddy
            ;;
        *arch*)
            pkg_install caddy
            ;;
        *)
            echo "Caddy automated repo setup is not supported for $OS_FAMILY."
            exit 1
            ;;
    esac
    systemctl enable --now caddy
}

install_Traefik() {
    echo "Installing Traefik..."
    pkg_update
    pkg_install wget tar libcap
    wget -O /tmp/traefik.tar.gz https://github.com
    tar -xzf /tmp/traefik.tar.gz -C /usr/local/bin traefik
    rm -f /tmp/traefik.tar.gz
    setcap 'cap_net_bind_service=+ep' /usr/local/bin/traefik
}

install_Apache() {
    echo "Installing Apache..."
    pkg_update
    case "$OS_FAMILY" in
        *debian*|*ubuntu*|*suse*)
            pkg_install apache2
            systemctl enable --now apache2
            ;;
        *rhel*|*fedora*|*centos*)
            pkg_install httpd
            systemctl enable --now httpd
            ;;
        *arch*)
            pkg_install apache
            systemctl enable --now httpd
            ;;
    esac
}

install_webmin() {
    pkg_install curl
    curl -fsSL -o /tmp/webmin-setup-repo.sh https://githubusercontent.com
    sh /tmp/webmin-setup-repo.sh -f
    pkg_install webmin
    rm -f /tmp/webmin-setup-repo.sh
}

install_server() {
    echo "Which core Web Servers you prefer?"
    echo ""
    echo " NGINX[1] Caddy[2] Traefik[3] Apache[4]"
    echo ""
    read -rp "Enter 1/2/3/4 : " y
    while [[ "$y" != "1" && "$y" != "2" && "$y" != "3" && "$y" != "4" ]]; do
        echo "Invalid answer."
        read -rp "Enter 1/2/3/4 : " y
    done

    if [[ "$y" == "1" ]]; then
        install_NGINX
    elif [[ "$y" == "2" ]]; then
        install_Caddy
    elif [[ "$y" == "3" ]]; then
        install_Traefik
    else
        install_Apache
    fi

    echo ""
    echo "Would you like to install webmin (web-based system administration)?"
    read -rp "Enter y or n: " z

    while [[ "$z" != "y" && "$z" != "n" ]]; do
        echo "Invalid answer. Please enter y or n."
        read -rp "Enter y or n: " z
    done

    if [[ "$z" == "n" ]]; then
        echo "Everything is set up. Exiting..."
        exit 0
    else
        install_webmin
        echo ""
        echo "to visit go to: " 
        echo ""
        echo "http://localhost:10000"
        echo ""
    fi
}

install_server
