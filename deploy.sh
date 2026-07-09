#!/usr/bin/env bash

# Deployement:
# 1. Imágenes en ACR
# 2. Aplicación en Máquina Virtual con Podman
# 3. Clúster de Kubernetes
# 4. Aplicación sobre Kubernetes

# Copy terraform/terraform.tfvars.example to terraform/terraform.tfvars and fill it with your own values:

# Makes the script terminate properly if anything fails
set -euo pipefail


# -----------------
# --- UTILITIES ---
# -----------------
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TF_DIR="$ROOT_DIR/terraform"
ANSIBLE_DIR="$ROOT_DIR/ansible"
APP1_AUTH_USER="$(awk '/htpasswd -cb/ {print $(NF-1)}' "$ROOT_DIR/docker/app1-nginx/Dockerfile")"
APP1_AUTH_PASSWORD="$(awk '/htpasswd -cb/ {print $NF}' "$ROOT_DIR/docker/app1-nginx/Dockerfile")"

# on_error autoexecutes whenever there's an error executing the script
on_error() {
  echo "*** EL DESPLIEGUE SE HA DETENIDO EN LA LÍNEA $1 ***" >&2
  exit 1
}
trap 'on_error $LINENO' ERR

# tfvar() extracts variables from terraform.tfvars
tfvar() {
  grep -E "^[[:space:]]*$1[[:space:]]*=" "$TF_DIR/terraform.tfvars" 2>/dev/null \
    | head -n1 \
    | sed -E 's/^[^=]+=[[:space:]]*"?([^"]*)"?[[:space:]]*$/\1/' \
    || true
}

# Locates requirements.txt. Returns 1 if it finds nothing
collection_requirements_path() {
  local fqcn="$1" base

  base="$(ansible-galaxy collection list 2>/dev/null \
    | awk -v want="$fqcn" '/^# / {path=$2} $1==want {print path; exit}')"
  [ -n "$base" ] || return 1

  echo "$base/${fqcn%%.*}/${fqcn#*.}/requirements.txt"
}


# --------------
# --- CHECKS ---
# --------------
echo "*** COMPROBANDO REQUISITOS ***"

# Checking for commands
for bin in terraform az docker ansible-playbook ansible-galaxy ansible python3; do
  command -v "$bin" >/dev/null 2>&1 || { echo "*** NO SE ENCUENTRA '$bin' EN EL PATH. INSTÁLALO ANTES DE CONTINUAR. ***" >&2; exit 1; }
done
[ -f "$TF_DIR/terraform.tfvars" ] || { echo "*** FALTA $TF_DIR/terraform.tfvars (COPIA terraform.tfvars.example Y RELLÉNALO). ***" >&2; exit 1; }
az account show >/dev/null 2>&1 || { echo "*** NO HAY SESIÓN ACTIVA DE AZURE CLI. EJECUTA 'az login'. ***" >&2; exit 1; }
docker info >/dev/null 2>&1 || { echo "*** DOCKER NO ESTÁ CORRIENDO. INÍCIALO ANTES DE CONTINUAR. ***" >&2; exit 1; }
mkdir -p "$ANSIBLE_DIR/inventory/group_vars"
echo "*** REQUISITOS VERIFICADOS ***"


# --------------------------
# --- 1. Imágenes en ACR ---
# --------------------------
echo "*** 1. Imágenes en ACR ***"

cd "$TF_DIR"
terraform init -input=false
terraform plan -input=false \
  -target=azurerm_resource_group.main \
  -target=azurerm_container_registry.acr \
  -out=acr.tfplan
terraform apply -input=false "acr.tfplan"

ACR_LOGIN_SERVER="$(terraform output -raw acr_login_server)"
ACR_ADMIN_USERNAME="$(terraform output -raw acr_admin_username)"
ACR_ADMIN_PASSWORD="$(terraform output -raw acr_admin_password)"
ACR_NAME="$ACR_ADMIN_USERNAME"

