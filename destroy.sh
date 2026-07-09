#!/usr/bin/env bash

# Destroys:
# 1. Imágenes en ACR
# 2. Aplicación en Máquina Virtual con Podman
# 3. Clúster de Kubernetes
# 4. Aplicación sobre Kubernetes

# Makes the script terminate properly if anything fails
set -euo pipefail


# -----------------
# --- UTILITIES ---
# -----------------
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TF_DIR="$ROOT_DIR/terraform"
ANSIBLE_DIR="$ROOT_DIR/ansible"

on_error() {
  echo "*** EL PROCESO SE HA DETENIDO EN LA LÍNEA $1 ***" >&2
  exit 1
}
trap 'on_error $LINENO' ERR


# --------------
# --- CHECKS ---
# --------------
echo "*** COMPROBANDO REQUISITOS PREVIOS ***"
for bin in terraform az; do
  command -v "$bin" >/dev/null 2>&1 || { echo "*** NO SE ENCUENTRA '$bin' EN EL PATH. INSTÁLALO ANTES DE CONTINUAR ***" >&2; exit 1; }
done
az account show >/dev/null 2>&1 || { echo "*** NO HAY SESIÓN ACTIVA DE AZURE CLI. EJECUTA 'az login' PRIMERO ***" >&2; exit 1; }
[ -f "$TF_DIR/terraform.tfstate" ] || echo "*** AVISO: NO SE ENCONTRÓ terraform.tfstate; PUEDE QUE NO HAYA NADA DESPLEGADO ***"
echo "*** REQUISITOS VERIFICADOS ***"


# -------------------------------
# --- DESTRUCTION AND CLEANUP ---
# -------------------------------
cd "$TF_DIR"

echo "*** DESTRUYENDO INFRAESTRUCTURA ***"
terraform plan -destroy
terraform destroy

echo "*** LIMPIANDO FICHEROS LOCALES ***"
rm -f "$TF_DIR"/acr.tfplan "$TF_DIR"/vm.tfplan "$TF_DIR"/aks.tfplan
rm -f "$ANSIBLE_DIR/inventory/hosts.ini"
rm -f "$ANSIBLE_DIR/inventory/group_vars/all.yml"
rm -f "$ANSIBLE_DIR/playbooks/.aks-kubeconfig"

echo "*** INFRAESTRUCTURA DESTRUIDA Y FICHEROS LOCALES LIMPIADOS ***"