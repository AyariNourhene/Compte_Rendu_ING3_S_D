# Cloud & Virtualisation — TPs LAB01 à LAB05

**Étudiant :** Karim — TEK-UP University
**Environnement :** VirtualBox 7.2.4 sur hôte Windows 10, VM **Karim-Cloud** (Ubuntu 22.04.5 LTS Desktop, 2 vCPU, 3 Go RAM, disque 25 Go)

| TP | Sujet | Dossier |
|----|-------|---------|
| LAB01 | Installation et gestion de VMs sous VirtualBox (Guest Additions, dossier partagé, export/import, clonage, snapshots) | [LAB01-VirtualBox](LAB01-VirtualBox/) |
| LAB02 | Modes d'accès réseau VirtualBox (NAT, Bridged, Internal Network + DHCP, Host-Only, Port Forwarding) | [LAB02-Reseau-VirtualBox](LAB02-Reseau-VirtualBox/) |
| LAB03 | Introduction à Docker : installation, images, conteneurs, hello-world | [LAB03-Docker-Intro](LAB03-Docker-Intro/) |
| LAB04 | Création d'images Docker : `docker build`, multi-étapes, `docker commit`, registre | [LAB04-Docker-Build](LAB04-Docker-Build/) |
| LAB05 | Image Docker pour une application web (Apache, accès réseau, Flask) | [LAB05-Docker-WebApp](LAB05-Docker-WebApp/) |

Chaque dossier contient :
- `README.md` : compte rendu (étapes réalisées, tableaux complétés, réponses aux questions) ;
- les scripts / Dockerfiles utilisés ;
- `outputs/` : les sorties réelles des commandes, capturées pendant le TP.

## Rejouer les TPs dans la VM

```bash
cd ~/karim-cloud-tps
bash LAB03-Docker-Intro/1_install_docker.sh     # puis se reconnecter (groupe docker)
bash LAB03-Docker-Intro/2_docker_commands.sh
bash LAB04-Docker-Build/lab04.sh
bash LAB05-Docker-WebApp/lab05.sh
```

Les parties LAB01 / LAB02 côté hyperviseur sont réalisées avec `VBoxManage` sur l'hôte Windows
(voir les fichiers `host_*` dans LAB01 et LAB02).
