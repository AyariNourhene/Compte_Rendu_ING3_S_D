# LAB04 : Création d'images Docker - docker build et docker commit

VM Ubuntu 22.04 (Karim-Cloud), Docker 29.10.2 (le TP est écrit pour RHEL 9, les commandes docker sont les mêmes).

Fichiers : [hello.c](hello.c), [Dockerfile.ubuntu](Dockerfile.ubuntu), [Dockerfile.scratch](Dockerfile.scratch),
[partie3_commandes_conteneur.sh](partie3_commandes_conteneur.sh), [python/](python/) - script : [lab04.sh](lab04.sh)

Sortie complète : [outputs/lab04.txt](outputs/lab04.txt)

## Partie 1 : docker build depuis Ubuntu (hello:version1)

```
docker build -f Dockerfile.ubuntu -t hello:version1 .
docker run --rm hello:version1      ->  Hello From Docker LAB !
```
`docker history hello:version1` : une couche par instruction ; la couche `RUN apt-get ...` fait 193 Mo,
la base ubuntu:24.04 87,7 Mo, `COPY` 12 ko, `gcc` 20 ko.

**5- Relancer le même build :** 1 min 53 s la première fois, **3 s** la deuxième. Toutes les étapes sont
marquées `CACHED` : rien n'a changé (Dockerfile et hello.c identiques), Docker réutilise les couches déjà construites.

**Questions**
- *update et install dans le même RUN :* chaque RUN crée une couche mise en cache. Avec deux RUN séparés,
  si on ajoute un paquet plus tard dans la ligne `install`, Docker reprend la couche `apt-get update`
  du cache (ancienne liste de paquets) → versions périmées ou erreur « Unable to locate package ».
  Dans un seul RUN, l'update est refait à chaque changement. En plus le `rm -rf /var/lib/apt/lists/*`
  dans le même RUN réduit vraiment la taille de la couche.
- *libc6-dev :* avec `--no-install-recommends`, gcc n'installe pas les en-têtes de la libc.
  `stdio.h` est dans `/usr/include`, fourni par `libc6-dev`. Sans lui : `fatal error: stdio.h: No such file or directory`.
- *ubuntu:24.04 plutôt que ubuntu :* `ubuntu` = `ubuntu:latest`, qui change avec le temps (pendant le TP
  `ubuntu:latest` est déjà en 26.04). Avec un tag fixe, le build est reproductible.

## Partie 2 : image scratch par build multi-étapes (hello:version2)

```
docker build -f Dockerfile.scratch -t hello:version2 .
docker run --rm hello:version2      ->  Hello From Docker LAB !
```

**3- Sans `-static` (hello:test)** :
```
exec /hello: no such file or directory
```
**4- Shell dans l'image :**
```
docker run --rm hello:version2 sh
... exec: "sh": executable file not found in $PATH
docker run --rm hello:version2 /bin/sh
... exec: "/bin/sh": stat /bin/sh: no such file or directory
```
Normal : l'image ne contient que `/hello`. `docker export` montre uniquement `hello` (76 664 octets) et
les dossiers ajoutés par Docker (`dev`, `etc`, `proc`, `sys`), pas de `bin`.

**Questions**
- *Taille :* version1 = **382 Mo**, version2 = **112 ko**. version1 contient tout Ubuntu + gcc + les
  bibliothèques ; version2 ne contient que l'exécutable statique. Le compilateur et Alpine restent dans
  l'étape `build` qui n'est pas gardée.
- *Erreur de l'expérience 3 :* sans `-static`, le programme est lié dynamiquement : au démarrage il
  cherche le chargeur dynamique `/lib/ld-musl-x86_64.so.1` et la libc musl. Ils n'existent pas dans
  scratch, d'où « no such file or directory » (le fichier qui manque est le chargeur, pas /hello).
- *gcc dans l'image finale ?* Non. `docker history hello:version2` n'a que 2 lignes : `COPY /hello /hello`
  (81,9 ko) et `CMD`. Aucune couche apk/gcc.
- *Sécurité sans shell :* si quelqu'un prend le contrôle du programme, il n'a ni shell ni outils
  (ls, curl, apt...) pour aller plus loin. Surface d'attaque minimale, et rien à mettre à jour à part le programme.

## Partie 3 : docker commit (hello:version3)

Commandes tapées dans le conteneur `hello_container` (ubuntu:24.04) : voir
[partie3_commandes_conteneur.sh](partie3_commandes_conteneur.sh) (installation de gcc, création et compilation de hello.c).

```
docker diff hello_container | grep hello
A /hello_directory
A /hello_directory/hello
A /hello_directory/hello.c

docker commit --change 'CMD ["/hello_directory/hello"]' hello_container hello:version3
docker run --rm hello:version3      ->  Hello From Docker LAB !
```
`docker history hello:version3` : une seule couche de **271 Mo** créée par « bash », sans détail.

### Comparaison des trois images

| Image | Méthode | Image de base | Taille relevée | Reproductible à l'identique ? |
|---|---|---|---|---|
| hello:version1 | docker build | ubuntu:24.04 | 382 Mo | Oui (Dockerfile) |
| hello:version2 | docker build multi-étapes | scratch | 112 ko | Oui (Dockerfile) |
| hello:version3 | docker commit | ubuntu:24.04 | 509 Mo | Non (actions manuelles) |

