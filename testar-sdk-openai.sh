#!/usr/bin/env bash
# Testa a instância vLLM com o SDK oficial da OpenAI (teste_chat.py).
# Cria/usa um ambiente virtual .venv na pasta do script e lê o .env.
# Uso: ./testar-sdk-openai.sh            URL=http://outro-host:8000 ./testar-sdk-openai.sh
set -euo pipefail

PASTA="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$PASTA"
VENV="$PASTA/.venv"
PY="$VENV/bin/python"

info() { echo -e "\n\033[1;34m==> $*\033[0m"; }
ok()   { echo -e "\033[1;32m$*\033[0m"; }
erro() { echo -e "\033[1;31mERRO: $*\033[0m" >&2; exit 1; }

[ -f .env ]          || erro ".env não encontrado em $PASTA."
[ -f teste_chat.py ] || erro "teste_chat.py não encontrado em $PASTA."
command -v python3 >/dev/null || erro "python3 não instalado."

ler_env() { grep -E "^$1=" .env | tail -1 | cut -d= -f2- | tr -d '"'"'"; }
export VLLM_API_KEY="$(ler_env VLLM_API_KEY)"
export MODELO="$(ler_env SERVED_NAME)"; MODELO="${MODELO:-qwen}"
export URL="${URL:-http://localhost:8000}"
[ -n "$VLLM_API_KEY" ] || erro "VLLM_API_KEY vazia no .env."

info "1/4 Ambiente virtual ($VENV)"
if [ ! -x "$PY" ]; then
  if ! python3 -m venv "$VENV" 2>/dev/null; then
    rm -rf "$VENV"
    VER="$(python3 -c 'import sys; print(f"{sys.version_info[0]}.{sys.version_info[1]}")')"
    info "Instalando python${VER}-venv (necessário no Ubuntu)"
    sudo apt update && sudo apt install -y "python${VER}-venv"
    python3 -m venv "$VENV"
  fi
  ok "Ambiente criado."
else
  ok "Ambiente já existe; reutilizando."
fi

info "2/4 SDK da OpenAI"
if "$PY" -c "import openai" 2>/dev/null; then
  ok "openai já instalado ($("$PY" -c 'import openai; print(openai.__version__)'))."
else
  "$PY" -m pip install --quiet --upgrade pip
  "$PY" -m pip install --quiet openai
  ok "openai $("$PY" -c 'import openai; print(openai.__version__)') instalado."
fi

info "3/4 Servidor em $URL"
CODIGO="$(curl -s -o /dev/null -w '%{http_code}' "$URL/health" || true)"
[ "$CODIGO" = "200" ] || erro "servidor não respondeu (HTTP $CODIGO). Veja: docker compose logs -f vllm"
ok "No ar | modelo: $MODELO | chave: ${VLLM_API_KEY:0:12}…"

info "4/4 Executando teste_chat.py (streaming, TTFT e tokens/s)"
"$PY" teste_chat.py || erro "o teste falhou. Se for 401, recrie o contêiner: docker compose up -d --force-recreate"

echo; ok "Teste com o SDK concluído."
echo "Para usar o ambiente no terminal: source $VENV/bin/activate"
