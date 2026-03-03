#!/bin/bash
# Downloads and installs DIA-NN (Linux binary) to /opt/diann/.
# Run once as root or with sudo.

set -euo pipefail

DIANN_VERSION="1.9.2"
INSTALL_DIR="/opt/diann"
DIANN_RELEASE_URL="https://github.com/vdemichev/DiaNN/releases/download/${DIANN_VERSION}/diann-${DIANN_VERSION}.tar.gz"
TMP_DIR=$(mktemp -d)

echo "Installing DIA-NN v${DIANN_VERSION} to ${INSTALL_DIR}..."

# Download
curl -L --retry 4 --retry-delay 5 -o "$TMP_DIR/diann.tar.gz" "$DIANN_RELEASE_URL"

# Extract
mkdir -p "$INSTALL_DIR"
tar -xzf "$TMP_DIR/diann.tar.gz" -C "$TMP_DIR"

# Find the linux binary (naming varies between releases)
binary=$(find "$TMP_DIR" -type f \( -name "diann-linux" -o -name "diann" \) | head -n 1)

if [[ -z "$binary" ]]; then
    echo "ERROR: Could not find DIA-NN binary in the downloaded archive."
    echo "Contents of archive:"
    tar -tzf "$TMP_DIR/diann.tar.gz"
    exit 1
fi

cp "$binary" "$INSTALL_DIR/diann-linux"
chmod +x "$INSTALL_DIR/diann-linux"

rm -rf "$TMP_DIR"

echo "DIA-NN installed at: $INSTALL_DIR/diann-linux"
"$INSTALL_DIR/diann-linux" --version || true
