# vLLM + Qwen2.5-Instruct no notebook (RTX 4060 Laptop, 8 GB)

Arquivos: `docker-compose.yml`, `.env` (perfis de modelo), `teste_chat.py`.

Passo a passo básico

```
    docker run --rm --gpus all ubuntu nvidia-smi        # GPU visível no Docker?
    docker compose up -d && docker compose logs -f vllm # espere "Application startup complete"
    curl -s localhost:8000/v1/models -H "Authorization: Bearer troque-esta-chave"
    python3 teste_chat.py
```


## Revisão

### 1. Teste de integração Docker + GPU Nvidia

```
docker run --rm --gpus all ubuntu nvidia-smi
```

Deve mostrar o seguinte resultado: 

```
Unable to find image 'ubuntu:latest' locally
latest: Pulling from library/ubuntu
061e132f6062: Pull complete 
07873f573b71: Pull complete 
9598104fee80: Download complete 
Digest: sha256:a8417def3fc37c2d8cf513fe69ef871d415a45a27847779fae461c5047710edd
Status: Downloaded newer image for ubuntu:latest
Tue Dec  8 14:23:11 2026       
+-----------------------------------------------------------------------------------------+
| NVIDIA-SMI 595.112.07             Driver Version: 595.112.07     CUDA Version: 13.2     |
+-----------------------------------------+------------------------+----------------------+
| GPU  Name                 Persistence-M | Bus-Id          Disp.A | Volatile Uncorr. ECC |
| Fan  Temp   Perf          Pwr:Usage/Cap |           Memory-Usage | GPU-Util  Compute M. |
|                                         |                        |               MIG M. |
|=========================================+========================+======================|
|   0  NVIDIA GeForce RTX 4060 ...    Off |   00000000:01:00.0 Off |                  N/A |
| N/A   43C    P8              2W /  115W |     128MiB /   8188MiB |      0%      Default |
|                                         |                        |                  N/A |
+-----------------------------------------+------------------------+----------------------+

+-----------------------------------------------------------------------------------------+
| Processes:                                                                              |
|  GPU   GI   CI              PID   Type   Process name                        GPU Memory |
|        ID   ID                                                               Usage      |
|=========================================================================================|
|  No running processes found                                                             |
+-----------------------------------------------------------------------------------------+
```

### 2. Instalar o Nvidia container toolkit

1. Execute o script para instalar o container Nvidia toolkit

```
chmod +x instalar-nvidia-container-toolkit.sh 
./instalar-nvidia-container-toolkit.sh 
```

Deve mostrar algo como:

==> Driver detectado
NVIDIA GeForce RTX 4060 Laptop GPU, 595.112.07, 8188 MiB

==> 1/5 Importando a chave GPG do repositório NVIDIA
[sudo] senha para armando: 

==> 2/5 Adicionando o repositório do NVIDIA Container Toolkit

