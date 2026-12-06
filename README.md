<div align="center">
<img src="assets/banner.svg" alt="Qwen4 on dual RTX 3090s — tokens flowing over PCIe with animated throughput bars" width="100%"/>
</div>

# Qwen4-35B-A3B llama.cpp Setup

Optimized llama.cpp configuration for running **Qwen4-35B-A3B** with **256K context** on dual RTX 3090 GPUs.

## 🚀 Features

- **256K Context Window** - Maximum for this hardware configuration
- **Dual GPU Support** - Optimized tensor splitting across 2x RTX 3090
- **Vision Capabilities** - Multimodal input support
- **MTP Speculative Decoding** - Faster generation with depth 3
- **Engram Integration** - Q8_0 engram for enhanced knowledge
- **Q5_0 KV Cache** - Optimal quality/memory balance
- **RAM-Locked Model** - Engram and model kept in system RAM

## 📋 Requirements

### Hardware
- **2x NVIDIA RTX 3090** (24GB each, 48GB total VRAM)
- **61GB+ System RAM** (29GB used, 32GB available after setup)
- **Intel Xeon E5-2680 v4** or similar (28 threads)

### Software
- **llama.cpp** b12977 or compatible (CUDA 13.5)
- **CUDA 13.5** toolkit
- **Ubuntu/Linux** (tested on Ubuntu)

### Model Files
```
~/Desktop/llamacppmodels/
├── llama-b12977-bin-ubuntu-cuda-13.5-x64/
│   └── llama-b12977/
│       └── llama-server
└── qwen4/
    ├── UD-Q4_K_XL/
    │   ├── Qwen4-35B-A3B-UD-Q4_K_XL-00001-of-00002.gguf (24GB)
    │   └── Qwen4-35B-A3B-UD-Q4_K_XL-00002-of-00002.gguf (11GB)
    ├── engram/
    │   └── Qwen4-35B-A3B-engram-Q8_0.gguf_file (21GB)
    └── mmproj-F16.gguf (vision projector)
```

## 🎯 Performance

### Measured Performance (Dual RTX 3090, llama.cpp b12977)
- **Peak Generation Speed**: ~125 tokens/second (500+ token generations)
- **Average Generation Speed**: ~107 tokens/second (typical conversations)
- **Peak Prefill Speed**: ~3200 tokens/second (long, uncached prompts)
- **Short Prompt Prefill**: ~80-90 tokens/second (overhead-dominated)
- **MTP Speculative Decoding**: 34-45% draft acceptance rate (varies with generation length)
- **First Token Latency**: ~116ms (short prompts), varies with prompt length

*Note: Generation speed improves with longer outputs due to better MTP efficiency. Prefill speed scales with prompt length. Short prompts are overhead-dominated. Long prompts (1000+ tokens) achieve peak throughput. Actual performance varies based on caching, prompt complexity, and context length.*

### Memory Usage
- **GPU VRAM**: ~32GB used (16GB free headroom)
- **System RAM**: ~29GB used (32GB available)
- **Context**: 256K tokens (262,144)

### Optimization Details
- **KV Cache**: Q5_0 quantization (best balance)
- **Batch Size**: 2048 / 512 micro-batch
- **MTP Depth**: 3 (depth 4 causes OOM)
- **Tensor Split**: 1,1 (equal across both GPUs)
- **Load Mode**: mlock (RAM-locked, no swapping)

### Tested Configurations
| Config | Context | KV Cache | MTP | Status |
|--------|---------|----------|-----|--------|
| 256K + Q5_0 + MTP3 | 262144 | Q5_0 | 3 | ✅ **Optimal** |
| 256K + Q4_0 + MTP3 | 262144 | Q4_0 | 3 | ✅ Works |
| 256K + Q8_0 + MTP3 | 262144 | Q8_0 | 3 | ❌ OOM |
| 320K + Q5_0 + MTP3 | 327680 | Q5_0 | 3 | ❌ OOM |
| 256K + Q5_0 + MTP4 | 262144 | Q5_0 | 4 | ❌ OOM |

## 📦 Installation

### 1. Clone Repository
```bash
git clone https://github.com/YOUR_USERNAME/qwen4-llamacpp-setup.git
cd qwen4-llamacpp-setup
```

### 2. Download Model Files
Download Qwen4-35B-A3B model files from HuggingFace or your source:
```bash
# Create directory structure
mkdir -p ~/Desktop/llamacppmodels/qwen4/UD-Q4_K_XL
mkdir -p ~/Desktop/llamacppmodels/qwen4/engram

# Place your model files in the directories above
```

