!#/bin/bash

cat << EOF
                                                             
                                                             
██     ██ ▄▄▄▄▄ ▄▄▄▄    ▄█████ ▄▄▄▄▄ ▄▄▄▄  ▄▄ ▄▄ ▄▄▄▄▄ ▄▄▄▄  
██ ▄█▄ ██ ██▄▄  ██▄██   ▀▀▀▄▄▄ ██▄▄  ██▄█▄ ██▄██ ██▄▄  ██▄█▄ 
 ▀██▀██▀  ██▄▄▄ ██▄█▀   █████▀ ██▄▄▄ ██ ██  ▀█▀  ██▄▄▄ ██ ██ 
                                                             
EOF
echo "would you like to install a web server?"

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
    sudo apt update -qq && sudo apt install -y -qq nginx
    sudo systemctl start nginx && sudo ss -tlpn | awk '/nginx/ {sub(/.*:/, "", $4);print ""; print " NGINX running on: http://localhost:" $4}' | sort -u
}

install_Caddy() {
    echo "Installing Caddy..."
    echo ""
    sudo apt install -y debian-keyring debian-archive-keyring apt-transport-https curl
    curl -1sLf 'https://dl.cloudsmith.io/public/caddy/stable/gpg.key' | sudo gpg --dearmor -yes -o /usr/share/keyrings/caddy-stable-archive-keyring.gpg
    curl -1sLf 'https://dl.cloudsmith.io/public/caddy/stable/debian.deb.txt' | sudo tee /etc/apt/sources.list.d/caddy-stable.list > /dev/null
    sudo apt update -qq
    sudo apt install -y -qq caddy
}

install_Traefik() {
    echo "Installing Traefik..."
    run_cmd wget -O /tmp/traefik.tar.gz https://github.com
    run_cmd sudo tar -xzf /tmp/traefik.tar.gz -C /usr/local/bin traefik
    rm /tmp/traefik.tar.gz
    sudo setcap 'cap_net_bind_service=+ep' /usr/local/bin/traefik

}

install_Apache() {
    echo "Installing Apache..."
    sudo apt update -y -qq
    sudo apt install apache2 -y -qq

}

install_webmin() {
    curl -fsSL -o webmin-setup-repo.sh https://raw.githubusercontent.com/webmin/webmin/master/webmin-setup-repo.sh
    sudo sh webmin-setup-repo.sh -f
    sudo apt-get install -y -qq webmin --install-recommends

}

install_server() {
    echo "Which core Web Servers you prefer?"
    echo ""
    echo " NGINX[1] Caddy[2] Traefik[3] Apache[4]"
    echo ""
    read -rp "Enter 1/2/3/4 : " y
    while [[ "$y" != 1 && "$y" != 2 && "$y" != 3 && "$y" != 4 ]]; do
        echo "Invalid answer."
        read -rp "Enter 1/2/3/4 : " y
    done

    if [[ $y = 1 ]]; then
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

    while [[ "$z" != "y" && "$zx" != "n" ]]; do
        echo "Invalid answer. Please enter y or n."
        read -rp "Enter y or n: " z
    done
    if [[ $z = "n" ]]; then
        echo "Everything is setted up. Exiting..."
        exit 1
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

