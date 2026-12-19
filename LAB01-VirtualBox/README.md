# LAB01 : Installation et gestion de machines virtuelles sous VirtualBox

Hôte : Windows 10, VirtualBox 7.2.4, CPU 4 threads, 8 Go RAM.

## 1. Création de la VM

| Paramètre | Valeur |
|---|---|
| Nom | Karim-Cloud (VM1 du TP) |
| OS | Ubuntu 22.04.5 LTS Desktop (64 bits) |
| vCPU | 2 |
| RAM | 2 Go (3 Go au départ, réduit à 2 Go car l'hôte n'a que 8 Go) |
| Disque | 25 Go VDI dynamique |
| Réseau | NAT |

Les commandes VBoxManage équivalentes aux actions de l'interface graphique sont dans
[host_lab01.ps1](host_lab01.ps1).

Remarque : l'installation d'Ubuntu a été lancée avec `VBoxManage unattended install`
(utilisateur `karim`, fuseau Africa/Tunis, installation minimale, Guest Additions depuis
`VBoxGuestAdditions.iso`). Les étapes sont les mêmes que l'assistant (langue, clavier,
installation minimale, effacer le disque, région, utilisateur) mais renseignées en ligne de commande.

Après l'installation, l'utilisateur karim n'était pas dans le groupe `sudo` (installation
automatique) : ajouté avec `usermod -aG sudo karim`.

## 2. Guest Additions

- Modules nécessaires installés : `build-essential dkms linux-headers-$(uname -r)`
- Guest Additions 7.2.4 installées depuis l'ISO (méthode 1) : dossier `/opt/VBoxGuestAdditions-7.2.4`,
  service `vboxadd-service` actif, modules `vboxguest`, `vboxsf`, `vboxvideo` chargés.

Sortie : [outputs/guest_lab01_part1.txt](outputs/guest_lab01_part1.txt)

## 3. Presse-papiers et glisser-déposer

Mode **Bidirectional** activé pour le presse-papiers et le drag & drop :
```
VBoxManage modifyvm Karim-Cloud --clipboard-mode bidirectional --drag-and-drop bidirectional
```

## 4. Dossier partagé

- Dossier sur l'hôte : `C:\Users\Dr.console\KarimShare`
- Nom du partage : `partage`

Montage manuel :
```
sudo mount -t vboxsf partage /mnt
```
Le fichier `bonjour_depuis_hote.txt` créé sous Windows est visible dans `/mnt`, et le fichier
`bonjour_depuis_vm.txt` écrit depuis la VM apparaît bien dans le dossier Windows.

**Q23 - Après redémarrage :** `/mnt` est vide, plus aucun montage vboxsf.
Conclusion : la commande `mount` n'est pas persistante, le montage est perdu à chaque redémarrage.
([outputs/guest_lab01_part2_after_reboot.txt](outputs/guest_lab01_part2_after_reboot.txt))

**Configuration permanente** - ligne ajoutée à la fin de `/etc/fstab` :
```
partage /mnt vboxsf comment=systemd.automount,nofail 0 0
```
J'ai ajouté `nofail` pour que la VM démarre quand même si le dossier partagé n'existe pas
(par exemple quand la VM est importée sur un autre PC).

**Q27 - Après redémarrage avec fstab :** le dossier est monté automatiquement
(autofs par systemd puis vboxsf), les deux fichiers sont visibles.
([outputs/guest_lab01_part3_after_fstab.txt](outputs/guest_lab01_part3_after_fstab.txt))

## 5. Export / Import

Export au format OVA (une seule archive, plus simple à transporter que OVF qui fait plusieurs fichiers),
avec l'option qui garde toutes les adresses MAC :
```
VBoxManage export Karim-Cloud --output Karim-Cloud.ova --ovf10 --manifest --options mac
```
Import sur l'autre machine : File → Import Appliance, ou
```
VBoxManage import Karim-Cloud.ova
```

## 6. Snapshot

Snapshot pris après l'installation et la configuration :
```
VBoxManage snapshot Karim-Cloud take "LAB01-Base" --description "Ubuntu 22.04 installe + Guest Additions + dossier partage (fstab)"
VBoxManage snapshot Karim-Cloud restore "LAB01-Base"
```
Sortie : [outputs/host_snapshot_clonage.txt](outputs/host_snapshot_clonage.txt)

## 7. Clonage

Deux clones créés à partir du snapshot `LAB01-Base` pour le LAB02 : `Karim-Cloud-VM2` et `Karim-Cloud-VM3`.

J'ai utilisé des **clones liés** et pas des clones complets : le disque de la VM fait ~14 Go
et il ne reste pas assez de place sur le disque de l'hôte pour deux copies complètes.
Le clone lié partage le disque de la VM d'origine et ne stocke que les différences.

| | Clone complet | Clone lié |
|---|---|---|
| Disque | copié entièrement | partagé avec l'original (différences seulement) |
| Espace | important | faible |
| Rapidité | lent | quasi instantané |
| Dépendance | autonome | dépend de la VM d'origine et de son snapshot |

Après le clonage, dans chaque clone j'ai changé le nom d'hôte (`karim-cloud-vm2`, `karim-cloud-vm3`)
et régénéré `/etc/machine-id`, sinon les deux VMs ont la même identité (et peuvent recevoir la même
adresse DHCP).
