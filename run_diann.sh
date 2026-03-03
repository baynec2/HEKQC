#!/bin/bash
# Runs DIA-NN on a single .raw file and writes results to a per-file results directory.
# Usage: run_diann.sh <path/to/file.raw>
# Outputs report.tsv and report.pg_matrix.tsv inside $RESULTS_DIR/<basename>/

set -euo pipefail

if [[ $# -ne 1 ]]; then
    echo "Usage: $0 <path/to/file.raw>"
    exit 1
fi

RAW_FILE="$1"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/config.env"

BASENAME=$(basename "$RAW_FILE" .raw)
OUT_DIR="$SCRIPT_DIR/$RESULTS_DIR/${BASENAME}"
mkdir -p "$OUT_DIR"

echo "[$(date)] Running DIA-NN on: $RAW_FILE"
echo "[$(date)] Results will be written to: $OUT_DIR"

"$DIANN_PATH" \
    --f "$RAW_FILE" \
    --lib "$SPECTRAL_LIB" \
    --threads "$DIANN_THREADS" \
    --out "$OUT_DIR/report.tsv" \
    --qvalue 0.01 \
    --matrices \
    --out-lib "$OUT_DIR/report.speclib" \
    --use-quant \
    --smart-profiling

echo "[$(date)] DIA-NN finished for: $BASENAME"
