#!/usr/bin/env bash
# Chạy server LLM tương thích OpenAI bằng mlx-vlm (Apple Silicon), nhận cả văn bản lẫn ảnh.
# Cấu hình qua biến môi trường, ví dụ:
#   PORT=9000 THINKING=1 ./serve.sh
set -euo pipefail
cd "$(dirname "$0")"

# Gói offline: nếu có thư mục models/hub đi kèm, dùng model trong đó và không gọi Hugging Face.
if [[ -d models/hub ]]; then
  export HF_HUB_CACHE="$PWD/models/hub"
  export HF_HUB_OFFLINE="${HF_HUB_OFFLINE:-1}"
fi

MODEL="${MODEL:-mlx-community/Qwen3.5-4B-MLX-4bit}"
# mlx_vlm.server tự mặc định là 0.0.0.0 (mở ra cả mạng LAN); ở đây ép về máy local.
HOST="${HOST:-127.0.0.1}"
PORT="${PORT:-8080}"
MAX_TOKENS="${MAX_TOKENS:-4096}"
THINKING="${THINKING:-0}"                # 1 = bật suy luận mặc định cho mọi request
THINKING_BUDGET="${THINKING_BUDGET:-}"   # số token suy luận tối đa, để trống = không giới hạn

args=(
  --model "$MODEL"
  --host "$HOST"
  --port "$PORT"
  --max-tokens "$MAX_TOKENS"
)

if [[ "$THINKING" == "1" ]]; then
  args+=(--enable-thinking)
fi
if [[ -n "$THINKING_BUDGET" ]]; then
  args+=(--thinking-budget "$THINKING_BUDGET")
fi

echo "Model:    $MODEL"
echo "Endpoint: http://$HOST:$PORT/v1"
echo "Thinking: $THINKING${THINKING_BUDGET:+ (budget $THINKING_BUDGET token)}"
[[ "${HF_HUB_OFFLINE:-0}" == "1" ]] && echo "Offline:  model lấy từ ${HF_HUB_CACHE:-cache mặc định}"

exec uv run mlx_vlm.server "${args[@]}" "$@"