==> 3/5 Instalando o nvidia-container-toolkit
```
Obter:1 file:/var/cudnn-local-repo-ubuntu2404-9.17.0  InRelease [1.572 B]
Obter:1 file:/var/cudnn-local-repo-ubuntu2404-9.17.0  InRelease [1.572 B]
Atingido:2 https://nvidia.github.io/libnvidia-container/stable/deb/amd64  InRelease
Atingido:3 https://download.docker.com/linux/ubuntu noble InRelease                                                                                 
Atingido:4 https://deb.nodesource.com/node_22.x nodistro InRelease                                                                                  
Atingido:5 https://persistent.oaistatic.com/codex-app-prod/linux/deb stable InRelease                                                               
Atingido:6 http://security.ubuntu.com/ubuntu noble-security InRelease                                                                               
Ignorar:7 https://downloads.claude.ai/claude-desktop/apt/stable stable InRelease                                                                    
Atingido:8 https://packages.microsoft.com/repos/code stable InRelease                                                      
Atingido:9 https://developer.download.nvidia.com/compute/cuda/repos/ubuntu2404/x86_64  InRelease                           
Atingido:10 https://downloads.claude.ai/claude-desktop/apt/stable stable Release              
Atingido:12 http://archive.ubuntu.com/ubuntu noble InRelease     
Obter:13 http://archive.ubuntu.com/ubuntu noble-updates InRelease [126 kB]
Atingido:14 http://archive.ubuntu.com/ubuntu noble-backports InRelease                                        
Obter:15 http://archive.ubuntu.com/ubuntu noble-updates/main amd64 Packages [1.549 kB]                                         
Atingido:16 https://download.sublimetext.com apt/stable/ InRelease                                                                  
Obter:17 http://archive.ubuntu.com/ubuntu noble-updates/universe amd64 Packages [1.757 kB]              
Atingido:18 https://us-central1-apt.pkg.dev/projects/antigravity-auto-updater-dev antigravity-debian InRelease                                      
Baixados 3.431 kB em 9s (374 kB/s)                                                                                                                  
Lendo listas de pacotes... Pronto
Construindo árvore de dependências... Pronto
Lendo informação de estado... Pronto        
275 pacotes podem ser atualizados. Execute 'apt list --upgradable' para vê-los.
Lendo listas de pacotes... Pronto
Construindo árvore de dependências... Pronto
Lendo informação de estado... Pronto        
Os pacotes adicionais a seguir serão instalados:
  libnvidia-container-tools libnvidia-container1 nvidia-container-toolkit-base
Os pacotes a seguir serão atualizados:
  libnvidia-container-tools libnvidia-container1 nvidia-container-toolkit nvidia-container-toolkit-base
4 pacotes atualizados, 0 pacotes novos instalados, 0 a serem removidos e 271 não atualizados.
É preciso baixar 8.797 kB de arquivos.
Depois desta operação, 4.069 kB adicionais de espaço em disco serão usados.
Obter:1 https://developer.download.nvidia.com/compute/cuda/repos/ubuntu2404/x86_64  nvidia-container-toolkit 1.20.2-1 [1.533 kB]
Obter:2 https://developer.download.nvidia.com/compute/cuda/repos/ubuntu2404/x86_64  nvidia-container-toolkit-base 1.20.2-1 [6.003 kB]
Obter:3 https://developer.download.nvidia.com/compute/cuda/repos/ubuntu2404/x86_64  libnvidia-container-tools 1.20.2-1 [22,1 kB]                    
Obter:4 https://developer.download.nvidia.com/compute/cuda/repos/ubuntu2404/x86_64  libnvidia-container1 1.20.2-1 [1.239 kB]                        
Baixados 8.797 kB em 9s (967 kB/s)                                                                                                                  
(Lendo banco de dados ... 255349 ficheiros e diretórios atualmente instalados.)
A preparar para desempacotar .../nvidia-container-toolkit_1.20.2-1_amd64.deb ...
A descompactar nvidia-container-toolkit (1.20.2-1) sobre (1.18.2-1) ...
A preparar para desempacotar .../nvidia-container-toolkit-base_1.20.2-1_amd64.deb ...
A descompactar nvidia-container-toolkit-base (1.20.2-1) sobre (1.18.2-1) ...
A preparar para desempacotar .../libnvidia-container-tools_1.20.2-1_amd64.deb ...
A descompactar libnvidia-container-tools (1.20.2-1) sobre (1.18.2-1) ...
A preparar para desempacotar .../libnvidia-container1_1.20.2-1_amd64.deb ...
A descompactar libnvidia-container1:amd64 (1.20.2-1) sobre (1.18.2-1) ...
Configurando nvidia-container-toolkit-base (1.20.2-1) ...
Instalando nova versão do arquivo de configuração /etc/nvidia-container-toolkit/nvidia-cdi-refresh.env ...
Removing obsolete conffile /etc/systemd/system/nvidia-cdi-refresh.service ...
Removing obsolete conffile /etc/systemd/system/nvidia-cdi-refresh.path ...
Configurando libnvidia-container1:amd64 (1.20.2-1) ...
Configurando libnvidia-container-tools (1.20.2-1) ...
Configurando nvidia-container-toolkit (1.20.2-1) ...
A processar 'triggers' para libc-bin (2.39-0ubuntu8.12) ...
```

==> 4/5 Configurando o runtime NVIDIA no Docker
```
INFO[0000] Loading config from /etc/docker/daemon.json  
INFO[0000] Wrote updated config to /etc/docker/daemon.json 
INFO[0000] It is recommended that docker daemon be restarted. 
```


==> 5/5 Reiniciando o Docker

