#!/usr/bin/env bash
# security_update.sh — Install security-only updates

set -uo pipefail

# Get script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Load config
source "${SCRIPT_DIR}/config.cfg"

# Create log directory
mkdir -p "${SCRIPT_DIR}/${LOG_DIR}"

LOG_FILE="${SCRIPT_DIR}/${SECURITY_LOG}"

# Timestamp function
get_timestamp() {
    date '+%Y-%m-%d %H:%M:%S'
}

# Log function
log_msg() {
    echo "[$(get_timestamp)] $1" | tee -a "$LOG_FILE"
}

log_msg "Starting security update..."

# Detect distro
if [ -f /etc/os-release ]; then
    . /etc/os-release
    DISTRO="$ID"
else
    log_msg "Cannot detect Linux distribution."
    exit 1
fi

log_msg "Detected distro: $DISTRO"

UPDATE_OUTPUT=""
UPDATE_STATUS=0

# Run security updates based on distro
case "$DISTRO" in

    ubuntu|debian)

        if command -v unattended-upgrade >/dev/null 2>&1; then

            log_msg "Running unattended-upgrade..."
            UPDATE_OUTPUT=$(sudo unattended-upgrade -d 2>&1)
            UPDATE_STATUS=$?

        else

            log_msg "unattended-upgrade not found. Running apt-get upgrade..."
            sudo apt-get update -y
            UPDATE_OUTPUT=$(sudo apt-get upgrade -y 2>&1)
            UPDATE_STATUS=$?

        fi
        ;;

    centos|rhel|rocky|almalinux)

        if command -v dnf >/dev/null 2>&1; then

            log_msg "Running dnf security update..."
            UPDATE_OUTPUT=$(sudo dnf update --security -y 2>&1)
            UPDATE_STATUS=$?

        else

            log_msg "Running yum security update..."
            UPDATE_OUTPUT=$(sudo yum update --security -y 2>&1)
            UPDATE_STATUS=$?

        fi
        ;;

    fedora)

        log_msg "Running Fedora security update..."
        UPDATE_OUTPUT=$(sudo dnf update --security -y 2>&1)
        UPDATE_STATUS=$?

        ;;

    *)

        log_msg "Unsupported distro: $DISTRO"
        exit 1
        ;;

esac

# Log last 20 lines of output
log_msg "Security update output (last 20 lines):"
echo "$UPDATE_OUTPUT" | tail -n 20 | tee -a "$LOG_FILE"

# Check result
if [ "$UPDATE_STATUS" -eq 0 ]; then

    log_msg "Security update completed successfully."

else

    log_msg "CRITICAL: Security update failed."

    # Send email alert if enabled
    if [ "$EMAIL_ENABLED" = true ]; then

        if command -v mail >/dev/null 2>&1; then

            echo "Security update failed on $(hostname)" | mail \
            -s "${EMAIL_SUBJECT_PREFIX} Security Update Failed" \
            "$EMAIL_RECIPIENT"

            log_msg "Failure email sent."

        else

            log_msg "Mail command not found. Email skipped."

        fi

    fi

fi

log_msg "Security update process finished."
