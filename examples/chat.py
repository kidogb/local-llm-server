"""Gọi server local bằng thư viện OpenAI chính thức, có streaming.

Chạy:  uv run examples/chat.py "câu hỏi của bạn"
"""

import os
import sys

from openai import OpenAI

BASE_URL = os.environ.get("OPENAI_BASE_URL", "http://127.0.0.1:8080/v1")
MODEL = os.environ.get("MODEL", "mlx-community/Qwen3.5-4B-MLX-4bit")

# Server local không kiểm tra API key (trừ khi bạn đặt MLX_VLM_SERVER_API_KEY).
client = OpenAI(base_url=BASE_URL, api_key=os.environ.get("OPENAI_API_KEY", "not-needed"))

prompt = " ".join(sys.argv[1:]) or "Giới thiệu ngắn gọn về bạn trong hai câu."

stream = client.chat.completions.create(
    model=MODEL,
    messages=[{"role": "user", "content": prompt}],
    stream=True,
    # Server không có sampling mặc định (temperature=0 nếu không ghi), nên ghi rõ ở đây.
    temperature=0.7,
    top_p=0.8,
    # Bật suy luận cho riêng request này:
    # extra_body={"enable_thinking": True},
)

for chunk in stream:
    if not chunk.choices:
        continue
    text = chunk.choices[0].delta.content
    if text:
        print(text, end="", flush=True)
print()
