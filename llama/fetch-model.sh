#!/usr/bin/env bash
#
# Fetch the GGUF used by llama-server.
#
# Uses aria2 with 8 parallel connections, and deliberately bypasses any
# configured proxy. ModelScope is a domestic .cn CDN: it is reachable directly
# and a proxy throttles it badly. Measured from this machine:
#
#   modelscope, 8 connections, direct   ~21-28 MB/s
#   modelscope, 1 connection, direct     ~4.3 MB/s
#   modelscope, 1 connection, via proxy  ~1.6 MB/s
#   hf-mirror, 8 connections             ~2 MB/s
#
# The modelscope CLI's --max-workers does not produce this throughput; aria2
# range requests do. Resumable: re-run to continue after an interruption.

set -e

MODEL_DIR="${MODEL_DIR:-$HOME/models/Qwen4-35B-A3B}"
REPO="${REPO:-unsloth/Qwen4-35B-A3B-GGUF}"
# Qwen4 ships as two split GGUF shards; llama-server gets shard 1 via -m and
# resolves shard 2 itself. MODEL_FILE overrides this to a single file.
MODEL_FILES=("${MODEL_FILES:-@}" )
if [ -n "${MODEL_FILE:-}" ]; then
  MODEL_FILES=("$MODEL_FILE")
else
  MODEL_FILES=(
    UD-Q4_K_XL/Qwen4-35B-A3B-UD-Q4_K_XL-00001-of-00002.gguf
    UD-Q4_K_XL/Qwen4-35B-A3B-UD-Q4_K_XL-00002-of-00002.gguf
  )
fi
MIRROR="${MIRROR:-https://www.modelscope.cn/models}"

mkdir -p "$MODEL_DIR"

for MODEL_FILE in "${MODEL_FILES[@]}"; do
URL="$MIRROR/$REPO/resolve/master/$MODEL_FILE"

# A completed file has no .aria2 control file alongside it.
if [ -f "$MODEL_DIR/$MODEL_FILE" ] && [ ! -f "$MODEL_DIR/$MODEL_FILE.aria2" ]; then
  echo "fetch-model: already present, nothing to do"
  echo "fetch-model:   $MODEL_DIR/$MODEL_FILE"
  continue
fi

echo "fetch-model: $MODEL_FILE"
echo "fetch-model:   from $URL"
echo "fetch-model:   to   $MODEL_DIR"

env -u all_proxy -u ALL_PROXY -u http_proxy -u HTTP_PROXY -u https_proxy -u HTTPS_PROXY \
  aria2c -x 8 -s 8 -k 32M -c \
    --file-allocation=none \
    --summary-interval=15 \
    --console-log-level=warn \
    --auto-file-renaming=false \
    -d "$MODEL_DIR" -o "$MODEL_FILE" "$URL"

done

echo "fetch-model: done"