**Questions**
- *version3 plus lourde que version1 :* dans le conteneur j'ai fait `apt-get install gcc` sans
  `--no-install-recommends` (il installe aussi les paquets recommandés, ~ 50 paquets en plus) et sans
  supprimer `/var/lib/apt/lists`. Tout ce qui a été écrit dans le conteneur est figé dans la couche du commit.
- *Historique :* non, `docker history` affiche juste « bash » pour une couche de 271 Mo. On ne sait pas ce qui
  a été tapé. Pour la maintenance c'est une boîte noire : impossible de savoir ce qu'il y a dedans, de le
  refaire ou de le corriger proprement.
- *Reconstruire dans six mois avec un Ubuntu plus récent :* le Dockerfile. Il suffit de changer
  `FROM ubuntu:24.04` et de relancer `docker build` ; avec commit il faut refaire toutes les manipulations à la main.

## Partie 4 : publier l'image

### 4.1 Registre local
```
docker run -d -p 5000:5000 --name registry registry:2
docker tag hello:version2 localhost:5000/hello:2.0
docker push localhost:5000/hello:2.0
curl http://localhost:5000/v2/_catalog          ->  {"repositories":["hello"]}
curl http://localhost:5000/v2/hello/tags/list   ->  {"name":"hello","tags":["2.0"]}
docker rmi localhost:5000/hello:2.0 hello:version2
docker run --rm localhost:5000/hello:2.0        ->  téléchargée depuis le registre, puis Hello From Docker LAB !
```

### 4.2 Docker Hub
Partie optionnelle (compte nécessaire), non réalisée. Commandes :
`docker login -u <id>`, `docker tag localhost:5000/hello:2.0 <id>/hello:2.0`, `docker push <id>/hello:2.0`.

**Question :** dans `localhost:5000/hello:2.0` → registre = `localhost:5000`, dépôt = `hello`, tag = `2.0`.
`docker push hello:2.0` ne suffit pas : sans adresse de registre dans le nom, Docker pousse vers Docker Hub
(`docker.io/library/hello`), dépôt officiel où on n'a pas le droit d'écrire. C'est le nom de l'image qui
indique où la pousser.

## Partie 5 : application Python

```
docker build -t python-hello:slim .
docker run --rm python-hello:slim
Hello from Docker Python!
Version de Python : 3.12.16
```

| Image | Taille |
|---|---|
| python-hello:slim (python:3.12-slim) | 178 Mo |
| python-hello:full (python:3.12) | 1,6 Go |

`docker run --rm python-hello:slim python -c "print(2 + 2)"` → `4`

**Questions**
- *Écart slim / full :* ~1,4 Go. L'image complète est basée sur Debian complet (buildpack-deps) avec
  gcc, make, les en-têtes de développement, git, curl, des bibliothèques (ssl, xml, image...) pour compiler
  des modules Python. La slim n'a que le minimum pour exécuter Python.
- *Étape 5 :* le CMD du Dockerfile est remplacé par la commande donnée après le nom de l'image ;
  `app.py` n'est pas lancé.
- *python:3.9 :* c'était une version courante en 2025 ; Python 3.9 est arrivé en fin de vie en
  octobre 2025, plus de correctifs de sécurité. On passe à une version maintenue (3.12).

## Questions de compte rendu

1. **Classement :** version2 (112 ko) < version1 (382 Mo) < version3 (509 Mo).
   version2 : uniquement l'exécutable statique sur scratch. version1 : Ubuntu + gcc minimal, cache apt supprimé.
   version3 : Ubuntu + gcc avec les paquets recommandés + cache apt, tout figé par le commit.
2. **Dockerfile plutôt que commit :** le Dockerfile est un fichier texte versionné dans git (on voit qui
   a changé quoi, on peut relire) ; et l'image est reproductible / automatisable (CI, rebuild avec une
   nouvelle base, cache des couches).
3. **Quand commit est utile :** pour le dépannage ou l'exploration : garder l'état d'un conteneur
   qui plante pour l'analyser, ou sauvegarder rapidement un essai avant de l'écrire proprement dans un Dockerfile.
4. **Le point `.` :** c'est le contexte de build, le dossier envoyé au moteur Docker ; `COPY hello.c` cherche
   le fichier dans ce dossier. Lancé depuis le répertoire personnel, tout le home serait envoyé au moteur
   (lent, gros, risque d'inclure des fichiers privés) et `COPY hello.c` échouerait car hello.c n'est pas dans `~`
   (il est dans `~/lab04`).
5. **Multi-étapes vs compilation sur l'hôte :** pas besoin d'installer gcc sur la VM, la compilation est
   la même sur toutes les machines (version de gcc fixée par l'image), tout est décrit dans un seul Dockerfile,
   et l'image finale ne garde que le résultat.

## Nettoyage
```
docker rm -f hello_container registry
docker system df
docker image prune
```
Avant : images 2,757 Go, conteneurs 271 Mo. Après suppression des conteneurs : 271 Mo libérés
(conteneurs = 0 B). `docker image prune` : 0 B (pas d'image orpheline, toutes les images ont un tag).
