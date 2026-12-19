#!/usr/bin/env bash
# LAB05 - Création et déploiement d'une image Docker pour une application web
# Version Ubuntu 22.04 (adaptation du LAB05 RHEL 9 : apache2/apt au lieu de httpd/dnf,
# image de base ubuntu:24.04 au lieu de ubi9, apachectl au lieu de httpd)
# Karim - Cloud & Virtualisation
cd "$(dirname "$0")"; source ../lib.sh; mkdir -p outputs
LAB=$(pwd)
{
section "Partie 1 : Apache sur la VM"
run sudo apt-get update -qq
run "sudo DEBIAN_FRONTEND=noninteractive apt-get install -y apache2 2>&1 | tail -3"
run sudo systemctl enable --now apache2
run "systemctl status apache2 --no-pager | head -6"
echo ">>> Pare-feu : ufw est inactif par défaut sur Ubuntu (équivalent firewall-cmd)"
run sudo ufw status
run curl -I http://localhost
run "curl -s http://localhost | grep -i '<title>'"
run ls -l /var/www/html
run "ls /etc/apache2/sites-enabled/ && cat /etc/apache2/sites-enabled/000-default.conf | grep -v '#' | grep -v '^\s*$'"

section "1.2 Création de l'application"
run "sudo cp webserver_apache/index.html /var/www/html/index.html"
run curl -s http://localhost
run curl -I http://localhost

section "1.3 Arrêt du service avant la partie Docker"
run sudo systemctl disable --now apache2
run "systemctl status apache2 --no-pager | head -4"

section "Partie 2 : image Docker Apache (base ubuntu:24.04)"
cd "$LAB/webserver_apache"
echo ">>> 2.2 Version 1 : Apache lancé en arrière-plan (apachectl start)"
run cat Dockerfile.version1
run "docker build -q -f Dockerfile.version1 -t webserver:version1 ."
run docker images webserver
run docker run --name webcontainer1 webserver:version1
run docker ps
run docker ps -a

echo ">>> 2.3 Version 2 : Apache au premier plan (apachectl -D FOREGROUND)"
run cat Dockerfile.version2
run "docker build -q -f Dockerfile.version2 -t webserver:version2 ."
echo "(lancé avec -d pour ne pas bloquer le script ; sans -d il reste au premier plan et affiche le même message)"
run docker run -d --name webcontainer2 webserver:version2
sleep 3
run docker ps
run docker logs webcontainer2
run docker stop webcontainer2

echo ">>> 2.4 Version 3 : suppression de l'avertissement AH00558 (ServerName)"
run cat Dockerfile
run "docker build -q -t webserver:version3 ."
run docker run -d --name webcontainer3 webserver:version3
sleep 3
run "docker logs webcontainer3; echo \"(logs vides => plus d'avertissement AH00558)\""

section "Partie 3 : accès à l'application"
echo ">>> 3.1 Par l'adresse IP du conteneur"
IP=$(docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' webcontainer3)
run "docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' webcontainer3"
run curl -s http://$IP
run "ip -4 addr show docker0 | grep inet"
run docker stop webcontainer3

echo ">>> 3.2 Méthode 1 : publication de port (-p 3000:80)"
run docker run -d -p 3000:80 --name webcontainer4 webserver:version3
sleep 3
run curl -s http://localhost:3000
run "sudo ss -ltnp | grep 3000"
run "ip -4 addr show | grep 'inet ' | grep -v 127.0.0.1"
echo "(webcontainer4 reste actif pour le test depuis le PC : http://<IP>:3000)"

echo ">>> 3.3 Méthode 2 : réseau de l'hôte (--network host)"
run docker run -d --network host --name webcontainer5 webserver:version3
sleep 3
run curl -s http://localhost:80
run "sudo ss -ltnp | grep ':80 '"
run docker ps
echo ">>> Démonstration : si apache2 tourne sur la VM, le port 80 est occupé"
run docker stop webcontainer5
run sudo systemctl start apache2
run docker run -d --network host --name webcontainer5b webserver:version3
sleep 3
run docker ps -a --filter name=webcontainer5b
run docker logs webcontainer5b
run docker rm -f webcontainer5b
run sudo systemctl stop apache2

section "Partie 4 : application Flask dans Docker"
cd "$LAB/webserver_python"
run cat app.py
run cat Dockerfile
run "docker build -q -t webserver:flask ."
run docker run -d -p 5000:5000 --name flask webserver:flask
sleep 3
run curl -s http://localhost:5000
run docker logs flask
echo ">>> Test : Flask écoutant sur 127.0.0.1 au lieu de 0.0.0.0"
sed "s/host='0.0.0.0'/host='127.0.0.1'/" app.py > /tmp/app_localhost.py
run "docker run -d -p 5001:5000 --name flask_localhost -v /tmp/app_localhost.py:/app/app.py webserver:flask"
sleep 3
run curl -s -m 5 http://localhost:5001
run docker logs flask_localhost
run docker rm -f flask_localhost
cd "$LAB"

section "Nettoyage (les conteneurs webcontainer4 et flask sont gardés pour les tests depuis le PC)"
run docker ps -a
run docker rm -f webcontainer1 webcontainer2 webcontainer3 webcontainer5
run docker system df
run "docker image prune -f"
run docker ps -a
} 2>&1 | tee outputs/lab05.txt
