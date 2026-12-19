# LAB02 : Configuration des modes d'accès réseau sous VirtualBox

## 1. Préparation des VMs

- VM1 = `Karim-Cloud`
- VM2 = `Karim-Cloud-VM2`, clone lié de VM1 (snapshot `LAB01-Base`), voir LAB01 partie 7
- VM3 = `Karim-Cloud-VM3`, clone lié pour la partie Port Forwarding

Les tests sont lancés depuis l'hôte avec [host_lab02_tests.sh](host_lab02_tests.sh) :
le script change le mode de la carte réseau des deux VMs (`VBoxManage controlvm ... nic1 <mode>`),
débranche/rebranche le câble virtuel pour que la VM redemande une adresse en DHCP, puis fait les pings.
Les commandes dans les VMs passent par `VBoxManage guestcontrol` (Guest Additions), ce qui marche
même quand la VM n'est pas joignable par le réseau.

Hôte : carte Wi-Fi `192.168.100.12/24` (passerelle 192.168.100.1), carte VirtualBox Host-Only `192.168.56.1/24`.

---

## 3. Mode NAT

Sorties : [outputs/lab02_nat.txt](outputs/lab02_nat.txt)

| Machine | Adresse IP | Masque réseau |
|---|---|---|
| Machine hôte | 192.168.100.12 | 255.255.255.0 |
| VM1 | 10.0.2.15 | 255.255.255.0 |
| VM2 | 10.0.2.15 | 255.255.255.0 |

| Source | Destination | Ping réussi ? |
|---|---|---|
| Hôte | VMs | Non |
| VMs | Hôte | Oui |
| VM1 | VM2 | Non (voir remarque) |
| VMs | Internet (8.8.8.8) | Oui |

Remarques :
- Les deux VMs ont la **même adresse 10.0.2.15** : en mode NAT chaque VM a son propre routeur NAT
  virtuel (passerelle 10.0.2.2), elles ne sont pas sur le même réseau.
- Le ping VM1 → 10.0.2.15 répond, mais avec un temps de 0,03 ms : c'est VM1 qui se répond à elle-même,
  ce n'est pas VM2. Donc VM1 ne peut pas joindre VM2.
- L'hôte ne peut pas joindre 10.0.2.15 : ce réseau n'existe qu'à l'intérieur de VirtualBox.
- VM → Internet et VM → hôte marchent car VirtualBox fait la traduction d'adresse : les paquets
  sortent avec l'adresse de l'hôte.

---

## 4. Mode Bridged (Accès par pont)

Sorties : [outputs/lab02_bridged.txt](outputs/lab02_bridged.txt)

Problème rencontré : l'hôte est connecté en Wi-Fi et le routeur ne donne pas d'adresse DHCP aux VMs
en pont (la VM reste sans IPv4, le DHCP expire après 45 s). J'ai donc mis des adresses fixes
libres dans le même réseau que l'hôte (vérifiées par ping avant) :
```
sudo nmcli con add type ethernet ifname enp0s3 con-name lab02-bridge ipv4.method manual \
     ipv4.addresses 192.168.100.201/24 ipv4.gateway 192.168.100.1 ipv4.dns 8.8.8.8
sudo nmcli con up lab02-bridge
```
(profil supprimé à la fin du TP, la VM est revenue en DHCP)

| Machine | Adresse IP | Masque réseau |
|---|---|---|
| Machine hôte | 192.168.100.12 | 255.255.255.0 |
| VM1 | 192.168.100.201 | 255.255.255.0 |
| VM2 | 192.168.100.202 | 255.255.255.0 |

| Source | Destination | Ping réussi ? |
|---|---|---|
| Hôte | VMs | Oui |
| VMs | Hôte | Non (pare-feu Windows) |
| VM1 | VM2 | Oui |
| VMs | Internet (8.8.8.8) | Oui |

Remarques :
- Les VMs sont sur le même réseau que l'hôte (192.168.100.0/24) comme n'importe quel autre PC du réseau.
- VM → hôte échoue : le pare-feu Windows bloque les requêtes ICMP entrantes (echo request) sur le
  réseau Wi-Fi. Ce n'est pas un problème de VirtualBox : l'hôte → VM marche dans l'autre sens.
  En NAT ça marchait car le ping arrive à l'hôte depuis l'hôte lui-même.

---

## 5. Mode Internal Network (Réseau interne)

Serveur DHCP créé pour le réseau `intnet1` ([outputs/lab02_dhcp_intnet1.txt](outputs/lab02_dhcp_intnet1.txt)) :
```
vboxmanage dhcpserver add --netname intnet1 --ip 10.10.10.1 --netmask 255.255.255.0 --lowerip 10.10.10.2 --upperip 10.10.10.12 --enable
```