==> Teste: GPU visível dentro de um contêiner
```
Tue Dec  8 14:26:59 2026       
+-----------------------------------------------------------------------------------------+
| NVIDIA-SMI 595.112.07             Driver Version: 595.112.07     CUDA Version: 13.2     |
+-----------------------------------------+------------------------+----------------------+
| GPU  Name                 Persistence-M | Bus-Id          Disp.A | Volatile Uncorr. ECC |
| Fan  Temp   Perf          Pwr:Usage/Cap |           Memory-Usage | GPU-Util  Compute M. |
|                                         |                        |               MIG M. |
|=========================================+========================+======================|
|   0  NVIDIA GeForce RTX 4060 ...    Off |   00000000:01:00.0 Off |                  N/A |
| N/A   42C    P8              2W /  115W |     128MiB /   8188MiB |      0%      Default |
|                                         |                        |                  N/A |
+-----------------------------------------+------------------------+----------------------+

+-----------------------------------------------------------------------------------------+
| Processes:                                                                              |
|  GPU   GI   CI              PID   Type   Process name                        GPU Memory |
|        ID   ID                                                               Usage      |
|=========================================================================================|
|  No running processes found                                                             |
+-----------------------------------------------------------------------------------------+
```
Pronto: o Docker já enxerga a GPU. Siga com 'docker compose up -d'.

### 3. Prepara a pasta do vLLM local

```
$ ./preparar-vllm-local.sh 
```

==> 1/3 Conferindo os arquivos em /home/armando/Projetos/Soberania/workshop/vllm/vllm-qwen-local
```
  ok  docker-compose.yml
  ok  .env
  ok  teste_chat.py
```


==> 2/3 Criando o cache de modelos ~/.cache/huggingface

==> 3/3 Configurando a chave da API (VLLM_API_KEY)
```
Chave gerada e gravada no .env (cópia anterior em .env.bak.*).

Deseja revisar o .env no nano agora? [s/N] N

Pasta pronta: /home/armando/Projetos/Soberania/workshop/vllm/vllm-qwen-local
Modelo configurado: Qwen/Qwen2.5-1.5B-Instruct
```

Próximos passos:
```
  cd /home/armando/Projetos/Soberania/workshop/vllm/vllm-qwen-local
  export VLLM_API_KEY=?
  docker compose up -d && docker compose logs -f vllm
```

### 4. Subir o vLLM. Na primeira vez, o Docker baixa a imagem (alguns GB) e o modelo.

1. Subir o container vllm 

```
docker compose up -d
docker compose logs -f vllm
```

Resultado 1 esperado

```
[+] up 40/40
 ✔ Image vllm/vllm-openai:latest   Pulled                                                                                                       339.4s
 ✔ Network vllm-qwen-local_default Created                                                                                                      0.0s
 ✔ Container vllm-qwen             Created                                                                                                      1.1s
```

Resultado 2 esperado (logs do container vllm)

A instância subiu sem erros. O log termina com `Application startup complete` e o healthcheck do compose já respondeu `GET /health 200 OK`. O servidor é o **vLLM 0.35.0** com o **Qwen2.5-1.5B-Instruct** em BF16, ouvindo em `http://0.0.0.0:8000`.

**Como a memória da GPU foi usada**

| Item | Valor no log |
|---|---|
| VRAM total / livre na partida | 7,62 GiB / 7,36 GiB |
| Limite pedido (`GPU_UTIL=0.85`) | 6,48 GiB |
| Pesos do modelo | 2,97 GiB (download de 2,88 GiB em 85 s) |
| Pico de ativações | 0,45 GiB |
| CUDA graphs | 0,09 GiB |
| **KV cache** | **2,73 GiB → 102.400 tokens** |
| Concorrência máxima a 8.192 tokens/requisição | 12,5 requisições |

O número de tokens confere com a Eq. (1) do paper. O Qwen2.5-1.5B tem 28 camadas, 2 cabeças KV e dimensão 128, o que dá 2·28·2·128·2 bytes ≈ 28 KiB por token. 2,73 GiB divididos por 28 KiB dão cerca de 102 mil tokens, exatamente o que o vLLM calculou. Esse é um bom dado medido para o paper, no lugar das estimativas da Tabela II.

**Avisos e o que fazer com cada um**

