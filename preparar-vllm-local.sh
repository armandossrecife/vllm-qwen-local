#!/usr/bin/env bash
# Prepara a pasta do vLLM local já descompactada (vllm-qwen-local).
# Coloque este script dentro da pasta, ao lado do .env e do docker-compose.yml.
# Uso: ./preparar-vllm-local.sh            (usa a pasta onde o script está)
#      ./preparar-vllm-local.sh /outra/pasta
set -euo pipefail

PASTA="${1:-$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)}"

info() { echo -e "\n\033[1;34m==> $*\033[0m"; }
erro() { echo -e "\033[1;31mERRO: $*\033[0m" >&2; exit 1; }

cd "$PASTA" || erro "não foi possível entrar em $PASTA"

info "1/3 Conferindo os arquivos em $PASTA"
for f in docker-compose.yml .env teste_chat.py; do
  [ -f "$f" ] || erro "$f não encontrado em $PASTA. Rode o script dentro da pasta descompactada."
  echo "  ok  $f"
done

info "2/3 Criando o cache de modelos ~/.cache/huggingface"
mkdir -p "$HOME/.cache/huggingface"

info "3/3 Configurando a chave da API (VLLM_API_KEY)"
if grep -q '^VLLM_API_KEY=troque-esta-chave' .env; then
  cp .env ".env.bak.$(date +%Y%m%d%H%M%S)"
  CHAVE="sk-local-$(head -c 24 /dev/urandom | od -An -tx1 | tr -d ' \n')"
  sed -i "s|^VLLM_API_KEY=.*|VLLM_API_KEY=$CHAVE|" .env
  echo "Chave gerada e gravada no .env (cópia anterior em .env.bak.*)."
else
  CHAVE="$(grep '^VLLM_API_KEY=' .env | cut -d= -f2-)"
  echo "O .env já tinha uma chave personalizada; mantida."
fi
chmod 600 .env

echo
read -r -p "Deseja revisar o .env no nano agora? [s/N] " RESP || RESP=""
if [[ "${RESP,,}" == s* ]]; then nano .env; fi

echo -e "\n\033[1;32mPasta pronta: $PASTA\033[0m"
echo "Modelo configurado: $(grep '^MODEL=' .env | cut -d= -f2-)"
echo
echo "Próximos passos:"
echo "  cd $PASTA"
echo "  export VLLM_API_KEY=$CHAVE"
echo "  docker compose up -d && docker compose logs -f vllm"