Sorties : [outputs/lab02_intnet.txt](outputs/lab02_intnet.txt)

| Machine | Adresse IP | Masque réseau |
|---|---|---|
| Machine hôte | 192.168.100.12 (pas d'adresse sur intnet1) | 255.255.255.0 |
| VM1 | 10.10.10.2 | 255.255.255.0 |
| VM2 | 10.10.10.3 | 255.255.255.0 |

| Source | Destination | Ping réussi ? |
|---|---|---|
| Hôte | VMs | Non |
| VMs | Hôte | Non |
| VM1 | VM2 | Oui |
| VMs | Internet (8.8.8.8) | Non |

Remarques : les VMs reçoivent les adresses du serveur DHCP (première adresse de la plage 10.10.10.2,
puis 10.10.10.3). Pas de passerelle par défaut, donc « Network is unreachable » vers l'hôte et Internet.
C'est un réseau complètement isolé entre les VMs connectées au même nom de réseau.

---

## 6. Mode Host-Only

Adaptateur `VirtualBox Host-Only Ethernet Adapter` : 192.168.56.1/24, serveur DHCP activé
(192.168.56.100, plage 192.168.56.101 - 192.168.56.254).

Sorties : [outputs/lab02_hostonly.txt](outputs/lab02_hostonly.txt)

| Machine | Adresse IP | Masque réseau |
|---|---|---|
| Machine hôte | 192.168.56.1 | 255.255.255.0 |
| VM1 | 192.168.56.112 | 255.255.255.0 |
| VM2 | 192.168.56.113 | 255.255.255.0 |

| Source | Destination | Ping réussi ? |
|---|---|---|
| Hôte | VMs | Oui |
| VMs | Hôte | Non (pare-feu Windows) |
| VM1 | VM2 | Oui |
| VMs | Internet (8.8.8.8) | Non |

Remarques : réseau fermé entre l'hôte et les VMs, pas de passerelle donc pas d'Internet.
Comme en Bridged, le ping VM → hôte est bloqué par le pare-feu Windows (le réseau host-only est vu
comme un réseau public par Windows) ; la communication hôte ↔ VM fonctionne bien dans le sens hôte → VM.

---

## Comparaison des modes

| Mode | Hôte → VM | VM → Hôte | VM ↔ VM | Internet | Usage |
|---|---|---|---|---|---|
| NAT | Non (sauf port forwarding) | Oui | Non | Oui | accès Internet simple, par défaut |
| Bridged | Oui | Oui* | Oui | Oui | VM vue comme un PC du réseau (serveur) |
| Internal Network | Non | Non | Oui | Non | réseau de labo isolé entre VMs |
| Host-Only | Oui | Oui* | Oui | Non | tests entre hôte et VMs sans Internet |

\* si le pare-feu de l'hôte autorise le trafic entrant.

---

## 7. Port Forwarding

Sorties : [outputs/lab02_port_forwarding.txt](outputs/lab02_port_forwarding.txt) -
script [host_lab02_portforwarding.sh](host_lab02_portforwarding.sh)

**7.1** Apache installé sur VM3 (`sudo apt install apache2`), service `active (running)`,
`http://localhost:80` affiche « Apache2 Ubuntu Default Page: It works ».

**7.2 Accès distant**
- En NAT, le serveur n'est **pas accessible** depuis l'hôte (`http://10.0.2.15` ne répond pas) ni depuis
  le réseau extérieur : l'adresse 10.0.2.15 est cachée derrière le NAT de VirtualBox.
- Pour y accéder, il faut soit passer en Bridged, soit faire une redirection de port.
- En Bridged (VM3 = 192.168.100.203), `http://192.168.100.203:80` depuis le navigateur de l'hôte
  affiche bien la page Apache.

**7.3 Port Forwarding en NAT**

| Name | Protocol | Host IP | Host Port | Guest IP | Guest Port |
|---|---|---|---|---|---|
| Rule 1 | TCP | 192.168.100.12 | 3000 | 10.0.2.15 | 80 |

```
VBoxManage controlvm Karim-Cloud-VM3 natpf1 "Rule 1,tcp,192.168.100.12,3000,10.0.2.15,80"
```
Résultat : `http://192.168.100.12:3000` depuis l'hôte → `HTTP/1.1 200 OK`, page « Apache2 Ubuntu
Default Page ». La VM reste en NAT : VirtualBox écoute sur le port 3000 de l'hôte et renvoie
le trafic vers le port 80 de la VM.