1. **`--model` vai ser removido em versão futura.** Na linha de comando do `vllm serve`, o modelo agora deve ser argumento posicional. Já atualizei o **docker-compose.yml** e o zip; recrie o contêiner com `docker compose up -d --force-recreate`. Hoje funciona dos dois jeitos.
2. **Requisições sem autenticação ao HF Hub.** Só afeta o limite de taxa e a velocidade de download. Os modelos Qwen são públicos, então o `HF_TOKEN` no `.env` é opcional.
3. **O `generation_config.json` do modelo sobrescreve os padrões do vLLM.** Quando o cliente não envia os parâmetros, valem os do modelo: `temperature=0.7`, `top_p=0.8`, `top_k=20` e `repetition_penalty=1.1`. O `teste_chat.py` e o chatbot do paper já enviam `temperature`, mas `top_k` e `repetition_penalty` continuam vindo do modelo. Para resultados reproduzíveis no paper, há duas saídas: enviar todos os parâmetros na requisição ou subir o servidor com `--generation-config vllm`.
4. **`Not enough SMs to use max_autotune_gemm mode`.** É um aviso inofensivo: a GPU de notebook tem menos multiprocessadores do que esse modo de otimização exige.
5. **`Using Transformers modeling backend`.** O vLLM carregou o Qwen2 pelo backend do Transformers. Está funcionando com FlashAttention 2 e CUDA graphs. Não sei dizer se nesta versão esse é o caminho padrão ou um recuo da implementação nativa. Se o desempenho parecer baixo, vale comparar com `--model-impl vllm` em `EXTRA_ARGS`.

As mensagens sobre NUMA, `Reducing Torch threads from 24 to 1` e o checkpoint em EXT4 são informativas e não pedem ação.

**Rotas disponíveis**

Além das rotas OpenAI esperadas (`/v1/chat/completions`, `/v1/completions`, `/v1/models`), aparecem:
- `/v1/responses`, da API Responses;
- `/v1/messages`, compatível com a API da Anthropic;
- `/metrics`, para o Prometheus;
- `/tokenize`, `/health` e `/version`.

O log também lista `/v1/systemone` e `/v1/decisions`, que não reconheço. Não precisamos delas aqui.

**Próximos passos**

```bash
python3 teste_chat.py                                  # TTFT e tokens/s
curl -s localhost:8000/metrics | grep -E "time_to_first_token|kv_cache_usage|gpu_cache_usage|num_requests"
```

Com o perfil A sobram cerca de 0,9 GiB de VRAM. Se quiser mais KV cache, suba `GPU_UTIL` para 0,90. O próprio log sugere `--kv-cache-memory=3909037056` para usar a GPU inteira, mas deixe alguma folga, porque o Xorg e o gnome-remote-desktop também usam a GPU.

Para o perfil B (7B-AWQ), a conta fica apertada. Com 0,92 de 7,62 GiB, sobram cerca de 7 GiB; tirando ~5,5 GiB de pesos e ~0,5 GiB de ativações, resta perto de 1 GiB para KV. A 56 KiB por token, isso dá uns 18 mil tokens, o suficiente para `MAX_MODEL_LEN=4096` com 4 requisições simultâneas. Ao trocar o perfil, procure no log a linha `GPU KV cache size` para confirmar o valor real.

### 5. Testar ambiente do vLLM

O script está no arquivo **testar-api-vllm.sh**. Coloque-o na mesma pasta do `.env` e rode:

```bash
chmod +x testar-api-vllm.sh
./testar-api-vllm.sh                                 # pergunta padrão: "Olá! Quem é você?"
./testar-api-vllm.sh "Explique o que é RAG em 2 frases."
```

O script lê do `.env` a `VLLM_API_KEY` e o `SERVED_NAME`, que é o nome do modelo (`qwen`). Ele só lê essas duas variáveis, sem executar o arquivo, então você não precisa mais fazer o `export`. Depois executa três testes:

1. **`GET /health`**: confirma que o servidor está no ar.
2. **`GET /v1/models`**: lista os modelos, com o JSON formatado.
3. **`POST /v1/chat/completions`**: envia a pergunta e mostra a resposta, os tokens de entrada e saída, o tempo total e os tokens por segundo.

O JSON da requisição é montado em Python. Assim, perguntas com aspas e acentos não quebram o `curl`.

