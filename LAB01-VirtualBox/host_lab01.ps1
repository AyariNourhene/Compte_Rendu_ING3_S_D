# LAB01 - Partie hyperviseur (hôte Windows, PowerShell)
# Équivalent en ligne de commande (VBoxManage) des actions faites dans l'interface VirtualBox
# Karim - Cloud & Virtualisation
$vb  = "C:\Program Files\Oracle\VirtualBox\VBoxManage.exe"
$vm  = "Karim-Cloud"                                   # VM1 du TP (VM1-Ubuntu-Desktop)
$dir = "$env:USERPROFILE\VirtualBox VMs\$vm"
$iso = "$env:USERPROFILE\VirtualBox VMs\ISO\ubuntu-22.04.5-desktop-amd64.iso"

# --- 2.1 Création de la machine virtuelle : 2 vCPU, 3 Go RAM, disque 25 Go ---
& $vb createvm --name $vm --ostype Ubuntu_64 --register
& $vb modifyvm $vm --cpus 2 --memory 3072 --vram 64 --graphicscontroller vmsvga --ioapic on --nic1 nat
& $vb createmedium disk --filename "$dir\$vm.vdi" --size 25600 --format VDI
& $vb storagectl $vm --name SATA --add sata --controller IntelAhci
& $vb storageattach $vm --storagectl SATA --port 0 --device 0 --type hdd --medium "$dir\$vm.vdi"
& $vb storagectl $vm --name IDE --add ide

# --- 2.2 Installation du système invité ---
# (installation pilotée par VBoxManage unattended : langue, clavier, installation minimale,
#  effacement du disque, région, utilisateur karim + Guest Additions depuis VBoxGuestAdditions.iso)
& $vb unattended install $vm --iso $iso --user karim --password karim --full-user-name "Karim" `
      --hostname "karim-cloud.local" --install-additions --time-zone "Africa/Tunis" `
      --locale en_US --country TN --package-selection-adjustment minimal --start-vm headless

# --- 4. Presse-papiers et glisser-déposer bidirectionnels ---
& $vb modifyvm $vm --clipboard-mode bidirectional --drag-and-drop bidirectional

# --- 5.1 Dossier partagé (Folder name = partage) ---
New-Item -ItemType Directory -Force "$env:USERPROFILE\KarimShare"
& $vb sharedfolder add $vm --name partage --hostpath "$env:USERPROFILE\KarimShare"

# --- 6.1 Export (OVA, avec toutes les adresses MAC) ---
& $vb export $vm --output "$env:USERPROFILE\VirtualBox VMs\Export\Karim-Cloud.ova" --ovf10 --manifest --options mac
# --- 6.2 Import ---
& $vb import "$env:USERPROFILE\VirtualBox VMs\Export\Karim-Cloud.ova" --dry-run
#   (import réel : & $vb import <fichier.ova> --vsys 0 --vmname "Karim-Cloud-Importee")

# --- 8.1 Snapshot ---
& $vb snapshot $vm take "LAB01-Base" --description "Ubuntu installé + Guest Additions + dossier partagé"
& $vb snapshot $vm list
# --- 8.2 Restauration (VM arrêtée) ---
& $vb snapshot $vm restore "LAB01-Base"

# --- 7. Clonage : clone lié (Linked Clone) à partir du snapshot, et clone complet ---
& $vb clonevm $vm --name "Karim-Cloud-VM2" --snapshot "LAB01-Base" --options link --register
#   clone complet : & $vb clonevm $vm --name "Karim-Cloud-VM2" --mode machine --register
