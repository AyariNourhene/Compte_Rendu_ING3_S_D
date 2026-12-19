# Fonctions communes aux scripts des TPs (Karim - Cloud & Virtualisation)
# run <commande> : affiche la commande puis sa sortie (stdout + stderr)
run() {
  echo "karim@karim-cloud:$(pwd | sed "s|$HOME|~|")\$ $*"
  bash -c "$*" 2>&1
  echo
}
section() { echo; echo "==================== $* ===================="; echo; }
