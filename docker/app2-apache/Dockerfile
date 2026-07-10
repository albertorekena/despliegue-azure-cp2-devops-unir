# php:8.3-apache incluye Apache httpd + mod_php ya integrados,
# evitando tener que configurar PHP-FPM + mod_proxy_fcgi manualmente.
# tag: app2-apache:casopractico2
FROM php:8.3-apache

# Docroot de esta imagen: /var/www/html
COPY index.php /var/www/html/index.php

EXPOSE 80
