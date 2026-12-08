# Teste da instância vLLM com o SDK da OpenAI: pip install openai
import os, time
from openai import OpenAI

URL = os.getenv("URL", "http://localhost:8000")
MODELO = os.getenv("MODELO", "qwen")
api = OpenAI(base_url=URL + "/v1",
             api_key=os.getenv("VLLM_API_KEY", "troque-esta-chave"))

print("Modelos:", [m.id for m in api.models.list().data])

t0, ttft, texto = time.time(), None, ""
stream = api.chat.completions.create(
    model=MODELO, temperature=0.2, max_tokens=300, stream=True,
    stream_options={"include_usage": True},
    messages=[{"role": "system", "content": "Responda em português, de forma objetiva."},
              {"role": "user", "content": "Explique em 3 frases o que é um servidor de inferência de LLM."}])
uso = None
for ch in stream:
    if ch.usage: uso = ch.usage
    if ch.choices and (d := ch.choices[0].delta.content):
        if ttft is None: ttft = time.time() - t0
        print(d, end="", flush=True); texto += d
total = time.time() - t0
print(f"\n\nTTFT: {ttft:.2f}s | total: {total:.2f}s")
if uso:
    print(f"tokens: entrada={uso.prompt_tokens} saída={uso.completion_tokens} "
          f"| {uso.completion_tokens / (total - ttft):.1f} tokens/s")
