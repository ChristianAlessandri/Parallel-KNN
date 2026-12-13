#!/usr/bin/env bash

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DATA_DIR="$ROOT_DIR/data/mnist"

BASE_URL="https://storage.googleapis.com/cvdf-datasets/mnist"

FILES=(
    "train-images-idx3-ubyte"
    "train-labels-idx1-ubyte"
    "t10k-images-idx3-ubyte"
    "t10k-labels-idx1-ubyte"
)

mkdir -p "$DATA_DIR"

for FILE in "${FILES[@]}"; do
    if [[ -s "$DATA_DIR/$FILE" ]]; then
        echo "$FILE already exists."
        continue
    fi

    echo "Downloading $FILE..."

    curl -fL --retry 3 \
        "$BASE_URL/$FILE.gz" \
        -o "$DATA_DIR/$FILE.gz"

    gzip -dc "$DATA_DIR/$FILE.gz" > "$DATA_DIR/$FILE.tmp"
    mv "$DATA_DIR/$FILE.tmp" "$DATA_DIR/$FILE"
    rm "$DATA_DIR/$FILE.gz"
done

echo "MNIST dataset ready."
