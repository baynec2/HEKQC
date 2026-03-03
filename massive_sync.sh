#!/bin/bash
# Downloads files containing "HEK" in their name from a MASSIVE FTP project directory.
# Skips files already listed in PROCESSED_FILES.
# Requires: lftp

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/config.env"

mkdir -p "$SCRIPT_DIR/$DOWNLOAD_DIR" "$SCRIPT_DIR/$LOGS_DIR"

# Ensure the processed files ledger exists
touch "$SCRIPT_DIR/$PROCESSED_FILES"

echo "[$(date)] Connecting to MASSIVE to list files at $MASSIVE_PROJECT_PATH"

# List all files in the remote directory and filter for names containing HEK
remote_files=$(lftp -u "$MASSIVE_USER,$MASSIVE_PASS" "ftp://$MASSIVE_HOST" <<EOF
set ftp:ssl-allow no
ls $MASSIVE_PROJECT_PATH
bye
EOF
)

# Parse filenames from ls output (last whitespace-separated field)
hek_files=$(echo "$remote_files" | awk '{print $NF}' | grep -i "HEK" || true)

if [[ -z "$hek_files" ]]; then
    echo "[$(date)] No HEK files found on MASSIVE."
    exit 0
fi

echo "[$(date)] Found HEK files:"
echo "$hek_files"

downloaded=0

while IFS= read -r remote_filename; do
    basename_file=$(basename "$remote_filename")

    # Skip if already processed
    if grep -qxF "$basename_file" "$SCRIPT_DIR/$PROCESSED_FILES"; then
        echo "[$(date)] Skipping already-processed file: $basename_file"
        continue
    fi

    # Skip if already present in download dir (partial/previous download)
    if [[ -f "$SCRIPT_DIR/$DOWNLOAD_DIR/$basename_file" ]]; then
        echo "[$(date)] File already in download directory, skipping: $basename_file"
        continue
    fi

    echo "[$(date)] Downloading $basename_file ..."
    lftp -u "$MASSIVE_USER,$MASSIVE_PASS" "ftp://$MASSIVE_HOST" <<EOF
set ftp:ssl-allow no
get "$MASSIVE_PROJECT_PATH/$basename_file" -o "$SCRIPT_DIR/$DOWNLOAD_DIR/$basename_file"
bye
EOF

    echo "[$(date)] Downloaded: $basename_file"
    downloaded=$((downloaded + 1))

done <<< "$hek_files"

echo "[$(date)] Sync complete. $downloaded new file(s) downloaded."
