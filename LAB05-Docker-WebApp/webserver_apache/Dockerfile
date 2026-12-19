FROM ubuntu:24.04
ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update && apt-get install -y apache2 && rm -rf /var/lib/apt/lists/*
# Configuration : nom du serveur (supprime l'avertissement AH00558)
RUN echo "ServerName localhost" >> /etc/apache2/apache2.conf
WORKDIR /var/www/html
COPY index.html .
EXPOSE 80
CMD ["apachectl", "-D", "FOREGROUND"]
