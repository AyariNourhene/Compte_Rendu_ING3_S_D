#!/usr/bin/env bash
# LAB01 - Q27 : après redémarrage avec l'entrée fstab, le dossier partagé est monté automatiquement
cd "$(dirname "$0")"; source ../lib.sh; mkdir -p outputs
{
section "Q27 - Après redémarrage avec /etc/fstab"
run uptime
run "ls -l /mnt"
run "mount | grep /mnt"
} 2>&1 | tee outputs/guest_lab01_part3_after_fstab.txt
