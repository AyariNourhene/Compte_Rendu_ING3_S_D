#!/usr/bin/env bash
# LAB01 - Q23 : après redémarrage, le montage manuel a disparu -> configuration permanente /etc/fstab
cd "$(dirname "$0")"; source ../lib.sh; mkdir -p outputs
{
section "Q23 - Après redémarrage (montage manuel uniquement)"
run uptime
run "mount | grep vboxsf || echo 'Aucun dossier vboxsf monté'"
run "ls -A /mnt | head; echo \"(nombre d'éléments dans /mnt : \$(ls -A /mnt | wc -l))\""

section "5.3 Configuration permanente : /etc/fstab"
echo "(option nofail ajoutée : la VM démarre même si le dossier partagé n'existe pas sur un autre PC)"
run "grep -q '^partage ' /etc/fstab || echo 'partage /mnt vboxsf comment=systemd.automount,nofail 0 0' | sudo tee -a /etc/fstab"
run "tail -3 /etc/fstab"
} 2>&1 | tee outputs/guest_lab01_part2_after_reboot.txt
