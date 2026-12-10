"""Hỏi model về một ảnh trên máy, qua thư viện OpenAI chính thức.

Chạy:  uv run examples/vision.py duong/dan/anh.png "câu hỏi về ảnh"
"""

import base64
import mimetypes
import os
import sys

from openai import OpenAI

BASE_URL = os.environ.get("OPENAI_BASE_URL", "http://127.0.0.1:8080/v1")
MODEL = os.environ.get("MODEL", "mlx-community/Qwen3.5-4B-MLX-4bit")

if len(sys.argv) < 2:
    sys.exit(__doc__)

path = sys.argv[1]
question = " ".join(sys.argv[2:]) or "Mô tả ngắn gọn ảnh này."

mime = mimetypes.guess_type(path)[0] or "image/png"
with open(path, "rb") as f:
    data_url = f"data:{mime};base64,{base64.b64encode(f.read()).decode()}"

# Server local không kiểm tra API key (trừ khi bạn đặt MLX_VLM_SERVER_API_KEY).
client = OpenAI(base_url=BASE_URL, api_key=os.environ.get("OPENAI_API_KEY", "not-needed"))

response = client.chat.completions.create(
    model=MODEL,
    temperature=0.7,
    messages=[
        {
            "role": "user",
            "content": [
                {"type": "image_url", "image_url": {"url": data_url}},
                {"type": "text", "text": question},
            ],
        }
    ],
)
print(response.choices[0].message.content)
