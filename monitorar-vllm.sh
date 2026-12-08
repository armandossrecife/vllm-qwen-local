#!/usr/bin/env bash
# Painel de terminal: GPU (nvidia-smi) + métricas do vLLM (/metrics).
# Uso: ./monitorar-vllm.sh            # atualiza a cada 2 s (Ctrl+C para sair)
#      ./monitorar-vllm.sh 5          # atualiza a cada 5 s
#      ./monitorar-vllm.sh --uma-vez  # uma leitura só (bom para relatórios)
#      ./monitorar-vllm.sh --bruto    # despeja as linhas vllm:* do /metrics
#      URL=http://outro-host:8000 ./monitorar-vllm.sh
set -uo pipefail
export LC_ALL=C.UTF-8   # ponto decimal e contagem correta de acentos

PASTA="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
URL="${URL:-http://localhost:8000}"
INTERVALO=2; UMA_VEZ=0; BRUTO=0
case "${1:-}" in
  --uma-vez) UMA_VEZ=1 ;;
  --bruto)   BRUTO=1 ;;
  ''|*[!0-9]*) ;;
  *) INTERVALO="$1" ;;
esac

# Chave do .env (o /metrics normalmente não exige, mas não atrapalha)
CHAVE=""
[ -f "$PASTA/.env" ] && CHAVE="$(grep -E '^VLLM_API_KEY=' "$PASTA/.env" | tail -1 | cut -d= -f2- | tr -d '"'"'")"

if [ "$BRUTO" = 1 ]; then
  curl -s --max-time 3 -H "Authorization: Bearer $CHAVE" "$URL/metrics" | grep -E '^vllm:' | grep -vE '_bucket\{' ; exit 0
fi
command -v nvidia-smi >/dev/null || { echo "nvidia-smi não encontrado."; exit 1; }
command -v curl >/dev/null || { echo "curl não encontrado."; exit 1; }

B=$'\033[1m'; AZ=$'\033[1;34m'; VD=$'\033[1;32m'; AM=$'\033[1;33m'; VM=$'\033[1;31m'; N=$'\033[0m'

buscar_metricas() { curl -s --max-time 3 -H "Authorization: Bearer $CHAVE" "$URL/metrics"; }


