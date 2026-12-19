# LAB05 : Création et déploiement d'une image Docker pour une application web

Le sujet est écrit pour RHEL 9. Ma VM est sous **Ubuntu 22.04**, j'ai donc utilisé les équivalents Ubuntu
(c'est la version d'origine du lab) :

| Élément | RHEL 9 (sujet) | Ubuntu (réalisé) |
|---|---|---|
| Paquet Apache | httpd (dnf) | apache2 (apt) |
| Service | httpd | apache2 |
| Configuration | /etc/httpd/conf/httpd.conf | /etc/apache2/apache2.conf |
| Pare-feu de la VM | firewalld | ufw, inactif par défaut |
| Image de base du conteneur | ubi9/ubi | ubuntu:24.04 |
| Version 1 | httpd -k start | apachectl start |
| Premier plan | httpd -D FOREGROUND | apachectl -D FOREGROUND |
| Image Python | python:3.12-slim | python:3.12-slim |

Script : [lab05.sh](lab05.sh) - sorties : [outputs/lab05.txt](outputs/lab05.txt),
[outputs/lab05_acces_depuis_pc.txt](outputs/lab05_acces_depuis_pc.txt)

## Partie 1 : Apache sur la VM

```
sudo apt install -y apache2
sudo systemctl enable --now apache2     -> active (running)
sudo ufw status                         -> Status: inactive (rien à ouvrir)
curl -I http://localhost                -> HTTP/1.1 200 OK
```
`/var/www/html` contient déjà un `index.html` de 10 671 octets.