Se algo falhar, a mensagem indica a causa:
- **HTTP 000**: o servidor não está no ar. Veja `docker compose logs -f vllm`.
- **HTTP 401**: a chave do `.env` é diferente da que o contêiner usa. Isso acontece quando o `.env` foi alterado depois do `docker compose up`. Recrie o contêiner com `docker compose up -d --force-recreate`.

Para testar outro host, defina a variável `URL`, por exemplo `URL=http://192.168.0.10:8000 ./testar-api-vllm.sh`.

Testei os três caminhos contra um servidor simulado: sucesso, chave errada e servidor fora do ar. Nesse teste corrigi uma linha que daria erro de sintaxe no Python 3.10 do Ubuntu 22.04. O tempo medido é o total da requisição. Para ver o tempo até o primeiro token em streaming, use o `teste_chat.py`.

Resultado esperado:

==> Servidor: http://localhost:8000 | modelo: qwen | chave: sk-local-374…

==> 1/3 Saúde do servidor (GET /health)
HTTP 200 — servidor no ar

==> 2/3 Modelos disponíveis (GET /v1/models)
```json
{
    "object": "list",
    "data": [
        {
            "id": "qwen",
            "object": "model",
            "created": 1796741644,
            "owned_by": "vllm",
            "root": "Qwen/Qwen2.5-1.5B-Instruct",
            "parent": null,
            "max_model_len": 8192,
            "permission": [
                {
                    "id": "modelperm-a229f548c4f97b6e",
                    "object": "model_permission",
                    "created": 1796741644,
                    "allow_create_engine": false,
                    "allow_sampling": true,
                    "allow_logprobs": true,
                    "allow_search_indices": false,
                    "allow_view": true,
                    "allow_fine_tuning": false,
                    "organization": "*",
                    "group": null,
                    "is_blocking": false
                }
            ]
        }
    ]
}
```

==> 3/3 Chat (POST /v1/chat/completions)
Pergunta: Olá! Quem é você?

Resposta:
```
Olá! Eu sou um assistente de inteligência artificial criado pela Alibaba Cloud. Meu objetivo principal é ajudar e responder às suas perguntas de forma eficaz. Como posso te auxiliar hoje?

Tokens: entrada=37 saída=46 | tempo total: 0.64s | 72.4 tokens/s

Teste concluído com sucesso.
```


### 6. Testa usando o SDK da OpenAI

Rode:

```bash
chmod +x testar-sdk-openai.sh
./testar-sdk-openai.sh
```

O script faz quatro etapas:

1. **Ambiente virtual:** cria o `.venv` na pasta, ou reaproveita se já existir. No Ubuntu, se faltar o pacote `python3.X-venv`, ele o instala via `apt` e tenta de novo.
2. **SDK da OpenAI:** instala o pacote `openai` só se ainda não estiver instalado.
3. **Servidor:** confere o `/health` antes do teste.
4. **Teste:** roda o `teste_chat.py` com a chave e o nome do modelo lidos do `.env`, sem precisar de `export`. Mostra a resposta em streaming, o TTFT e os tokens por segundo.

A única mudança no `teste_chat.py` é que ele agora lê a URL e o nome do modelo de variáveis de ambiente. Antes, os dois estavam fixos no código. Assim, ele continua funcionando se você mudar o `SERVED_NAME` no `.env`.

O script usa o Python do `.venv` diretamente. Por isso, nada muda no seu terminal depois da execução. Se quiser usar o ambiente manualmente, rode `source .venv/bin/activate`, comando que o script mostra no final.

O fluxo completo aqui contra um servidor simulado com streaming no formato do vLLM: o ambiente foi criado, o pacote `openai` foi instalado, e a resposta, o TTFT e os tokens por segundo saíram corretos.

Resultado esperado:

==> 1/4 Ambiente virtual (/home/armando/Projetos/Soberania/workshop/vllm/vllm-qwen-local/.venv)
```
Ambiente criado.
```


==> 2/4 SDK da OpenAI
```
openai 3.66.0 instalado.
```

==> 3/4 Servidor em http://localhost:8000
```
No ar | modelo: qwen | chave: sk-local-374…
```

