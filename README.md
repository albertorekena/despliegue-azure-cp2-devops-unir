# Caso Práctico 2 - Automatización de Despliegues en Entornos Cloud

Desplegar de forma totalmente automatizada sobre Microsoft Azure una infraestructura y dos aplicaciones en contenedor mediante Terraform y Ansible.

## Objetivos

1. **Azure Container Registry (ACR)** — registry privado accesible desde Internet con autenticación y las imágenes de las dos aplicaciones
2. **Aplicación en VM con Podman** — servidor Nginx con certificado x.509 autofirmado y autenticación básica (htpasswd). Imagen descargada desde el ACR (app1-nginx)
3. **Cluster AKS** — cluster de Kubernetes gestionado en Azure con un único worker. Y, con conectividad y credenciales configuradas hacia el ACR
4. **Aplicación en Kubernetes** servidor Apache/PHP con almacenamiento persistente. Imagen descargada desde el ACR (app2-apache)

## Herramientas

- **Terraform** — aprovisionamiento de toda la infraestructura en Azure.
- **Ansible** — configuración de la VM, despliegue de las aplicaciones y gestión del cluster de Kubernetes.
- **Docker** — construcción de las imágenes de las dos aplicaciones.
- **Podman** — motor de contenedores en la máquina virtual.
- **Azure CLI** — autenticación y operaciones puntuales de soporte (login en ACR, credenciales de AKS).
- **Kubernetes (AKS)** — orquestación de la aplicación con almacenamiento persistente.

## Despliegue

1. Copiar `terraform/terraform.tfvars.example` a `terraform/terraform.tfvars` y rellenándolo con valores propios
2. Activar sesión de Azure CLI con `az login`
3. Docker en ejecución
3. Ejecutar en la terminal `./deploy.sh`

## Destrucción de la infraestructura

Destrucción de la infraestructura y limpieza de los ficheros locales generados durante el despliegue. Ejecutar en la terminal `./destroy.sh`