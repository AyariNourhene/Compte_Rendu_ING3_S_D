#!/usr/bin/env bash
# LAB02 - Tests des modes d'accès réseau (lancé depuis l'hôte Windows, Git Bash)
# VM1 = Karim-Cloud, VM2 = Karim-Cloud-VM2 (clone lié)
# Usage : bash host_lab02_tests.sh nat|bridged|intnet|hostonly
# Karim - Cloud & Virtualisation
export MSYS_NO_PATHCONV=1
VB="/c/Program Files/Oracle/VirtualBox/VBoxManage.exe"
WIFI="Qualcomm Atheros AR956x Wireless Network Adapter"
HOSTONLY="VirtualBox Host-Only Ethernet Adapter"
MODE=$1
OUT="$(dirname "$0")/outputs/lab02_$MODE.txt"; mkdir -p "$(dirname "$OUT")"

# exécuter une commande dans une VM (VBoxManage guestcontrol : marche quel que soit le mode réseau)
g() { "$VB" guestcontrol "$1" run --exe /bin/bash --username karim --password karim --timeout 30000 \
        --wait-stdout --wait-stderr -- -c "$2" 2>&1; }
ip_of() { g "$1" "ip -4 -o addr show enp0s3 | awk '{print \$4}' | head -1"; }
pingtest() { # $1 = VM ou "hote", $2 = cible
  if [ "$1" = hote ]; then
    echo "C:\\> ping -n 2 $2"; ping -n 2 -w 2000 "$2" | iconv -f CP850 -t UTF-8 2>/dev/null | grep -aE "TTL|Paquets|Packets|Impossible|expir|unreachable|inaccessible"
  else
    echo "karim@$1:~\$ ping -c 2 -W 2 $2"; g "$1" "ping -c 2 -W 2 $2 | tail -2"
  fi; echo
}

{
echo "############## Mode : $MODE ##############"
for vm in Karim-Cloud Karim-Cloud-VM2; do
  case $MODE in
    nat)      "$VB" controlvm $vm nic1 nat ;;
    bridged)  "$VB" controlvm $vm nic1 bridged "$WIFI" ;;
    intnet)   "$VB" controlvm $vm nic1 intnet intnet1 ;;
    hostonly) "$VB" controlvm $vm nic1 hostonly "$HOSTONLY" ;;
  esac
  # débrancher / rebrancher le câble virtuel : NetworkManager redemande une adresse (DHCP)
  [ "$MODE" != bridged ] && { "$VB" controlvm $vm setlinkstate1 off; sleep 3; "$VB" controlvm $vm setlinkstate1 on; }
done
sleep 20
echo; echo "=== Configuration des cartes réseau ==="
for vm in Karim-Cloud Karim-Cloud-VM2; do
  echo "$vm : $("$VB" showvminfo $vm --machinereadable | grep -E '^(nic1|bridgeadapter1|intnet1|hostonlyadapter1)=' | tr '\n' ' ')"
done

echo; echo "=== Adresses IP ==="
echo "--- Hôte (ipconfig) ---"
powershell -NoProfile -c "Get-NetIPAddress -AddressFamily IPv4 | ? {\$_.InterfaceAlias -in 'Wi-Fi','Ethernet'} | ft InterfaceAlias,IPAddress,PrefixLength -auto | Out-String" | sed '/^\s*$/d'
echo "(Ethernet = VirtualBox Host-Only Ethernet Adapter)"
for vm in Karim-Cloud Karim-Cloud-VM2; do
  echo "--- $vm (ifconfig enp0s3) ---"; g $vm "ifconfig enp0s3 | grep -E 'inet |ether'"
  g $vm "ip route | grep default || echo 'pas de passerelle par défaut'"
done
IP1=$(ip_of Karim-Cloud | cut -d/ -f1); IP2=$(ip_of Karim-Cloud-VM2 | cut -d/ -f1)
HOST=192.168.100.12; [ "$MODE" = hostonly ] && HOST=192.168.56.1
echo; echo "VM1=$IP1  VM2=$IP2  Hote=$HOST"

echo; echo "=== Tests de connectivité ==="
echo "--- Hôte -> VMs ---";          pingtest hote "$IP1"; pingtest hote "$IP2"
echo "--- VMs -> Hôte ---";          pingtest Karim-Cloud $HOST; pingtest Karim-Cloud-VM2 $HOST
echo "--- VM1 -> VM2 ---";           pingtest Karim-Cloud "$IP2"
echo "--- VMs -> Internet (8.8.8.8) ---"; pingtest Karim-Cloud 8.8.8.8; pingtest Karim-Cloud-VM2 8.8.8.8
} 2>&1 | tee "$OUT"