==> 4/4 Executando teste_chat.py (streaming, TTFT e tokens/s)
```
Modelos: ['qwen']
Um servidor de inferência de modelos linguísticos (LLM) é uma plataforma ou sistema que permite a execução e análise de grandes conjuntos de dados textuais usando inteligência artificial. Aqui estão três frases para descrever esses servidores:
```

1. **Baseada em Processamento de Linguagem Natural**: Os servidores de inferência de LLM são projetados para processar texto com alta eficiência, utilizando técnicas de aprendizado de máquina e linguística avançadas.

2. **Capazes de Análise Profunda**: Esses sistemas podem analisar largas quantidades de texto, identificando padrões, tendências e contextos complexos, permitindo insights valiosos sobre temas específicos.

3. **Suporta Escalabilidade**: O objetivo desses servidores é fornecer recursos robustos e escaláveis para análises de grande escala, atendendo às necessidades crescentes de processamento de dados em tempo real e no ambiente virtual.

```
TTFT: 0.05s | total: 2.84s
tokens: entrada=45 saída=212 | 76.1 tokens/s

Teste com o SDK concluído.
Para usar o ambiente no terminal: source /home/armando/Projetos/Soberania/workshop/vllm/vllm-qwen-local/.venv/bin/activate
```

### 7. Monitorar o ambiente vLLM 

O script está no **monitorar-vllm.sh**. Em vez de rodar os dois comandos separados, ele junta GPU e métricas do vLLM num painel único que se atualiza no terminal. Copie-o para a pasta do `.env` e rode:

```bash
chmod +x monitorar-vllm.sh
./monitorar-vllm.sh             # atualiza a cada 2 s (Ctrl+C sai)
./monitorar-vllm.sh 5           # a cada 5 s
./monitorar-vllm.sh --uma-vez   # uma leitura só, boa para registrar em relatório
./monitorar-vllm.sh --bruto     # todas as linhas vllm:* do /metrics, sem os buckets
```

O painel fica assim:

```
GPU
  Placa:                 NVIDIA GeForce RTX 4060 Laptop GPU (P0)
  Uso da GPU:            ███████████···················  37%
  VRAM:                  ██████████████████████████···· 85.2% (6980 / 8188 MiB)
  Temperatura:           52 °C   Potência: 34.20 W / 115.00 W

vLLM
  Requisições:           2 em execução | 1 na fila
  KV cache em uso:       █████████████················· 42.0%
  Total desde a partida: 12 concluídas | tokens: 1000 entrada, 5000 saída
  Latência média:        TTFT 0.100 s | TPOT 0.012 s | ponta a ponta 3.333 s
  Últimos 2s:            437.3 tokens/s saída | 97.2 tokens/s entrada | 0.49 req/s | TTFT 0.300 s
```

Esses números vêm de um teste simulado; os seus serão outros.

- **GPU:** os dados vêm do `nvidia-smi --query-gpu`: uso, VRAM, temperatura, potência e estado de energia.
- **Cores:** as barras ficam verdes abaixo de 70%, amarelas até 90% e vermelhas acima disso. Na temperatura, o amarelo começa em 75 °C e o vermelho em 85 °C. A fila fica amarela quando há requisições esperando.
- **Médias e taxas:** a linha "Latência média" é acumulada desde que o servidor subiu. A linha "Últimos Ns" mostra tokens por segundo, requisições por segundo e o TTFT do intervalo, calculados pela diferença entre duas leituras.
- **Nomes de métricas:** o vLLM renomeia algumas métricas entre versões, como `gpu_cache_usage_perc` → `kv_cache_usage_perc` e `time_per_output_token` → `inter_token_latency`. O script aceita os dois nomes.

Para ver os números mudarem, deixe o monitor rodando num terminal e gere carga em outro com `./testar-api-vllm.sh` ou `./testar-sdk-openai.sh`. Em repouso, as taxas ficam em zero.

Testei o script aqui com um `nvidia-smi` e um `/metrics` simulados, no formato do vLLM. Nesse teste corrigi duas coisas:
- **Números com vírgula:** o script agora fixa o locale `C.UTF-8`. Num Ubuntu em pt_BR, o `printf` esperava vírgula decimal e falharia ao ler os números do `/metrics`, que vêm com ponto.
- **Alinhamento:** rótulos com acento, como "Requisições" e "Latência", ficavam desalinhados e agora saem certos.
