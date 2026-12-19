#!/usr/bin/env bash
# LAB03 - Parties 2 et 3 : images, conteneurs, hello-world
# A lancer APRES une nouvelle connexion (pour que le groupe docker soit pris en compte)
# Karim - Cloud & Virtualisation
cd "$(dirname "$0")"; source ../lib.sh; mkdir -p outputs
{
section "2. Utilisation de la commande docker"
run "docker | head -40"
run "docker run --help | head -25"

section "3. hello-world (vérifie que la plateforme fonctionne)"
run docker run hello-world

section "2.1.1 Lister les images"
run docker images

section "2.1.2 Chercher des images"
run "docker search centos | head -15"
run "docker search --filter=stars=5 centos | head -15"

section "2.1.3 Télécharger une image : docker pull centos (erreur attendue)"
run docker pull centos
echo ">>> Correction : utiliser un tag qui existe encore, centos:centos7"
run docker pull centos:centos7
run docker images

section "2.2.1 Créer un conteneur à partir d'une image"
run docker create --name MyFirstContainer centos:centos7

section "2.2.2 / 2.2.3 Lister les conteneurs actifs / tous"
run docker ps
run docker ps -a

section "2.2.4 / 2.2.5 Démarrer / arrêter un conteneur"
run docker start MyFirstContainer
run docker ps -a
run docker stop MyFirstContainer

section "2.2.6 Créer et démarrer un conteneur"
run docker run centos:centos7
run docker ps -a

section "2.2.8 Exécuter une commande dans le conteneur"
run docker run --rm ubuntu uname -a
run docker run --rm centos:centos7 uname -a
echo ">>> Noyau du système hôte (la VM) :"
run uname -a
run "docker run --rm ubuntu cat /etc/os-release | head -2"
run "docker run --rm centos:centos7 cat /etc/os-release | head -2"
echo ">>> Mode interactif (-i -t) et docker exec :"
run "docker run -d --name ubuntu_bg ubuntu sleep 300"
run "docker exec ubuntu_bg cat /etc/hostname"
run "docker exec ubuntu_bg ps aux"

section "2.2.7 Supprimer des conteneurs"
run docker rm MyFirstContainer
run docker rm -f ubuntu_bg
run docker run --rm hello-world
run "docker rm \$(docker ps -a -q)"
run docker ps -a

section "2.1.4 Supprimer une image"
run docker images
run docker rmi centos:centos7
run docker images
} 2>&1 | tee outputs/2_docker_commands.txt
