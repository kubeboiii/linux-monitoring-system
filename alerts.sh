#!/usr/bin/env bash
# alerts.sh — Threshold alerting system

set -uo pipefail

# Get script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Load config
source "${SCRIPT_DIR}/config.cfg"

# Create log directory if not exists
mkdir -p "${SCRIPT_DIR}/${LOG_DIR}"

# Alert log file
ALERT_FILE="${SCRIPT_DIR}/${ALERT_LOG}"

# Get values from arguments
CPU="${1:-0}"
MEM="${2:-0}"
DISK="${3:-0}"
LOAD="${4:-0}"

# Timestamp function
get_timestamp() {
    date '+%Y-%m-%d %H:%M:%S'
}

# Store alerts
ALERTS_TRIGGERED=()

# Function to check thresholds
check_threshold() {

    local NAME="$1"
    local VALUE="$2"
    local WARN="$3"
    local CRIT="$4"

    TIMESTAMP=$(get_timestamp)

    if (( $(echo "$VALUE >= $CRIT" | bc -l) )); then

        MESSAGE="[$TIMESTAMP] CRITICAL: $NAME = $VALUE (warn=$WARN, crit=$CRIT)"
        echo "$MESSAGE" | tee -a "$ALERT_FILE"
        ALERTS_TRIGGERED+=("$MESSAGE")

    elif (( $(echo "$VALUE >= $WARN" | bc -l) )); then

        MESSAGE="[$TIMESTAMP] WARNING: $NAME = $VALUE (warn=$WARN, crit=$CRIT)"
        echo "$MESSAGE" | tee -a "$ALERT_FILE"
        ALERTS_TRIGGERED+=("$MESSAGE")

    fi
}

# Check all metrics
check_threshold "CPU" "$CPU" "$CPU_WARN" "$CPU_CRIT"
check_threshold "MEMORY" "$MEM" "$MEMORY_WARN" "$MEMORY_CRIT"
check_threshold "DISK" "$DISK" "$DISK_WARN" "$DISK_CRIT"
check_threshold "LOAD" "$LOAD" "$LOAD_WARN" "$LOAD_CRIT"

# Email alert function
send_email_alert() {

    if [ "$EMAIL_ENABLED" != true ]; then
        return
    fi

    if [ ${#ALERTS_TRIGGERED[@]} -eq 0 ]; then
        return
    fi

    if command -v mail >/dev/null 2>&1; then

        printf "%s\n" "${ALERTS_TRIGGERED[@]}" | mail \
        -s "${EMAIL_SUBJECT_PREFIX} System Alert" \
        "$EMAIL_RECIPIENT"

    else

        echo "Mail command not found. Email skipped."

    fi
}

# Send email if needed
send_email_alert
