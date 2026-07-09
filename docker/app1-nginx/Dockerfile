# alpine is lightweight and optimized for docker containers
# tag: app1-nginx:casopractico2
FROM nginx:alpine

# ·openssl: generates x.509 certificate
# ·apache2-utils: htpasswd
RUN apk add --no-cache openssl apache2-utils

# Folder for Ssl certificates
RUN mkdir -p /etc/nginx/ssl

RUN openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
  -keyout /etc/nginx/ssl/key.pem \
  -out /etc/nginx/ssl/cert.pem \
  -subj "/C=ES/ST=Madrid/L=Madrid/O=UNIR/OU=DevOps/CN=casopractico2"

# Test user for htpasswd
RUN htpasswd -cb /etc/nginx/.htpasswd admin admin1234!

COPY nginx.conf /etc/nginx/conf.d/default.conf

COPY index.html /usr/share/nginx/html/index.html

EXPOSE 443

CMD ["nginx", "-g", "daemon off;"]