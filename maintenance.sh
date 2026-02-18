#!/usr/bin/env bash
# maintenance.sh — Weekly system maintenance

set -uo pipefail

# Get script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Load config
source "${SCRIPT_DIR}/config.cfg"

# Create log directory
mkdir -p "${SCRIPT_DIR}/${LOG_DIR}"

# Log file
LOG_FILE="${SCRIPT_DIR}/${MAINTENANCE_LOG}"

# Timestamp function
get_timestamp() {
    date '+%Y-%m-%d %H:%M:%S'
}

# Log function
log_msg() {
    echo "[$(get_timestamp)] $1" | tee -a "$LOG_FILE"
}

log_msg "Starting weekly maintenance..."

# Section 1: System Package Update

log_msg "Updating system packages..."

if command -v apt-get >/dev/null 2>&1; then

    log_msg "Detected apt-get (Debian/Ubuntu)"
    sudo apt-get update -y
    sudo apt-get upgrade -y
    sudo apt-get autoremove -y

elif command -v dnf >/dev/null 2>&1; then

    log_msg "Detected dnf (Fedora/RHEL)"
    sudo dnf upgrade -y
    sudo dnf autoremove -y

elif command -v yum >/dev/null 2>&1; then

    log_msg "Detected yum (CentOS/RHEL)"
    sudo yum update -y
    sudo yum autoremove -y

elif command -v pacman >/dev/null 2>&1; then

    log_msg "Detected pacman (Arch Linux)"
    sudo pacman -Syu --noconfirm

else

    log_msg "No supported package manager found."

fi


# Section 2: Temporary File Cleanup

log_msg "Cleaning temporary files..."

# Clean /tmp
sudo find /tmp -type f -mtime +7 -delete

# Clean /var/tmp
sudo find /var/tmp -type f -mtime +7 -delete

# Clear thumbnail cache
rm -rf ~/.cache/thumbnails/* 2>/dev/null || true

# Vacuum journal logs (keep 7 days)
if command -v journalctl >/dev/null 2>&1; then
    sudo journalctl --vacuum-time=7d
fi


# Section 3: Run log rotation

LOG_ROTATION_SCRIPT="${SCRIPT_DIR}/log_rotation.sh"

if [ -x "$LOG_ROTATION_SCRIPT" ]; then

    log_msg "Running log rotation..."
    bash "$LOG_ROTATION_SCRIPT"

else

    log_msg "log_rotation.sh not found or not executable."

fi

log_msg "Weekly maintenance completed."
