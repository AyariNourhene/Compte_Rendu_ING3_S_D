#!/usr/bin/env bash
# LAB03 - Partie 1 : installation de Docker sous Ubuntu (Méthode 1 : dépôt officiel Docker)
# Karim - Cloud & Virtualisation
cd "$(dirname "$0")"; source ../lib.sh; mkdir -p outputs
{
section "Prérequis : version du noyau"
run uname -r

section "Étape 1 : configurer le dépôt APT de Docker"
run sudo apt-get update
run sudo apt-get install -y ca-certificates curl
run sudo install -m 0755 -d /etc/apt/keyrings
run sudo curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
run sudo chmod a+r /etc/apt/keyrings/docker.asc
echo "\$ echo \"deb [arch=...] https://download.docker.com/linux/ubuntu jammy stable\" | sudo tee /etc/apt/sources.list.d/docker.list"
echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu \
$(. /etc/os-release && echo "${UBUNTU_CODENAME:-$VERSION_CODENAME}") stable" | sudo tee /etc/apt/sources.list.d/docker.list
echo
run sudo apt-get update
run cat /etc/apt/sources.list.d/docker.list

section "Étape 2 : installer Docker"
run sudo DEBIAN_FRONTEND=noninteractive apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin

section "1.3.1 Gestion du service Docker"
run sudo systemctl start docker
run sudo systemctl enable docker
run "systemctl status docker --no-pager | head -12"

section "1.3.2 Accord des privilèges (groupe docker)"
run sudo groupadd docker
run sudo usermod -aG docker \$USER
run "getent group docker"
run docker --version
} 2>&1 | tee outputs/1_install_docker.txt
