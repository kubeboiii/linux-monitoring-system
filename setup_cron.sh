#!/usr/bin/env bash
# setup_cron.sh — Install cron jobs for Linux monitoring system

set -uo pipefail

# Get script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Marker comments
START_MARKER="# LINUX-MONITORING-SYSTEM-START"
END_MARKER="# LINUX-MONITORING-SYSTEM-END"

# Create temp cron file
TEMP_CRON=$(mktemp)

# Remove old cron entries between markers
crontab -l 2>/dev/null | sed "/$START_MARKER/,/$END_MARKER/d" > "$TEMP_CRON"

# Add new cron entries
cat >> "$TEMP_CRON" << EOF

$START_MARKER

# Run alerts and self-heal every 5 minutes
*/5 * * * * CPU=\$(top -bn1 | grep 'Cpu(s)' | awk '{print 100 - \$8}'); MEM=\$(free | awk '/Mem:/ {printf("%.0f"), \$3/\$2 * 100}'); DISK=\$(df / | awk 'NR==2 {print \$5}' | sed 's/%//'); LOAD=\$(uptime | awk -F'load average:' '{print \$2}' | cut -d',' -f1 | tr -d ' '); bash "$SCRIPT_DIR/alerts.sh" "\$CPU" "\$MEM" "\$DISK" "\$LOAD"
*/5 * * * * bash "$SCRIPT_DIR/self_heal.sh"

# Generate daily report at 11:59 PM
59 23 * * * bash "$SCRIPT_DIR/report.sh"

# Run log rotation daily at midnight
0 0 * * * bash "$SCRIPT_DIR/log_rotation.sh"

# Run weekly maintenance on Sunday at 2 AM
0 2 * * 0 bash "$SCRIPT_DIR/maintenance.sh"

# Run security updates on Sunday at 3 AM
0 3 * * 0 bash "$SCRIPT_DIR/security_update.sh"

$END_MARKER

EOF

# Install new cron jobs
crontab "$TEMP_CRON"

# Remove temp file
rm "$TEMP_CRON"

echo "Cron jobs installed successfully."
echo ""
echo "Installed schedules:"
echo "Every 5 min: alerts.sh and self_heal.sh"
echo "Daily 11:59 PM: report.sh"
echo "Daily midnight: log_rotation.sh"
echo "Sunday 2 AM: maintenance.sh"
echo "Sunday 3 AM: security_update.sh"
echo ""
echo "To remove cron jobs later, run:"
echo 'crontab -l | sed "/# LINUX-MONITORING-SYSTEM-START/,/# LINUX-MONITORING-SYSTEM-END/d" | crontab -'
