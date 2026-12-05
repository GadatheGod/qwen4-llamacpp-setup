#!/bin/bash

# ============================================================================
# Qwen4-35B-A3B | llama.cpp Setup for Dual RTX 3090
# ============================================================================
# Model: Qwen4-35B-A3B-UD-Q4_K_XL
# Context: 256K (maximum for this hardware)
# Features: Vision, MTP Speculative Decoding, Engram
# ============================================================================

set -e

# ----------------------------------------------------------------------------
# Directory Configuration
# ----------------------------------------------------------------------------
ROOT="$HOME/Desktop/llamacppmodels"
BASE="$ROOT/llama-b12977-bin-ubuntu-cuda-13.5-x64/llama-b12977"
LLAMA_SERVER="$BASE/llama-server"
MODEL_DIR="$ROOT/qwen4"
MODEL="$MODEL_DIR/UD-Q4_K_XL/Qwen4-35B-A3B-UD-Q4_K_XL-00001-of-00002.gguf"
ENGRAM="$MODEL_DIR/engram/Qwen4-35B-A3B-engram-Q8_0.gguf_file"
MMPROJ="$MODEL_DIR/mmproj-F16.gguf"

# ----------------------------------------------------------------------------
# Server Settings
# ----------------------------------------------------------------------------
HOST="127.0.0.1"
PORT=8080

# ----------------------------------------------------------------------------
# GPU Configuration
# ----------------------------------------------------------------------------
export CUDA_VISIBLE_DEVICES=0,1
export LD_LIBRARY_PATH="$BASE:${LD_LIBRARY_PATH:-}"

GPU_LAYERS=99          # All layers on GPU
TENSOR_SPLIT="1,1"     # Equal split across both GPUs
SPLIT_MODE="layer"     # Layer-wise splitting
MAIN_GPU=0

# ----------------------------------------------------------------------------
# Memory Configuration (Optimized for Dual RTX 3090)
# ----------------------------------------------------------------------------
CTX_SIZE=262144        # 256K context (maximum for this setup)
BATCH_SIZE=2048        # Batch size for processing
UBATCH_SIZE=512        # Micro-batch size

# KV Cache: Q5_0 provides best balance between quality and memory
# Q4_0 = more memory headroom, Q8_0 = better quality but OOM at 256K
CACHE_K="q5_0"
CACHE_V="q5_0"

# ----------------------------------------------------------------------------
# MTP (Multi-Token Prediction) Speculative Decoding
# ----------------------------------------------------------------------------
MTP_ENABLED=1
MTP_DEPTH=3            # Depth 4 causes OOM with 256K context

# ----------------------------------------------------------------------------
# Feature Flags
# ----------------------------------------------------------------------------
EXTERNAL_ENGRAM=1      # Use external Q8_0 engram file
VISION_ENABLED=1       # Enable vision/multimodal capabilities

# ----------------------------------------------------------------------------
# Sampling Settings
# ----------------------------------------------------------------------------
TEMP=1.0
TOP_P=0.95
TOP_K=20
MIN_P=0.0
REPEAT_PENALTY=1.0
PRESENCE_PENALTY=0.0

# ----------------------------------------------------------------------------
# Load Mode: mlock keeps model/engram in RAM (no swapping)
# ----------------------------------------------------------------------------
LOAD_MODE="mlock"
LAZY_MODE="off"

# ----------------------------------------------------------------------------
# File Validation
# ----------------------------------------------------------------------------
if [ ! -x "$LLAMA_SERVER" ]; then
    echo "ERROR: llama-server not found at: $LLAMA_SERVER"
    exit 1
fi

if [ ! -f "$MODEL" ]; then
    echo "ERROR: Model not found at: $MODEL"
    exit 1
fi

if [ "$EXTERNAL_ENGRAM" = "1" ] && [ ! -f "$ENGRAM" ]; then
    echo "WARNING: External engram not found, will use bundled version"
    EXTERNAL_ENGRAM=0
fi

# ----------------------------------------------------------------------------
# Build Command Arguments
# ----------------------------------------------------------------------------
ARGS=(
    --model "$MODEL"
    --host "$HOST"
    --port "$PORT"
    --n-gpu-layers "$GPU_LAYERS"
    --split-mode "$SPLIT_MODE"
    --tensor-split "$TENSOR_SPLIT"
    --main-gpu "$MAIN_GPU"
    --ctx-size "$CTX_SIZE"
    --batch-size "$BATCH_SIZE"
    --ubatch-size "$UBATCH_SIZE"
    --cache-type-k "$CACHE_K"
    --cache-type-v "$CACHE_V"
    --flash-attn on
    --parallel 1
    --jinja
    --load-mode "$LOAD_MODE"
    --lazy-mode "$LAZY_MODE"
    -ot per_layer_token_embd=CPU
    --temp "$TEMP"
    --top-p "$TOP_P"
    --top-k "$TOP_K"
    --min-p "$MIN_P"
    --repeat-penalty "$REPEAT_PENALTY"
    --presence-penalty "$PRESENCE_PENALTY"
)

# Add engram if available
if [ "$EXTERNAL_ENGRAM" = "1" ]; then
    ARGS+=(--ple "$ENGRAM")
fi

# Add MTP speculative decoding
if [ "$MTP_ENABLED" = "1" ]; then
    ARGS+=(--spec-type draft-mtp)
    ARGS+=(--spec-draft-n-max "$MTP_DEPTH")
fi

# Add vision projector
if [ "$VISION_ENABLED" = "1" ] && [ -f "$MMPROJ" ]; then
    ARGS+=(--mmproj "$MMPROJ")
fi

# ----------------------------------------------------------------------------
# Display Configuration Summary
# ----------------------------------------------------------------------------
echo "=========================================="
echo "  Qwen4-35B-A3B llama.cpp Server"
echo "=========================================="
echo "Model:        Qwen4-35B-A3B-UD-Q4_K_XL"
echo "Context:      $((CTX_SIZE / 1024))K"
echo "KV Cache:     $CACHE_K"
echo "Batch Size:   $BATCH_SIZE / $UBATCH_SIZE"
echo "MTP Depth:    $MTP_DEPTH"
echo "Engram:       $([ "$EXTERNAL_ENGRAM" = "1" ] && echo "External Q8_0" || echo "Bundled")"
echo "Vision:       $([ "$VISION_ENABLED" = "1" ] && echo "Enabled" || echo "Disabled")"
echo "Load Mode:    $LOAD_MODE"
echo "Server:       http://$HOST:$PORT"
echo "=========================================="
echo ""

# ----------------------------------------------------------------------------
# Start Server
# ----------------------------------------------------------------------------
cd "$BASE"
exec "$LLAMA_SERVER" "${ARGS[@]}"