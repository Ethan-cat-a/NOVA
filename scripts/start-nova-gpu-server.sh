#!/usr/bin/env bash
set -euo pipefail

NOVA_AUTODL_ROOT="${NOVA_AUTODL_ROOT:-/root/autodl-tmp}"
MODEL_PATH="${NOVA_LOCAL_GPU_MODEL_PATH:-$NOVA_AUTODL_ROOT/models/qwen4-35b-a3b-q8/UD-Q8_K_XL/Qwen4-35B-A3B-UD-Q8_K_XL-00001-of-00002.gguf}"
MODEL_ALIAS="${NOVA_LOCAL_GPU_MODEL_ALIAS:-Qwen4-35B-A3B-GGUF}"
LLAMA_SERVER="$NOVA_AUTODL_ROOT/llama.cpp-b13145/build/bin/llama-server"

if [[ ! -f "$MODEL_PATH" ]]; then
  printf 'Model file not found: %s\nSet NOVA_LOCAL_GPU_MODEL_PATH to your model file.\n' "$MODEL_PATH" >&2
  exit 66
fi

export LD_LIBRARY_PATH="$NOVA_AUTODL_ROOT/llama.cpp-b13145/build/bin:/usr/local/cuda/lib64:${LD_LIBRARY_PATH:-}"
exec >>"$NOVA_AUTODL_ROOT/nova-gpu-server.log" 2>&1

exec "$LLAMA_SERVER" \
  -m "$MODEL_PATH" \
  --alias "$MODEL_ALIAS" \
  --host 127.0.0.1 \
  --port 6006 \
  --n-gpu-layers 99 \
  --ctx-size 8192