echo "*** AUTENTICANDO DOCKER/ACR ***"
az acr login --name "$ACR_NAME"
cd "$ROOT_DIR"
echo "*** CONSTRUYENDO Y PUBLICANDO IMÁGENES EN EL ACR ***"
docker build --platform linux/amd64 -t "$ACR_LOGIN_SERVER/app1-nginx:casopractico2" ./docker/app1-nginx
docker build --platform linux/amd64 -t "$ACR_LOGIN_SERVER/app2-apache:casopractico2" ./docker/app2-apache
docker push "$ACR_LOGIN_SERVER/app1-nginx:casopractico2"
docker push "$ACR_LOGIN_SERVER/app2-apache:casopractico2"

echo "*** 1. Imágenes en ACR COMPLETADO: $ACR_LOGIN_SERVER ***"

# Writing ansible variables in all.yml
cat > "$ANSIBLE_DIR/inventory/group_vars/all.yml" <<EOF
acr_login_server: "$ACR_LOGIN_SERVER"
acr_admin_username: "$ACR_ADMIN_USERNAME"
acr_admin_password: "$ACR_ADMIN_PASSWORD"

app1_image: "{{ acr_login_server }}/app1-nginx:casopractico2"
app2_image: "{{ acr_login_server }}/app2-apache:casopractico2"

aks_resource_group: "PENDING"
aks_cluster_name: "PENDING"
aks_namespace: "casopractico2"
EOF


# ---------------------------------------------------
# --- 2. Aplicación en Máquina Virtual con Podman ---
# ---------------------------------------------------
echo "*** 2. Aplicación en Máquina Virtual con Podman ***"

cd "$TF_DIR"
terraform plan -input=false \
  -target=azurerm_linux_virtual_machine.vm \
  -target=azurerm_subnet_network_security_group_association.vm \
  -out=vm.tfplan
terraform apply -input=false "vm.tfplan"

VM_IP="$(terraform output -raw vm_public_ip)"
VM_ADMIN_USERNAME="$(tfvar vm_admin_username)"; VM_ADMIN_USERNAME="${VM_ADMIN_USERNAME:-adminuser}"
VM_ADMIN_PASSWORD="$(tfvar vm_admin_password)"
[ -n "$VM_ADMIN_PASSWORD" ] || { echo "*** NO SE PUDO LEER VM_ADMIN_PASSWORD DESDE TERRAFORM.TFVARS ***" >&2; exit 1; }

cat > "$ANSIBLE_DIR/inventory/hosts.ini" <<EOF
[vm]
vm-casopractico2 ansible_host=$VM_IP

[vm:vars]
ansible_user=$VM_ADMIN_USERNAME
ansible_password=$VM_ADMIN_PASSWORD
ansible_become=true
ansible_become_method=sudo

[local]
localhost ansible_connection=local ansible_python_interpreter=$ANSIBLE_DIR/.venv/bin/python
EOF

cd "$ANSIBLE_DIR"
ansible-galaxy collection install -r requirements.yml

PING_OK=false
for i in $(seq 1 20); do
  if ansible -i inventory/hosts.ini vm -m ping >/dev/null 2>&1; then
    PING_OK=true
    break
  fi

  echo "Intentando conexión SSH con VM (${i}/20)..."

  sleep 10
done

[ "$PING_OK" = true ] || { echo "*** LA VM NO RESPONDIÓ AL PING DE ANSIBLE TRAS VARIOS INTENTOS. ***" >&2; exit 1; }
ansible -i inventory/hosts.ini vm -m ping
ansible-playbook playbooks/vm.yml


# --------------------------------
# --- 3. Clúster de Kubernetes ---
# --------------------------------
echo "*** 3. Clúster de Kubernetes ***"

