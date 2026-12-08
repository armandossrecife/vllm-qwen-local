## Resumo: vLLM em contêiner no notebook (RTX 4060 Laptop, 8 GB)

### 1. Ponto de partida

O notebook tem uma RTX 4060 Laptop com 8 GB de VRAM, driver 595 com CUDA 13.2, 32 threads, 31 GB de RAM e Docker 29.2.1. O que limita é a VRAM. O Qwen2.5-7B em BF16 precisa de cerca de 15 GB e não cabe, então a configuração ganhou dois perfis:
- **Perfil A (padrão):** `Qwen/Qwen2.5-1.5B-Instruct` em BF16, com contexto de 8.192 tokens.
- **Perfil B:** `Qwen/Qwen2.5-7B-Instruct-AWQ`, quantizado em 4 bits, com contexto de 4.096 tokens e `--enforce-eager`.

### 2. GPU no Docker — `instalar-nvidia-container-toolkit.sh`
O script instala o NVIDIA Container Toolkit (repositório, chave GPG e pacote), configura o runtime NVIDIA no Docker e reinicia o serviço. Termina com `docker run --gpus all ubuntu nvidia-smi` para provar que o contêiner enxerga a GPU.

### 3. O contêiner — `vllm-qwen-local.zip`
- **`docker-compose.yml`:** usa a imagem `vllm/vllm-openai` na porta 8000, com `ipc: host`. Reserva a GPU, guarda os pesos em `~/.cache/huggingface` para não baixar de novo e tem healthcheck em `/health`. O modelo é passado como argumento posicional, como o `vllm serve` pede.
- **`.env`:** guarda o modelo, o nome lógico (`qwen`), o contexto, a fração da GPU, o limite de requisições simultâneas e a chave da API.
- **`preparar-vllm-local.sh`:** roda dentro da pasta descompactada. Confere os arquivos, cria o cache, gera uma chave aleatória no `.env` (com backup e `chmod 600`) e mostra os próximos passos.

### 4. Primeira execução (log analisado)
O servidor subiu sem erros: vLLM 0.35.0, `Application startup complete` e `/health 200`.

| Medida | Valor |
|---|---|
| Pesos carregados | 2,97 GiB |
| KV cache | 2,73 GiB → **102.400 tokens** |
| Concorrência máxima (8.192 tokens) | 12,5 requisições |

O número de tokens confere com a fórmula do paper: cerca de 28 KiB por token. Dos avisos do log, saíram três ajustes:
- **`--model`:** a opção vai sair em versões futuras, então o compose passou a usar o modelo como argumento posicional.
- **`HF_TOKEN`:** é opcional, porque os modelos Qwen são públicos.
- **Parâmetros de amostragem:** o `generation_config.json` do modelo impõe `temperature=0.7`, `top_p=0.8`, `top_k=20` e `repetition_penalty=1.1` quando o cliente não envia esses valores. Para resultados reproduzíveis, envie os parâmetros na requisição ou suba o servidor com `--generation-config vllm`.

### 5. Testes
| Script | O que faz |
|---|---|
| `testar-api-vllm.sh` | Lê chave e modelo do `.env`, testa `/health`, `/v1/models` e `/v1/chat/completions` com `curl` e mostra resposta, tokens e tokens por segundo. Aponta a causa de falhas como HTTP 000 (servidor fora do ar) e 401 (chave diferente). |
| `testar-sdk-openai.sh` + `teste_chat.py` | Cria o `.venv`, instala o SDK oficial da OpenAI e faz um chat em streaming, medindo TTFT e tokens por segundo. A URL e o modelo vêm do `.env`. |

### 6. Monitoramento — `monitorar-vllm.sh`
É um painel de terminal com atualização periódica que junta dois lados:
- **GPU**, via `nvidia-smi`: uso, VRAM, temperatura e potência.
- **vLLM**, via `/metrics`: requisições em execução e na fila, KV cache, tokens, TTFT, TPOT e latência ponta a ponta. Mostra a média acumulada e as taxas do último intervalo.

Tem os modos `--uma-vez` e `--bruto`, alerta por cores e aceita os nomes antigos e novos das métricas.

### Sequência de uso
```bash
./instalar-nvidia-container-toolkit.sh   # uma vez
./preparar-vllm-local.sh                 # dentro da pasta vllm-qwen-local
docker compose up -d && docker compose logs -f vllm
./testar-api-vllm.sh
./testar-sdk-openai.sh
./monitorar-vllm.sh                      # em outro terminal, durante os testes
```

### Pendências
- Rodar o perfil B (7B-AWQ) e ler no log a linha `GPU KV cache size`.
- Fixar a versão da imagem, trocando `VLLM_TAG=latest` por `v0.35.0`, a versão que apareceu no log.
- Usar os números medidos (KV cache, TTFT, tokens por segundo) na Tabela II e na seção de avaliação do shortpaper.