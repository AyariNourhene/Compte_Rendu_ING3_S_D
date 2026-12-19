#!/usr/bin/env bash
# LAB01 - Partie invité (dans la VM Ubuntu) : Guest Additions et dossier partagé
# Karim - Cloud & Virtualisation
cd "$(dirname "$0")"; source ../lib.sh; mkdir -p outputs
{
section "Système invité installé"
run "cat /etc/os-release | head -4"
run hostnamectl
run "lscpu | grep -E '^CPU\(s\)|Model name'"
run free -h
run "lsblk -d -o NAME,SIZE,TYPE | grep disk"

section "3.1 Modules noyau nécessaires aux Guest Additions"
run sudo apt-get update -qq
run "sudo DEBIAN_FRONTEND=noninteractive apt-get install -y build-essential dkms linux-headers-\$(uname -r) 2>&1 | tail -3"

section "3.2 Guest Additions (installées depuis l'ISO VBoxGuestAdditions.iso)"
run "lsmod | grep -i vbox"
run "modinfo vboxguest | grep -E '^version|^filename'"
run "systemctl status vboxadd-service --no-pager | head -4"
run "ls /opt/ | grep -i VBox"

section "5.2 Dossier partagé : montage manuel avec mount"
run "sudo umount /mnt 2>/dev/null; true"
run sudo mount -t vboxsf partage /mnt
run "cd /mnt && ls -l"
run cat /mnt/bonjour_depuis_hote.txt
run "echo 'Fichier ecrit depuis la VM Ubuntu (Karim-Cloud)' | sudo tee /mnt/bonjour_depuis_vm.txt"
run "mount | grep vboxsf"
} 2>&1 | tee outputs/guest_lab01_part1.txt