cd "$TF_DIR"
terraform plan -input=false \
  -target=azurerm_kubernetes_cluster.aks \
  -target=azurerm_role_assignment.aks_acr_pull \
  -out=aks.tfplan
terraform apply -input=false "aks.tfplan"

AKS_CLUSTER_NAME="$(terraform output -raw aks_cluster_name)"
AKS_RESOURCE_GROUP="$(tfvar resource_group_name)"; AKS_RESOURCE_GROUP="${AKS_RESOURCE_GROUP:-rg-casopractico2}"

az aks get-credentials \
  --resource-group "$AKS_RESOURCE_GROUP" \
  --name "$AKS_CLUSTER_NAME" \
  --overwrite-existing

# Writing ansible variables in all.yml
sed -i.bak \
  -e "s/aks_resource_group: \"PENDING\"/aks_resource_group: \"$AKS_RESOURCE_GROUP\"/" \
  -e "s/aks_cluster_name: \"PENDING\"/aks_cluster_name: \"$AKS_CLUSTER_NAME\"/" \
  "$ANSIBLE_DIR/inventory/group_vars/all.yml"

rm -f "$ANSIBLE_DIR/inventory/group_vars/all.yml.bak"


# --------------------------------------
# --- 4. Aplicación sobre Kubernetes ---
# --------------------------------------
echo "*** 4. Aplicación sobre Kubernetes ***"

cd "$ANSIBLE_DIR"
PYTHON_VENV_BIN="$ANSIBLE_DIR/.venv/bin/python"
if [ ! -x "$PYTHON_VENV_BIN" ]; then
  python3 -m venv .venv
fi

AZCOLLECTION_REQ="$(collection_requirements_path azure.azcollection)" \
  || { echo "*** NO SE ENCUENTRA INSTALADA LA COLLECTION AZURE.AZCOLLECTION ***" >&2; exit 1; }
K8S_CORE_REQ="$(collection_requirements_path kubernetes.core)" \
  || { echo "*** NO SE ENCUENTRA INSTALADA LA COLLECTION KUBERNETES.CORE ***" >&2; exit 1; }
[ -f "$AZCOLLECTION_REQ" ] || { echo "*** NO SE ENCUENTRA $AZCOLLECTION_REQ ***" >&2; exit 1; }
[ -f "$K8S_CORE_REQ" ] || { echo "*** NO SE ENCUENTRA $K8S_CORE_REQ ***" >&2; exit 1; }

.venv/bin/pip install --upgrade pip >/dev/null
.venv/bin/pip install -r "$AZCOLLECTION_REQ" -r "$K8S_CORE_REQ"

ansible-playbook playbooks/aks.yml

APP2_IP=""
for i in $(seq 1 20); do
  APP2_IP="$(kubectl --kubeconfig "$ANSIBLE_DIR/playbooks/.aks-kubeconfig" \
    -n casopractico2 get svc app2-apache -o jsonpath='{.status.loadBalancer.ingress[0].ip}' 2>/dev/null || true)"
  [ -n "$APP2_IP" ] && break

  echo "Esperando IP pública del LoadBalancer (${i}/20)..."

  sleep 10
done

[ -n "$APP2_IP" ] || { echo "*** NO SE OBTUVO LA IP PÚBLICA DE APP2-APACHE TRAS VARIOS INTENTOS. ***" >&2; exit 1; }


# ---------------
# --- SUMMARY ---
# ---------------
echo "*** DESPLIEGUE COMPLETO ***"
echo "1. Imágenes en ACR: $ACR_LOGIN_SERVER"
echo "2. Aplicación en Máquina Virtual con Podman: https://$VM_IP (user:$APP1_AUTH_USER, password:$APP1_AUTH_PASSWORD)"
echo "3. Clúster de Kubernetes: $AKS_CLUSTER_NAME"
echo "4. Aplicación sobre Kubernetes: http://$APP2_IP"
echo "*** DESPLIEGUE COMPLETO ***"