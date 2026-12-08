#!/usr/bin/env bash
# Testa a instância vLLM pela API compatível com OpenAI, lendo a chave e o
# nome do modelo do .env da pasta onde o script está.
# Uso: ./testar-api-vllm.sh ["sua pergunta"]
#      URL=http://outro-host:8000 ./testar-api-vllm.sh
set -euo pipefail

PASTA="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ENV_FILE="$PASTA/.env"
URL="${URL:-http://localhost:8000}"
PERGUNTA="${1:-Olá! Quem é você?}"

info() { echo -e "\n\033[1;34m==> $*\033[0m"; }
ok()   { echo -e "\033[1;32m$*\033[0m"; }
erro() { echo -e "\033[1;31mERRO: $*\033[0m" >&2; exit 1; }

[ -f "$ENV_FILE" ] || erro ".env não encontrado em $PASTA. Coloque o script na pasta do vllm-local."
command -v curl >/dev/null    || erro "curl não instalado (sudo apt install -y curl)."
command -v python3 >/dev/null || erro "python3 não instalado."

# Lê só as variáveis necessárias (sem executar o .env)
ler_env() { grep -E "^$1=" "$ENV_FILE" | tail -1 | cut -d= -f2- | tr -d '"'"'"; }
VLLM_API_KEY="$(ler_env VLLM_API_KEY)"
MODELO="$(ler_env SERVED_NAME)"; MODELO="${MODELO:-qwen}"
[ -n "$VLLM_API_KEY" ] || erro "VLLM_API_KEY vazia no .env."
export VLLM_API_KEY

formatar() { python3 -m json.tool --no-ensure-ascii 2>/dev/null || cat; }

info "Servidor: $URL | modelo: $MODELO | chave: ${VLLM_API_KEY:0:12}…"

info "1/3 Saúde do servidor (GET /health)"
CODIGO="$(curl -s -o /dev/null -w '%{http_code}' "$URL/health" || true)"
[ "$CODIGO" = "200" ] || erro "servidor não respondeu (HTTP $CODIGO). Veja: docker compose logs -f vllm"
ok "HTTP 200 — servidor no ar"

info "2/3 Modelos disponíveis (GET /v1/models)"
RESP="$(curl -s -w '\n%{http_code}' "$URL/v1/models" -H "Authorization: Bearer $VLLM_API_KEY")"
CODIGO="${RESP##*$'\n'}"; CORPO="${RESP%$'\n'*}"
[ "$CODIGO" = "401" ] && erro "chave recusada (HTTP 401). A VLLM_API_KEY do .env é a mesma do contêiner? Recrie com: docker compose up -d --force-recreate"
[ "$CODIGO" = "200" ] || erro "HTTP $CODIGO: $CORPO"
echo "$CORPO" | formatar

info "3/3 Chat (POST /v1/chat/completions)"
echo "Pergunta: $PERGUNTA"
PAYLOAD="$(MODELO="$MODELO" PERGUNTA="$PERGUNTA" python3 -c '
import json, os
print(json.dumps({"model": os.environ["MODELO"], "temperature": 0.2, "max_tokens": 300,
                  "messages": [{"role": "user", "content": os.environ["PERGUNTA"]}]}))')"
INICIO=$(date +%s.%N)
RESP="$(curl -s -w '\n%{http_code}' "$URL/v1/chat/completions" \
  -H "Authorization: Bearer $VLLM_API_KEY" -H "Content-Type: application/json" -d "$PAYLOAD")"
FIM=$(date +%s.%N)
CODIGO="${RESP##*$'\n'}"; CORPO="${RESP%$'\n'*}"
[ "$CODIGO" = "200" ] || erro "HTTP $CODIGO: $CORPO"

echo "$CORPO" | INICIO="$INICIO" FIM="$FIM" python3 -c '
import json, os, sys
r = json.load(sys.stdin); u = r.get("usage") or {}
dur = float(os.environ["FIM"]) - float(os.environ["INICIO"])
print("\nResposta:\n" + r["choices"][0]["message"]["content"].strip())
pt, ct = u.get("prompt_tokens"), u.get("completion_tokens") or 0
linha = "\nTokens: entrada=%s saída=%s" % (pt, ct)
if dur > 0: linha += " | tempo total: %.2fs | %.1f tokens/s" % (dur, ct / dur)
print(linha)'

echo; ok "Teste concluído com sucesso."