### 3. Download llama.cpp
```bash
# Download and extract llama.cpp b12977 (CUDA 13.5)
cd ~/Desktop/llamacppmodels
# Extract to: llama-b12977-bin-ubuntu-cuda-13.5-x64/
```

### 4. Make Script Executable
```bash
chmod +x run-qwen4.sh
```

### 5. Run Server
```bash
./run-qwen4.sh
```

Server will start at `http://127.0.0.1:8080`

## 🔧 Configuration

### Key Parameters

```bash
CTX_SIZE=262144        # Context size (256K max for this setup)
CACHE_K="q5_0"         # KV cache quantization (q4_0, q5_0, q8_0)
CACHE_V="q5_0"         # Value cache quantization
BATCH_SIZE=2048        # Batch size
UBATCH_SIZE=512        # Micro-batch size
MTP_DEPTH=3            # MTP speculative decoding depth
LOAD_MODE="mlock"      # Model loading mode (mlock, mmap, none)
```

### Memory Optimization Tips

1. **If OOM at startup**: Reduce `CTX_SIZE` or change `CACHE_K` to `q4_0`
2. **For better quality**: Try `CACHE_K="q8_0"` but reduce context to 128K
3. **For faster generation**: Increase `MTP_DEPTH` (but 4+ may OOM)
4. **For multiple users**: Increase `--parallel` (but reduces available context)

## 🎨 Usage

### Basic Usage
```bash
# Start server
./run-qwen4.sh

# Server runs at http://127.0.0.1:8080
# API compatible with OpenAI format
```

### Example API Call
```bash
curl http://127.0.0.1:8080/v1/completions \
  -H "Content-Type: application/json" \
  -d '{
    "prompt": "Explain quantum computing",
    "max_tokens": 100
  }'
```

### With OpenCode
Configure in `~/.config/opencode/opencode.jsonc`:
```json
{
  "provider": {
    "llamacpp": {
      "baseURL": "http://127.0.0.1:8080/v1",
      "models": {
        "qwen4-35b": {
          "context": 262144
        }
      }
    }
  }
}
```

## 📊 Capabilities

### What Qwen4-35B-A3B Can Do

1. **Long Document Analysis**
   - Process 256K token documents
   - Analyze entire codebases
   - Research paper summarization

2. **Vision + Text**
   - Image analysis with text context
   - Screenshot debugging
   - Diagram interpretation

3. **Code Assistance**
   - Full-stack development
   - Code review and optimization
   - Test generation
   - Debugging assistance

4. **Reasoning & Analysis**
   - Complex problem solving
   - Mathematical reasoning
   - Multi-step analysis

5. **Creative Writing**
   - Technical documentation
   - Content generation
   - Story writing

## 🐛 Troubleshooting

### OOM (Out of Memory) Errors

**Problem**: Server crashes with OOM on startup

**Solutions**:
1. Reduce context size: `CTX_SIZE=131072` (128K)
2. Use lower cache quantization: `CACHE_K="q4_0"`
3. Reduce MTP depth: `MTP_DEPTH=2`
4. Check GPU memory: `nvidia-smi`

### Slow Performance

**Problem**: Generation is slower than expected

**Solutions**:
1. Verify GPU utilization: `nvidia-smi`
2. Check tensor split is balanced
3. Ensure CUDA_VISIBLE_DEVICES is set correctly
4. Monitor system RAM usage

### Vision Not Working

**Problem**: Image input not recognized

**Solutions**:
1. Verify mmproj file exists: `ls ~/Desktop/llamacppmodels/qwen4/mmproj-F16.gguf`
2. Check `VISION_ENABLED=1` in script
3. Ensure client sends images in correct format

## 📝 License

This configuration is provided as-is for educational purposes. 
Model weights and llama.cpp have their own licenses - please respect them.

## 🙏 Acknowledgments

- **Qwen4-35B-A3B**: Alibaba Cloud's Qwen team
- **llama.cpp**: Georgi Gerganov and contributors
- **Engram**: Community-contributed knowledge enhancement

## 🔗 Related Resources

- [llama.cpp Repository](https://github.com/ggml-org/llama.cpp)
- [Qwen Model Card](https://huggingface.co/Qwen)
- [OpenCode](https://github.com/opencode-ai/opencode)

---

**Tested on**: Ubuntu Linux, CUDA 13.5, llama.cpp b12977, Dual RTX 3090
**Last Updated**: December 2024