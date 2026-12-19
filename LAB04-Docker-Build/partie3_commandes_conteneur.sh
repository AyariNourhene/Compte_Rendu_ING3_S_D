# Commandes tapées DANS le conteneur hello_container (invite root@<id>:/#)
apt-get update && apt-get install -y gcc
mkdir /hello_directory && cd /hello_directory
cat > hello.c <<'EOC'
#include <stdio.h>
int main(void) { printf("Hello From Docker LAB !\n"); return 0; }
EOC
gcc -o hello hello.c
./hello
exit