# Soma todas as séries de uma métrica (ignora rótulos). Aceita nomes alternativos.
m() {
  local nome
  for nome in "$@"; do
    awk -v n="$nome" '
      $1 == n || index($1, n "{") == 1 { s += $NF; achou = 1 }
      END { if (achou) printf "%.6f", s }' <<<"$METRICAS" | grep . && return
  done
  echo ""
}
rot() { local t="$1"; printf "  %s%*s" "$t" $((23 - ${#t})) ""; }
calc() { awk "BEGIN { printf \"$1\", $2 }"; }
cor_pct() { # cor por faixa: <70 verde, <90 amarelo, senão vermelho
  awk -v v="$1" -v a="$VD" -v b="$AM" -v c="$VM" 'BEGIN{ if (v<70) print a; else if (v<90) print b; else print c }'; }
barra() { # barra de 30 caracteres
  awk -v v="$1" 'BEGIN{ n=int(v*30/100+0.5); if(n>30)n=30; s=""; for(i=0;i<30;i++) s=s (i<n?"█":"·"); print s }'; }

ANT_T=""; ANT_GEN=""; ANT_PROMPT=""; ANT_TTFT_S=""; ANT_TTFT_C=""; ANT_OK=""

while :; do
  AGORA=$(date +%s.%N)
  GPU="$(nvidia-smi --query-gpu=name,utilization.gpu,memory.used,memory.total,temperature.gpu,power.draw,power.limit,pstate \
          --format=csv,noheader,nounits 2>/dev/null | head -1)"
  METRICAS="$(buscar_metricas || true)"

  [ "$UMA_VEZ" = 0 ] && { clear 2>/dev/null || printf "\033[H\033[2J"; }
  echo "${B}Monitor vLLM — $(date '+%d/%m/%Y %H:%M:%S')${N}   (servidor: $URL, atualização: ${INTERVALO}s, Ctrl+C sai)"

  # ---------------- GPU ----------------
  echo -e "\n${AZ}GPU${N}"
  if [ -n "$GPU" ]; then
    IFS=',' read -r NOME UTIL MUSO MTOT TEMP POT PLIM PST <<<"$GPU"
    UTIL=${UTIL// /}; MUSO=${MUSO// /}; MTOT=${MTOT// /}; TEMP=${TEMP// /}
    MPCT=$(calc "%.1f" "$MUSO*100/$MTOT")
    rot "Placa:"; printf "%s\n" "${NOME# } (${PST# })"
    rot "Uso da GPU:"; printf "%s%s %3s%%%s\n" "$(cor_pct "$UTIL")" "$(barra "$UTIL")" "$UTIL" "$N"
    rot "VRAM:"; printf "%s%s %s%% (%s / %s MiB)%s\n" "$(cor_pct "$MPCT")" "$(barra "$MPCT")" "$MPCT" "$MUSO" "$MTOT" "$N"
    TCOR=$VD; [ "${TEMP:-0}" -ge 75 ] && TCOR=$AM; [ "${TEMP:-0}" -ge 85 ] && TCOR=$VM
    rot "Temperatura:"; printf "%s%s °C%s   Potência: %s W / %s W\n" "$TCOR" "$TEMP" "$N" "${POT# }" "${PLIM# }"
  else
    echo "  ${VM}nvidia-smi não respondeu${N}"
  fi

  # ---------------- vLLM ----------------
  echo -e "\n${AZ}vLLM${N}"
  if [ -z "$METRICAS" ]; then
    echo "  ${VM}/metrics indisponível em $URL — o contêiner está no ar? (docker compose ps)${N}"
  else
    RUN=$(m vllm:num_requests_running); WAIT=$(m vllm:num_requests_waiting)
    KV=$(m vllm:kv_cache_usage_perc vllm:gpu_cache_usage_perc)
    GEN=$(m vllm:generation_tokens_total); PROMPT=$(m vllm:prompt_tokens_total)
    TTFT_S=$(m vllm:time_to_first_token_seconds_sum); TTFT_C=$(m vllm:time_to_first_token_seconds_count)
    TPOT_S=$(m vllm:inter_token_latency_seconds_sum vllm:time_per_output_token_seconds_sum)
    TPOT_C=$(m vllm:inter_token_latency_seconds_count vllm:time_per_output_token_seconds_count)
    E2E_S=$(m vllm:e2e_request_latency_seconds_sum); E2E_C=$(m vllm:e2e_request_latency_seconds_count)
    OK=$(m vllm:request_success_total)

    WCOR=$VD; awk -v w="${WAIT:-0}" 'BEGIN{exit !(w>0)}' && WCOR=$AM
    rot "Requisições:"; printf "%.0f em execução | %s%.0f na fila%s\n" "${RUN:-0}" "$WCOR" "${WAIT:-0}" "$N"
    if [ -n "$KV" ]; then
      KVP=$(calc "%.1f" "$KV*100")
      rot "KV cache em uso:"; printf "%s%s %s%%%s\n" "$(cor_pct "$KVP")" "$(barra "$KVP")" "$KVP" "$N"
    fi
    rot "Total desde a partida:"; printf "%.0f concluídas | tokens: %.0f entrada, %.0f saída\n" "${OK:-0}" "${PROMPT:-0}" "${GEN:-0}"

    media() { [ -n "$1" ] && [ -n "$2" ] && awk -v s="$1" -v c="$2" 'BEGIN{ if (c>0) printf "%.3f s", s/c; else printf "—" }' || printf "—"; }
    rot "Latência média:"; printf "TTFT %s | TPOT %s | ponta a ponta %s\n" \
      "$(media "$TTFT_S" "$TTFT_C")" "$(media "$TPOT_S" "$TPOT_C")" "$(media "$E2E_S" "$E2E_C")"

    if [ -n "$ANT_T" ]; then
      DT=$(calc "%.3f" "$AGORA-$ANT_T")
      TPS=$(calc "%.1f" "(${GEN:-0}-${ANT_GEN:-0})/$DT")
      PPS=$(calc "%.1f" "(${PROMPT:-0}-${ANT_PROMPT:-0})/$DT")
      RPS=$(calc "%.2f" "(${OK:-0}-${ANT_OK:-0})/$DT")
      TTFT_I=$(awk -v s1="${TTFT_S:-0}" -v s0="${ANT_TTFT_S:-0}" -v c1="${TTFT_C:-0}" -v c0="${ANT_TTFT_C:-0}" \
               'BEGIN{ d=c1-c0; if (d>0) printf "%.3f s", (s1-s0)/d; else printf "—" }')
      rot "Últimos ${INTERVALO}s:"; printf "%s tokens/s saída | %s tokens/s entrada | %s req/s | TTFT %s\n" \
        "$TPS" "$PPS" "$RPS" "$TTFT_I"
    else
      rot "Últimos ${INTERVALO}s:"; printf "%s\n" "(aguardando a 2ª leitura)"
    fi
    ANT_T=$AGORA; ANT_GEN=$GEN; ANT_PROMPT=$PROMPT; ANT_TTFT_S=$TTFT_S; ANT_TTFT_C=$TTFT_C; ANT_OK=$OK
  fi

  [ "$UMA_VEZ" = 1 ] && break
  echo -e "\n${B}Dica:${N} gere carga em outro terminal com ./testar-api-vllm.sh ou ./testar-sdk-openai.sh"
  sleep "$INTERVALO"
done
