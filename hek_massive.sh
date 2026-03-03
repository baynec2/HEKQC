#!/bin/bash
# Main orchestration script for the MASSIVE-integrated HEK QC pipeline.
#
# Steps:
#   1. Poll MASSIVE via FTP, download any new files with "HEK" in the name.
#   2. For each new .raw file, run DIA-NN and parse results into the SQLite DB.
#   3. Move processed .raw files to old_raw_files/ and clean up.
#
# Schedule this with cron_setup.sh or run manually.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/config.env"

mkdir -p "$SCRIPT_DIR/$DOWNLOAD_DIR" \
         "$SCRIPT_DIR/$OLD_RAW_DIR" \
         "$SCRIPT_DIR/$RESULTS_DIR" \
         "$SCRIPT_DIR/$LOGS_DIR"

touch "$SCRIPT_DIR/$PROCESSED_FILES"

LOG="$SCRIPT_DIR/$LOGS_DIR/hek_massive_$(date +%Y%m%d_%H%M%S).log"

exec > >(tee -a "$LOG") 2>&1

echo "======================================================"
echo "[$(date)] HEK MASSIVE pipeline started"
echo "======================================================"

# ── Step 1: Sync new HEK files from MASSIVE ───────────────────────────────────
echo "[$(date)] Syncing files from MASSIVE..."
bash "$SCRIPT_DIR/massive_sync.sh"

# ── Step 2: Process each new .raw file ────────────────────────────────────────
shopt -s nullglob
raw_files=("$SCRIPT_DIR/$DOWNLOAD_DIR"/*.raw)

if [[ ${#raw_files[@]} -eq 0 ]]; then
    echo "[$(date)] No .raw files to process. Exiting."
    exit 0
fi

for raw_file in "${raw_files[@]}"; do
    basename_file=$(basename "$raw_file")

    # Skip if already in the processed ledger (safety check)
    if grep -qxF "$basename_file" "$SCRIPT_DIR/$PROCESSED_FILES"; then
        echo "[$(date)] Skipping already-processed: $basename_file"
        continue
    fi

    echo "[$(date)] Processing: $basename_file"

    # Per-file results directory
    basename_noext="${basename_file%.raw}"
    file_results="$SCRIPT_DIR/$RESULTS_DIR/$basename_noext"
    mkdir -p "$file_results"

    # Run DIA-NN
    bash "$SCRIPT_DIR/run_diann.sh" "$raw_file"

    # Parse results into SQLite
    export DB_PATH
    Rscript "$SCRIPT_DIR/parse_diann.R" "$raw_file" "$file_results"

    # Mark as processed
    echo "$basename_file" >> "$SCRIPT_DIR/$PROCESSED_FILES"

    # Archive raw file
    mv "$raw_file" "$SCRIPT_DIR/$OLD_RAW_DIR/"

    # Clean up per-file DIA-NN outputs (keep the DB; remove large intermediate files)
    rm -rf "$file_results"

    echo "[$(date)] Done: $basename_file"
done

echo "======================================================"
echo "[$(date)] HEK MASSIVE pipeline finished"
echo "======================================================"
