#!/usr/bin/env bash
# LAB02 - Partie 7 : Port Forwarding (VM3 = Karim-Cloud-VM3, clone de VM1, mode NAT)
# Karim - Cloud & Virtualisation
export MSYS_NO_PATHCONV=1
VB="/c/Program Files/Oracle/VirtualBox/VBoxManage.exe"
VM=Karim-Cloud-VM3
WIFI="Qualcomm Atheros AR956x Wireless Network Adapter"
HOST=192.168.100.12
OUT="$(dirname "$0")/outputs/lab02_port_forwarding.txt"
g() { echo "karim@karim-cloud-vm3:~\$ $1"; "$VB" guestcontrol $VM run --exe /bin/bash --username karim --password karim \
        --timeout 300000 --wait-stdout --wait-stderr -- -c "$1" 2>&1; echo; }
hcurl() { echo "C:\\> curl -s -m 5 $1"; curl -s -m 5 "$1" | grep -o '<title>.*</title>' || echo "(échec : pas de réponse)"; echo; }
{
echo "=== 7.1 Installation Apache sur VM3 ==="
g "sudo -n apt-get update -qq; sudo -n DEBIAN_FRONTEND=noninteractive apt-get install -y apache2 2>&1 | tail -2"
g "systemctl status apache2 --no-pager | head -5"
g "curl -s http://localhost:80 | grep -o '<title>.*</title>'"
g "ip -4 -o addr show enp0s3 | awk '{print \$4}'"

echo "=== 7.2 Accès depuis l'hôte en mode NAT (sans redirection) ==="
hcurl http://10.0.2.15:80

echo "=== 7.2 Passage en mode Bridged ==="
"$VB" controlvm $VM nic1 bridged "$WIFI"
echo "(DHCP du routeur Wi-Fi ne répond pas aux VMs en pont -> adresse fixe 192.168.100.203)"
g "sudo -n nmcli con add type ethernet ifname enp0s3 con-name lab02-bridge ipv4.method manual ipv4.addresses 192.168.100.203/24 ipv4.gateway 192.168.100.1 autoconnect no >/dev/null; timeout 30 sudo -n nmcli con up lab02-bridge >/dev/null; ifconfig enp0s3 | grep 'inet '"
hcurl http://192.168.100.203:80
g "sudo -n nmcli con delete lab02-bridge"

echo "=== 7.3 Retour en NAT + règle de Port Forwarding ==="
"$VB" controlvm $VM nic1 nat
"$VB" controlvm $VM setlinkstate1 off; sleep 3; "$VB" controlvm $VM setlinkstate1 on; sleep 15
g "ip -4 -o addr show enp0s3 | awk '{print \$4}'"
echo "PS C:\\> VBoxManage controlvm $VM natpf1 \"Rule 1,tcp,$HOST,3000,10.0.2.15,80\""
"$VB" controlvm $VM natpf1 "Rule 1,tcp,$HOST,3000,10.0.2.15,80" 2>&1
"$VB" showvminfo $VM --machinereadable | grep -i "^Forwarding"
echo
hcurl http://$HOST:3000
echo "C:\\> curl -sI http://$HOST:3000"; curl -sI -m 5 http://$HOST:3000 | head -3
} 2>&1 | tee "$OUT"