**Conclure :** sur Ubuntu la page affichée est la page par défaut « Apache2 Ubuntu Default Page: It works »
avec le code **200 OK** : c'est un vrai fichier `/var/www/html/index.html` installé par le paquet apache2,
servi grâce au `DocumentRoot /var/www/html` du site `/etc/apache2/sites-enabled/000-default.conf`.
(Sur RHEL, `/var/www/html` est vide et c'est `welcome.conf` qui affiche la page de test avec un code **403**.)

Après avoir remplacé `index.html` par ma page, `curl http://localhost` affiche
`<h1>Hello From Docker LAB !</h1>` et `curl -I` renvoie toujours 200 OK (Content-Length: 79).

Puis `sudo systemctl disable --now apache2` → `inactive (dead)` pour libérer le port 80.

## Partie 2 : image Docker Apache

Fichiers : [webserver_apache/](webserver_apache/) (`Dockerfile.version1`, `Dockerfile.version2`, `Dockerfile` = version 3)

### Version 1 (`apachectl start`)
```
docker run --name webcontainer1 webserver:version1
AH00558: apache2: Could not reliably determine the server's fully qualified domain name, using 172.17.0.2 ...
docker ps       -> vide
docker ps -a    -> webcontainer1   "apachectl start"   Exited (0)
```
Le conteneur n'apparaît pas dans `docker ps` : `apachectl start` lance Apache en arrière-plan (démon)
puis se termine tout de suite. Le processus principal du conteneur (PID 1) étant fini, Docker arrête le conteneur.

### Version 2 (`apachectl -D FOREGROUND`)
Le conteneur reste `Up` : Apache est maintenant le processus principal et ne rend pas la main.
Il affiche l'avertissement AH00558 (lancé ici avec `-d`, message lu avec `docker logs`). Arrêt avec `docker stop webcontainer2`.

### Version 3 (ServerName)
```
RUN echo "ServerName localhost" >> /etc/apache2/apache2.conf
```
`docker logs webcontainer3` est vide : plus d'avertissement.

## Partie 3 : accès à l'application

| Méthode | Commande | Depuis la VM | Depuis le PC |
|---|---|---|---|
| IP du conteneur | `curl http://172.17.0.2` | Oui | Non |
| Publication de port | `docker run -d -p 3000:80 ...` | Oui (`localhost:3000`) | Oui (voir ci-dessous) |
| Réseau de l'hôte | `docker run -d --network host ...` | Oui (`localhost:80`) | Oui si le port 80 de la VM est joignable |

- **IP du conteneur :** 172.17.0.2 sur le pont `docker0` (172.17.0.1/16). Ça marche depuis la VM, mais depuis le
  PC il n'y a pas de réponse : ce réseau n'existe qu'à l'intérieur de la VM.
- **-p 3000:80 :** `docker-proxy` écoute sur `0.0.0.0:3000` de la VM et redirige vers le port 80 du conteneur.
- **--network host :** pas de réseau isolé, Apache écoute directement sur le port 80 de la VM (`ss` montre
  `apache2` sur `*:80`), `-p` ne sert à rien.
  Test avec apache2 relancé sur la VM :
  ```
  (98)Address already in use: AH00072: make_sock: could not bind to address 0.0.0.0:80
  no listening sockets available, shutting down          -> Exited (1)
  ```

**Accès depuis le PC :** ma VM est en NAT (10.0.2.15), donc en plus du `-p` de Docker il faut une redirection
de port VirtualBox (comme au LAB02) :
```
VBoxManage controlvm Karim-Cloud natpf1 "web3000,tcp,,3000,,3000"
VBoxManage controlvm Karim-Cloud natpf1 "flask5000,tcp,,5000,,5000"
```
Depuis Windows : `http://192.168.100.12:3000` → « Hello From Docker LAB ! ».
Chaîne : PC:3000 → (NAT VirtualBox) → VM:3000 → (docker-proxy) → conteneur:80.

## Partie 4 : application Flask

Fichiers : [webserver_python/app.py](webserver_python/app.py), [webserver_python/Dockerfile](webserver_python/Dockerfile)
```
docker build -t webserver:flask .
docker run -d -p 5000:5000 --name flask webserver:flask
curl http://localhost:5000      -> Hello From Docker Python Web App!
```
Depuis le PC : `http://192.168.100.12:5000` → `Hello From Docker Python Web App!`

Test avec `host='127.0.0.1'` (fichier monté par `-v` dans un 2e conteneur, port 5001) : `curl localhost:5001`
ne reçoit rien, Flask affiche seulement `Running on http://127.0.0.1:5000`.

## Questions de compte rendu

1. **Page tant que /var/www/html est vide :** sur RHEL c'est la page de test « Red Hat Enterprise Linux Test Page »
   avec un code **403 Forbidden**, à cause de `/etc/httpd/conf.d/welcome.conf` (si pas d'index, il renvoie
   `/.noindex.html` avec 403). Sur Ubuntu, le répertoire n'est pas vide : la page par défaut est un vrai fichier,
   code 200, configurée dans `sites-enabled/000-default.conf`.
2. **webcontainer1 absent de docker ps :** `apachectl start` démarre Apache en démon et se termine ; un conteneur
   vit tant que son processus principal (PID 1) tourne. Règle : le processus principal d'un conteneur doit rester
   au premier plan (FOREGROUND), sinon le conteneur s'arrête.
3. **AH00558 :** Apache ne connaît pas son nom de domaine complet (FQDN), il prend l'IP du conteneur (172.17.0.2)
   et prévient. Ce n'est qu'un avertissement. La version 3 définit `ServerName localhost` dans `apache2.conf`.
4. **Comparaison des accès :**
   - IP du conteneur : seulement depuis la VM (réseau interne docker0), l'IP change à chaque conteneur.
   - `-p` : depuis la VM et l'extérieur via l'IP de la VM ; on choisit le port, on peut lancer plusieurs conteneurs
     sur des ports différents ; passe par docker-proxy / NAT.
   - `--network host` : le plus simple et performant, mais pas d'isolation réseau, conflits de ports avec la VM,
     un seul conteneur par port.
5. **Arrêter httpd/apache2 avant webcontainer5 :** avec `--network host` le conteneur utilise directement le
   port 80 de la VM ; si Apache de la VM l'occupe déjà, le conteneur ne peut pas s'y attacher
   (`Address already in use`) et s'arrête.
6. **host='0.0.0.0' :** Flask écoute sur toutes les interfaces du conteneur, donc aussi sur son interface eth0
   (172.17.0.x) où arrive le trafic redirigé par `-p`. Avec 127.0.0.1, il n'écoute que sur le loopback du
   conteneur : inaccessible même avec `-p` (testé : aucune réponse sur le port 5001).
7. **Rendre Flask accessible depuis une autre machine :** publier le port (`-p 5000:5000`), puis rendre la VM
   joignable : soit VM en Bridged et `http://<IP de la VM>:5000`, soit VM en NAT avec une redirection de port
   VirtualBox (ce que j'ai fait : `http://192.168.100.12:5000`). Si le pare-feu de la VM est actif, ouvrir le
   port (`sudo ufw allow 5000/tcp`, ou `firewall-cmd --add-port=5000/tcp` sur RHEL).

## Nettoyage
```
docker rm -f webcontainer1 webcontainer2 webcontainer3 webcontainer5
docker system df       -> images 2,94 Go, conteneurs 295 ko
docker image prune     -> 0 B (aucune image sans tag)
```
J'ai laissé `webcontainer4` et `flask` pour la démonstration depuis le PC.
