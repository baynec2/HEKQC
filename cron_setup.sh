#!/bin/bash
# Installs a cron job to run the HEK MASSIVE pipeline every hour.
# Run once: bash cron_setup.sh

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PIPELINE="$SCRIPT_DIR/hek_massive.sh"
CRON_LOG="$SCRIPT_DIR/logs/cron.log"

chmod +x "$SCRIPT_DIR/massive_sync.sh" \
         "$SCRIPT_DIR/run_diann.sh" \
         "$SCRIPT_DIR/hek_massive.sh"

CRON_LINE="0 * * * * bash $PIPELINE >> $CRON_LOG 2>&1"

# Add only if not already present
( crontab -l 2>/dev/null | grep -vF "$PIPELINE" ; echo "$CRON_LINE" ) | crontab -

echo "Cron job installed. Pipeline will run every hour."
echo "Cron entry: $CRON_LINE"
echo "To remove:  crontab -e"
