#!/usr/bin/env bash
# monitor.sh — Real-time system monitoring dashboard

# Exit on undefined variables and pipe failures
set -uo pipefail

# Get script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Load config file
source "${SCRIPT_DIR}/config.cfg"

# Create required directories
mkdir -p "${SCRIPT_DIR}/${LOG_DIR}"
mkdir -p "${SCRIPT_DIR}/${REPORT_DIR}"

# Color codes
RST="\033[0m"
BOLD="\033[1m"
RED="\033[1;31m"
YELLOW="\033[1;33m"
GREEN="\033[1;32m"

# Clear screen
clear

# Function: Get CPU usage (Linux)
get_cpu_usage() {
    top -bn1 | grep "Cpu(s)" | awk '{print 100 - $8}'
}

# Function: Get memory usage
get_memory_usage() {
    free | awk '/Mem:/ {printf("%.0f"), $3/$2 * 100}'
}

# Function: Get disk usage
get_disk_usage() {
    df / | awk 'NR==2 {print $5}' | sed 's/%//'
}

# Function: Get load average
get_load_average() {
    uptime | awk -F'load average:' '{ print $2 }' | cut -d',' -f1 | sed 's/ //g'
}

# Function: Show dashboard
show_dashboard() {

    cpu=$(get_cpu_usage)
    mem=$(get_memory_usage)
    disk=$(get_disk_usage)
    load=$(get_load_average)

    clear

    echo -e "${BOLD}Linux Monitoring Dashboard${RST}"
    echo "----------------------------------"

    echo -e "CPU Usage: ${cpu}%"
    echo -e "Memory Usage: ${mem}%"
    echo -e "Disk Usage: ${disk}%"
    echo -e "Load Average: ${load}"

    echo ""
    echo "Press CTRL+C to exit"
}

# Main loop
while true
do
    show_dashboard
    sleep "${REFRESH_INTERVAL}"
done
