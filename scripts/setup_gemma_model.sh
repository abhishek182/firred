#!/bin/bash
set -euo pipefail

# Firred On-Device Gemma 2 Model Downloader
# Downloads the 4-bit quantized Gemma 2 2B weights directly from Hugging Face.
# Model files are saved outside the Git repository to keep the repository lightweight.

DEFAULT_DIR="$HOME/Library/Application Support/Firred/Models/gemma-2-2b-it-4bit"
BUNDLE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/Sources/FirredApp/Resources/Models/gemma-2-2b-it-4bit"

TARGET_DIR="$DEFAULT_DIR"

if [[ "${1:-}" == "--bundle" ]]; then
    TARGET_DIR="$BUNDLE_DIR"
fi

HF_BASE_URL="https://huggingface.co/mlx-community/gemma-2-2b-it-4bit/resolve/main"

FILES=(
    "config.json"
    "tokenizer.json"
    "tokenizer_config.json"
    "special_tokens_map.json"
    "tokenizer.model"
    "model.safetensors.index.json"
    "model.safetensors"
)

echo "=========================================================="
echo " Firred — On-Device Gemma 2 2B Model Setup"
echo "=========================================================="
echo "Target directory: $TARGET_DIR"
echo ""

mkdir -p "$TARGET_DIR"

for file in "${FILES[@]}"; do
    dest="$TARGET_DIR/$file"
    url="$HF_BASE_URL/$file"

    if [[ -f "$dest" && -s "$dest" ]]; then
        echo "✓ $file already exists (skipping)"
    else
        echo "⬇ Downloading $file..."
        # Download using curl with follow-redirects and resume support
        if curl -fL --progress-bar -C - "$url" -o "$dest"; then
            echo "  Saved $file"
        else
            # Some optional files like model.safetensors.index.json might not exist for single-file weights
            if [[ "$file" == "model.safetensors.index.json" ]]; then
                echo "  (Optional index file not present, skipping)"
                rm -f "$dest"
            else
                echo "❌ Failed to download $file from $url"
                exit 1
            fi
        fi
    fi
done

echo ""
echo "=========================================================="
echo "✓ Gemma 2 2B on-device model ready!"
echo "Location: $TARGET_DIR"
echo "Firred will automatically detect this model for statement analysis."
echo "=========================================================="
