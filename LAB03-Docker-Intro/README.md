# LAB03 : Introduction à Docker et manipulation des conteneurs

VM : Karim-Cloud (Ubuntu 22.04.5, noyau 6.8.0-149-generic)

Scripts : [1_install_docker.sh](1_install_docker.sh) puis [2_docker_commands.sh](2_docker_commands.sh)
(le 2e script est lancé après reconnexion pour que le groupe `docker` soit pris en compte).

## 1. Installation

Prérequis : `uname -r` → `6.8.0-149-generic` (> 3.10, OK).

J'ai utilisé la **méthode 1** (dépôt officiel Docker) : clé GPG dans `/etc/apt/keyrings/docker.asc`,
dépôt ajouté dans `/etc/apt/sources.list.d/docker.list` :
```
deb [arch=amd64 signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu jammy stable
```
puis `sudo apt-get install docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin`.

Version installée : **Docker 29.10.2**.

Post-installation :
- `sudo systemctl start docker` / `sudo systemctl enable docker` → service `active (running)`
- `sudo groupadd docker` → le groupe existe déjà (créé par le paquet docker-ce)
- `sudo usermod -aG docker $USER` → karim est dans le groupe docker, plus besoin de `sudo`
  (après une nouvelle connexion)

Sortie complète : [outputs/1_install_docker.txt](outputs/1_install_docker.txt)

## 2. Commandes docker

Toutes les sorties : [outputs/2_docker_commands.txt](outputs/2_docker_commands.txt)

### Images
- `docker images` : liste des images locales
- `docker search centos` / `docker search --filter=stars=5 centos` : l'image officielle `centos`
  est maintenant marquée **DEPRECATED**.

### docker pull centos

Message obtenu :
```
Using default tag: latest
Error response from daemon: failed to resolve reference "docker.io/library/centos:latest": docker.io/library/centos:latest: not found
```
**Pourquoi :** sans tag, Docker prend le tag `latest`. CentOS Linux est arrivé en fin de vie
(CentOS 8 fin 2021, CentOS 7 en juin 2024) et l'image officielle n'est plus maintenue :
le tag `latest` a été supprimé de Docker Hub, il n'existe plus.

**Correction :** donner un tag qui existe encore, par exemple `centos:centos7` (ou `centos:7`) :
```
docker pull centos:centos7     # OK
```

### Conteneurs
- `docker create --name MyFirstContainer centos:centos7` → état `Created`
- `docker ps` : vide (aucun conteneur actif) ; `docker ps -a` : tous les conteneurs
- `docker start MyFirstContainer` → `Up`, puis il s'arrête tout seul : la commande `/bin/bash`
  sans terminal se termine directement (`Exited (0)`)
- `docker run centos:centos7` = create + start
- `docker rm`, `docker rm -f`, `docker run --rm`, `docker rm $(docker ps -a -q)`
- `docker rmi centos:centos7` pour supprimer l'image

### Exécuter une commande dans un conteneur
```
docker run --rm ubuntu uname -a
Linux cebcfa5daacd 6.8.0-149-generic #149~22.04.1-Ubuntu SMP PREEMPT_DYNAMIC ... x86_64 GNU/Linux
docker run --rm centos:centos7 uname -a
Linux b3ca29446dd9 6.8.0-149-generic #149~22.04.1-Ubuntu SMP PREEMPT_DYNAMIC ... x86_64 GNU/Linux
uname -a   (sur la VM)
Linux karim-cloud 6.8.0-149-generic #149~22.04.1-Ubuntu SMP PREEMPT_DYNAMIC ... x86_64 GNU/Linux
```
**Conclusion :** les conteneurs Ubuntu et CentOS affichent le **même noyau** que la VM (6.8.0-149).
Seuls le nom d'hôte (= ID du conteneur) et les fichiers du système changent : `/etc/os-release` donne
« Ubuntu 26.04.1 LTS » dans un conteneur et « CentOS Linux 7 » dans l'autre. Un conteneur n'est pas
une VM : il n'a pas son propre noyau, il partage celui de l'hôte et n'embarque que l'espace
utilisateur (bibliothèques, commandes).

J'ai aussi testé `docker exec` sur un conteneur actif (`docker run -d ... sleep 300`) : dans le
conteneur, `ps aux` ne montre que 2 processus, le `sleep` a le PID 1 (isolation des processus).

## 3. hello-world

`docker run hello-world` : l'image n'est pas en local → téléchargée depuis Docker Hub → un conteneur
est créé, il affiche le message « Hello from Docker! » et s'arrête (`Exited (0)`).

L'image fait seulement ~10 ko (`docker images`). Son Dockerfile :
```
FROM scratch        # image de base vide
COPY hello /        # copie l'exécutable hello (compilé depuis hello.c) à la racine
CMD ["/hello"]      # commande lancée au démarrage du conteneur
```
Le programme `hello.c` écrit le message avec l'appel système `write` (`syscall(SYS_write, ...)`)
sans utiliser la libc, c'est pour ça qu'il peut tourner dans une image `scratch` qui ne contient rien d'autre.
