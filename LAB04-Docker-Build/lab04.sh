#!/usr/bin/env bash
# LAB04 - Création d'images Docker : docker build et docker commit
# Karim - Cloud & Virtualisation
cd "$(dirname "$0")"; source ../lib.sh; mkdir -p outputs
LAB=$(pwd)
{
section "Prérequis"
run docker version
run docker run --rm hello-world
run cat hello.c

section "Partie 1 : image depuis Ubuntu avec docker build (version1)"
run cat Dockerfile.ubuntu
echo ">>> 1er build"
run "time docker build --progress=plain -f Dockerfile.ubuntu -t hello:version1 . 2>&1 | tail -25"
run docker images hello
run docker run --rm hello:version1
run docker history hello:version1
echo ">>> 5- Même build relancé : tout vient du cache (CACHED)"
run "time docker build --progress=plain -f Dockerfile.ubuntu -t hello:version1 . 2>&1 | tail -20"

section "Partie 2 : image minimale scratch, build multi-étapes (version2)"
run cat Dockerfile.scratch
run "docker build --progress=plain -f Dockerfile.scratch -t hello:version2 . 2>&1 | tail -20"
run docker run --rm hello:version2
run docker images hello
echo ">>> 3- Expérience : sans -static (tag hello:test)"
sed 's/gcc -static/gcc/' Dockerfile.scratch > /tmp/Dockerfile.nostatic
run cat /tmp/Dockerfile.nostatic
run "docker build -q -f /tmp/Dockerfile.nostatic -t hello:test ."
run docker run --rm hello:test
echo ">>> 4- Ouvrir un shell dans l'image scratch"
run docker run --rm hello:version2 sh
run docker run --rm hello:version2 /bin/sh
echo ">>> Contenu de l'image sans y entrer (docker export)"
run docker create --name v2 hello:version2
run "docker export v2 | tar -tv"
run docker rm v2
run docker history hello:version2

section "Partie 3 : image depuis un conteneur avec docker commit (version3)"
echo ">>> 1/2- Conteneur Ubuntu hello_container : installation de gcc et création de l'application"
echo "    (commandes du fichier partie3_commandes_conteneur.sh, envoyées sur l'entrée du bash du conteneur)"
run cat partie3_commandes_conteneur.sh
run "docker run -i --name hello_container ubuntu:24.04 bash < partie3_commandes_conteneur.sh 2>&1 | tail -6"
echo ">>> 3- Modifications du conteneur par rapport à son image (A = ajouté, C = modifié, D = supprimé)"
run "docker diff hello_container | grep hello"
echo ">>> 4- docker commit"
run "docker commit --change 'CMD [\"/hello_directory/hello\"]' hello_container hello:version3"
run docker run --rm hello:version3
echo ">>> 5- Comparaison des historiques"
run docker history hello:version1
run docker history hello:version3

section "Comparaison des trois images"
run docker images hello

section "Partie 4.1 : publier l'image dans un registre local"
run docker run -d -p 5000:5000 --name registry registry:2
sleep 3
run docker tag hello:version2 localhost:5000/hello:2.0
run docker push localhost:5000/hello:2.0
run curl -s http://localhost:5000/v2/_catalog
run curl -s http://localhost:5000/v2/hello/tags/list
run docker rmi localhost:5000/hello:2.0 hello:version2
run docker run --rm localhost:5000/hello:2.0
run "docker tag localhost:5000/hello:2.0 hello:version2"

section "Partie 5 : conteneuriser une application Python"
cd "$LAB/python"
run cat app.py
run cat Dockerfile
run "docker build -q -t python-hello:slim ."
run docker run --rm python-hello:slim
run cat Dockerfile.full
run "docker build -q -f Dockerfile.full -t python-hello:full ."
run docker run --rm python-hello:full
run docker images python-hello
run docker run --rm python-hello:slim python -c "'print(2 + 2)'"
cd "$LAB"

section "Nettoyage"
run docker system df
run docker rm -f hello_container registry
run docker rmi hello:test
run "docker image prune -f"
run docker system df
run docker images
} 2>&1 | tee outputs/lab04.txt
