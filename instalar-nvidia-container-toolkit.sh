#!/usr/bin/env bash
# Instala o NVIDIA Container Toolkit e configura o Docker para usar a GPU.
# Uso: bash instalar-nvidia-container-toolkit.sh
set -euo pipefail

KEYRING=/usr/share/keyrings/nvidia-container-toolkit-keyring.gpg
LISTA=/etc/apt/sources.list.d/nvidia-container-toolkit.list

info() { echo -e "\n\033[1;34m==> $*\033[0m"; }
erro() { echo -e "\033[1;31mERRO: $*\033[0m" >&2; exit 1; }

# Verificações iniciais
command -v nvidia-smi >/dev/null || erro "nvidia-smi não encontrado: instale o driver NVIDIA primeiro."
command -v docker     >/dev/null || erro "Docker não encontrado."
command -v curl       >/dev/null || { info "Instalando curl"; sudo apt update && sudo apt install -y curl; }
command -v gpg        >/dev/null || { info "Instalando gnupg"; sudo apt update && sudo apt install -y gnupg; }

info "Driver detectado"
nvidia-smi --query-gpu=name,driver_version,memory.total --format=csv,noheader

info "1/5 Importando a chave GPG do repositório NVIDIA"
curl -fsSL https://nvidia.github.io/libnvidia-container/gpgkey | \
  sudo gpg --dearmor --yes -o "$KEYRING"

info "2/5 Adicionando o repositório do NVIDIA Container Toolkit"
curl -fsSL https://nvidia.github.io/libnvidia-container/stable/deb/nvidia-container-toolkit.list | \
  sed "s#deb https://#deb [signed-by=$KEYRING] https://#g" | \
  sudo tee "$LISTA" >/dev/null

info "3/5 Instalando o nvidia-container-toolkit"
sudo apt update
sudo apt install -y nvidia-container-toolkit

info "4/5 Configurando o runtime NVIDIA no Docker"
sudo nvidia-ctk runtime configure --runtime=docker

info "5/5 Reiniciando o Docker"
sudo systemctl restart docker

info "Teste: GPU visível dentro de um contêiner"
if sudo docker run --rm --gpus all ubuntu nvidia-smi; then
  echo -e "\n\033[1;32mPronto: o Docker já enxerga a GPU. Siga com 'docker compose up -d'.\033[0m"
else
  erro "o contêiner não enxergou a GPU. Confira 'sudo journalctl -u docker -n 50'."
fi
