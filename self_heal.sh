#!/usr/bin/env bash
# self_heal.sh — Service self-healing monitor

set -uo pipefail

# Get script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Load config
source "${SCRIPT_DIR}/config.cfg"

# Create log directory
mkdir -p "${SCRIPT_DIR}/${LOG_DIR}"

# Log file
LOG_FILE="${SCRIPT_DIR}/${SELF_HEAL_LOG}"

# Timestamp function
get_timestamp() {
    date '+%Y-%m-%d %H:%M:%S'
}

# Log function
log_msg() {

    local MESSAGE="$1"
    local TIMESTAMP
    TIMESTAMP=$(get_timestamp)

    echo "[$TIMESTAMP] $MESSAGE" | tee -a "$LOG_FILE"
}

# Check if systemctl exists
if ! command -v systemctl >/dev/null 2>&1; then
    log_msg "systemctl not found. Self-healing not supported on this system."
    exit 1
fi

# Loop through critical services
for SERVICE in $CRITICAL_SERVICES
do

    # Check if service exists
    if ! systemctl list-unit-files | grep -q "^${SERVICE}.service"; then
        log_msg "Service $SERVICE does not exist. Skipping."
        continue
    fi

    # Check if service is active
    if systemctl is-active --quiet "$SERVICE"; then

        log_msg "Service $SERVICE is running normally."

    else

        log_msg "Service $SERVICE is DOWN. Attempting restart..."

        RETRY=1
        SUCCESS=false

        while [ $RETRY -le "$MAX_RESTART_RETRIES" ]
        do

            log_msg "Restart attempt $RETRY for $SERVICE"

            sudo systemctl restart "$SERVICE"

            sleep 2

            if systemctl is-active --quiet "$SERVICE"; then

                log_msg "Service $SERVICE restarted successfully."
                SUCCESS=true
                break

            fi

            RETRY=$((RETRY + 1))

        done

        # If restart failed after retries
        if [ "$SUCCESS" = false ]; then

            log_msg "CRITICAL: Failed to restart $SERVICE after $MAX_RESTART_RETRIES attempts."

            # Email alert (optional)
            if [ "$EMAIL_ENABLED" = true ]; then

                if command -v mail >/dev/null 2>&1; then

                    echo "Service $SERVICE failed on $(hostname)" | mail \
                    -s "${EMAIL_SUBJECT_PREFIX} Service Failure" \
                    "$EMAIL_RECIPIENT"

                    log_msg "Failure email sent."

                else

                    log_msg "Mail command not available. Email skipped."

                fi

            fi

        fi

    fi

done

log_msg "Self-healing check completed."
