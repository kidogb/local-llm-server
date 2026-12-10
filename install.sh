#!/usr/bin/env bash
# Cài môi trường Python cho server. Cần mạng tới PyPI (không cần Hugging Face).
set -euo pipefail
cd "$(dirname "$0")"

if [[ "$(uname -s)" != "Darwin" || "$(uname -m)" != "arm64" ]]; then
  echo "Lỗi: cần máy Mac chip Apple Silicon (M1 trở lên)." >&2
  exit 1
fi

if ! command -v uv >/dev/null 2>&1; then
  echo "Lỗi: chưa có uv. Cài bằng một trong hai lệnh:" >&2
  echo "  brew install uv" >&2
  echo "  curl -LsSf https://astral.sh/uv/install.sh | sh" >&2
  exit 1
fi

uv sync

if [[ -d models/hub ]]; then
  echo "Đã có model đi kèm trong models/hub, server sẽ chạy offline."
else
  echo "Không có models/hub: model sẽ được tải từ Hugging Face ở lần chạy đầu."
fi
echo "Xong. Chạy server: ./serve.sh"
