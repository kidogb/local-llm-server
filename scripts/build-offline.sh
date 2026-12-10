#!/usr/bin/env bash
# Đóng gói code + model thành dist/local-llm-server-offline.zip để chạy trên máy không vào được Hugging Face.
# Model phải có sẵn trong cache Hugging Face của máy này (chạy ./serve.sh một lần là có).
set -euo pipefail
cd "$(dirname "$0")/.."

MODEL="${MODEL:-mlx-community/Qwen3.5-4B-MLX-4bit}"
CACHE="${HF_HUB_CACHE:-$HOME/.cache/huggingface/hub}"
REPO_DIR="models--${MODEL//\//--}"
SRC="$CACHE/$REPO_DIR"

if [[ ! -f "$SRC/refs/main" ]]; then
  echo "Lỗi: không thấy $MODEL trong $CACHE. Chạy ./serve.sh một lần để tải model." >&2
  exit 1
fi
REV="$(cat "$SRC/refs/main")"

STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT
PKG="$STAGE/local-llm-server"
mkdir -p "$PKG"

# Code: các file git đang theo dõi, cộng file mới chưa bị .gitignore loại.
git ls-files -co --exclude-standard -z | xargs -0 -I{} rsync -R "{}" "$PKG/"

# Model: giữ cấu trúc cache Hugging Face, nhưng chép file thật thay cho symlink.
DST="$PKG/models/hub/$REPO_DIR"
mkdir -p "$DST/refs" "$DST/snapshots"
printf '%s' "$REV" > "$DST/refs/main"
cp -RL "$SRC/snapshots/$REV" "$DST/snapshots/$REV"

mkdir -p dist
OUT="$PWD/dist/local-llm-server-offline.zip"
rm -f "$OUT"
(cd "$STAGE" && zip -r -1 -X -q "$OUT" local-llm-server)
unzip -tq "$OUT"
ls -lh "$OUT"
