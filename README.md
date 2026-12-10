# local-llm-server

Server LLM chạy trên máy Mac (Apple Silicon), nói giao thức OpenAI, nhận cả văn bản lẫn ảnh. Dùng [mlx-vlm](https://github.com/Blaizzy/mlx-vlm).
Model mặc định: [`mlx-community/Qwen3.5-4B-MLX-4bit`](https://huggingface.co/mlx-community/Qwen3.5-4B-MLX-4bit) (khoảng 3 GB trên đĩa, khoảng 3.2 GB RAM khi chạy).

## Yêu cầu

- Mac chip Apple Silicon (M1 trở lên)
- [uv](https://docs.astral.sh/uv/)

## Chạy

```bash
uv sync
./serve.sh
```

Lần đầu chạy, model được tải về `~/.cache/huggingface/hub`. Server lắng nghe ở `http://127.0.0.1:8080/v1`.
Kiểm tra model đã nạp xong chưa: `curl http://127.0.0.1:8080/health` (trường `model_ready`).

## Chạy trên máy không vào được Hugging Face

Dùng gói offline `local-llm-server-offline.zip`, gồm code này và model đặt sẵn trong `models/hub`:

```bash
cd ~/Downloads
unzip local-llm-server-offline.zip
cd local-llm-server
./install.sh
./serve.sh
```

Khi có thư mục `models/hub`, `serve.sh` đặt `HF_HUB_CACHE=models/hub` và `HF_HUB_OFFLINE=1`, nên server không gọi Hugging Face. Tên model trong request vẫn là `mlx-community/Qwen3.5-4B-MLX-4bit`.

`install.sh` vẫn cần mạng tới PyPI để cài thư viện Python, và tới GitHub nếu máy chưa có Python 3.13 (uv tự tải).

Tạo lại gói trên máy có mạng (model phải có sẵn trong `~/.cache/huggingface/hub`): xem `scripts/build-offline.sh`.

## Gọi thử

Trường `model` là bắt buộc trong mọi request.

```bash
curl http://127.0.0.1:8080/v1/chat/completions \
  -H 'Content-Type: application/json' \
  -d '{"model":"mlx-community/Qwen3.5-4B-MLX-4bit","temperature":0.7,"messages":[{"role":"user","content":"Xin chào!"}]}'
```

Bằng thư viện OpenAI, có streaming:

```bash
uv run examples/chat.py "Thủ đô của Việt Nam là gì?"
```

Hỏi về một ảnh:

```bash
uv run examples/vision.py examples/sample.png "Trong ảnh có gì?"
```

Ảnh gửi theo đúng định dạng OpenAI: một phần `image_url` trong `content`, giá trị là URL hoặc `data:image/png;base64,...`.

```json
{
  "model": "mlx-community/Qwen3.5-4B-MLX-4bit",
  "messages": [{
    "role": "user",
    "content": [
      {"type": "image_url", "image_url": {"url": "data:image/png;base64,..."}},
      {"type": "text", "text": "Trong ảnh có gì?"}
    ]
  }]
}
```

Với bất kỳ công cụ nào hỗ trợ OpenAI, đặt:

| Thiết lập | Giá trị |
| --- | --- |
| Base URL | `http://127.0.0.1:8080/v1` |
| API key | chuỗi bất kỳ (server không kiểm tra, trừ khi đặt `MLX_VLM_SERVER_API_KEY`) |
| Model | `mlx-community/Qwen3.5-4B-MLX-4bit` |

Các endpoint chính: `/v1/chat/completions`, `/v1/responses`, `/v1/models`, `/health`. Không có endpoint cũ `/v1/completions`.

## Cấu hình

Đặt biến môi trường trước lệnh `./serve.sh`:

| Biến | Mặc định | Ý nghĩa |
| --- | --- | --- |
| `MODEL` | `mlx-community/Qwen3.5-4B-MLX-4bit` | Repo Hugging Face hoặc đường dẫn local tới model MLX |
| `HOST` | `127.0.0.1` | `0.0.0.0` để máy khác trong LAN gọi được |
| `PORT` | `8080` | Cổng HTTP |
| `MAX_TOKENS` | `4096` | Số token sinh tối đa khi request không ghi rõ |
| `THINKING` | `0` | `1` bật suy luận mặc định cho mọi request |
| `THINKING_BUDGET` | trống | Số token suy luận tối đa |
| `MLX_VLM_SERVER_API_KEY` | trống | Nếu đặt, mọi request phải kèm `Authorization: Bearer <key>` |

Tham số thêm sau `./serve.sh` được chuyển thẳng cho `mlx_vlm.server` (xem `uv run mlx_vlm.server --help`).

### Sampling

Server không có cờ đặt `temperature` mặc định, và model này không kèm `generation_config.json`, nên request không ghi `temperature` sẽ chạy với `temperature=0` (luôn chọn token xác suất cao nhất).
Qwen khuyến nghị ghi rõ trong request:

| Chế độ | `temperature` | `top_p` | `top_k` |
| --- | --- | --- | --- |
| Không suy luận | 0.7 | 0.8 | 20 |
| Có suy luận | 1.0 | 0.95 | 20 |

### Chế độ suy luận (thinking)

Qwen3.5 có thể suy luận trước khi trả lời. Phần suy luận nằm ở trường `reasoning` của message, câu trả lời nằm ở `content`.
Mặc định là tắt, vì với câu hỏi đơn giản model 4B tốn vài trăm token suy luận trước khi trả lời.

Bật cho cả server:

```bash
THINKING=1 ./serve.sh
```

Bật cho riêng một request bằng trường `enable_thinking` (với thư viện OpenAI: `extra_body={"enable_thinking": True}`):

```json
{"model": "mlx-community/Qwen3.5-4B-MLX-4bit", "messages": [...], "enable_thinking": true}
```

## Lưu ý

- `mlx_vlm.server` tự mặc định lắng nghe ở `0.0.0.0`; `serve.sh` ép về `127.0.0.1`. Nếu mở ra LAN (`HOST=0.0.0.0`), hãy đặt `MLX_VLM_SERVER_API_KEY`, vì server còn có các endpoint quản lý (`/unload`, `/v1/settings`).
- `/v1/models` liệt kê mọi model có trong cache Hugging Face của máy, không chỉ model đang nạp.
