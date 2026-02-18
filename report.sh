#!/usr/bin/env bash
# report.sh — Daily system report generator

set -uo pipefail

# Get script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Load config
source "${SCRIPT_DIR}/config.cfg"

# Create reports directory
mkdir -p "${SCRIPT_DIR}/${REPORT_DIR}"

# Timestamp
TIMESTAMP=$(date '+%Y-%m-%d_%H-%M-%S')
REPORT_FILE="${SCRIPT_DIR}/${REPORT_DIR}/system_report_${TIMESTAMP}.txt"

# Generate report
{

echo "========================================="
echo " Linux System Monitoring Report"
echo " Generated: $(date)"
echo " Hostname: $(hostname)"
echo "========================================="
echo ""

# 1. System Uptime
echo "---- System Uptime ----"
uptime
echo ""

# 2. CPU Statistics
echo "---- CPU Statistics ----"
if command -v mpstat >/dev/null 2>&1; then
    mpstat
else
    top -bn1 | grep "Cpu(s)"
fi
echo ""

# 3. Memory Statistics
echo "---- Memory Statistics ----"
free -h
echo ""

# 4. Disk Statistics
echo "---- Disk Statistics ----"
df -h
echo ""

# 5. Top 5 Processes
echo "---- Top 5 Processes by CPU ----"
ps aux --sort=-%cpu | head -n 6
echo ""

# 6. Load Average
echo "---- Load Average ----"
uptime | awk -F'load average:' '{print $2}'
echo ""

# 7. Network Connections
echo "---- Network Connections ----"
if command -v ss >/dev/null 2>&1; then
    ss -tun | head -n 10
else
    netstat -an | grep ESTABLISHED | head -n 10
fi
echo ""

# 8. Error Summary
echo "---- Recent Errors (last 50 lines) ----"
if [ -f /var/log/syslog ]; then
    grep -i error /var/log/syslog | tail -n 50
else
    echo "Syslog not available"
fi
echo ""

# 9. TCP Statistics
echo "---- TCP Statistics ----"
if [ -f /proc/net/snmp ]; then
    grep Tcp: /proc/net/snmp
else
    netstat -s | grep retransmit
fi
echo ""

# 10. Alert Summary
echo "---- Alert Summary ----"
ALERT_FILE="${SCRIPT_DIR}/${ALERT_LOG}"

if [ -f "$ALERT_FILE" ]; then
    TODAY=$(date '+%Y-%m-%d')
    grep "$TODAY" "$ALERT_FILE"
else
    echo "No alerts logged."
fi

echo ""
echo "========================================="
echo " End of Report"
echo "========================================="

} > "$REPORT_FILE"

echo "Report generated: $REPORT_FILE"

# Compress report
if command -v zip >/dev/null 2>&1; then

    zip "${REPORT_FILE}.zip" "$REPORT_FILE"
    echo "Report compressed: ${REPORT_FILE}.zip"

elif command -v gzip >/dev/null 2>&1; then

    gzip "$REPORT_FILE"
    echo "Report compressed: ${REPORT_FILE}.gz"

fi

# Email report (optional)
if [ "$EMAIL_ENABLED" = true ]; then

    if command -v mail >/dev/null 2>&1; then

        echo "System report attached." | mail \
        -s "${EMAIL_SUBJECT_PREFIX} Daily Report" \
        -a "$REPORT_FILE" \
        "$EMAIL_RECIPIENT"

        echo "Report emailed to $EMAIL_RECIPIENT"

    fi

fi
