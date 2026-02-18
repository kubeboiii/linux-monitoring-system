#!/usr/bin/env bash
# log_rotation.sh — Log cleanup and rotation

set -uo pipefail

# Get script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Load config
source "${SCRIPT_DIR}/config.cfg"

LOG_DIR_PATH="${SCRIPT_DIR}/${LOG_DIR}"
REPORT_DIR_PATH="${SCRIPT_DIR}/${REPORT_DIR}"

# Timestamp function
get_timestamp() {
    date '+%Y-%m-%d %H:%M:%S'
}

# Log message function
log_msg() {
    echo "[$(get_timestamp)] $1"
}

# Phase 1: Delete old logs
log_msg "Deleting logs older than $LOG_RETENTION_DAYS days..."

find "$LOG_DIR_PATH" -type f -name "*.log" -mtime +"$LOG_RETENTION_DAYS" -print -delete

# Phase 2: Compress large logs
log_msg "Compressing logs larger than $LOG_MAX_SIZE_MB MB..."

find "$LOG_DIR_PATH" -type f -name "*.log" | while read -r FILE
do

    if [ -f "$FILE" ]; then

        # Get file size in MB
        FILE_SIZE_MB=$(du -m "$FILE" | cut -f1)

        if [ "$FILE_SIZE_MB" -ge "$LOG_MAX_SIZE_MB" ]; then

            log_msg "Compressing $FILE"
            gzip "$FILE"

        fi

    fi

done

# Phase 3: Prune excess rotated files
log_msg "Pruning rotated log files (keeping max $MAX_ROTATED_FILES)..."

for FAMILY in health_history alerts self_heal security_update
do

    FILES=$(ls -1t "$LOG_DIR_PATH/${FAMILY}"*.gz 2>/dev/null)

    COUNT=0

    for FILE in $FILES
    do

        COUNT=$((COUNT + 1))

        if [ "$COUNT" -gt "$MAX_ROTATED_FILES" ]; then

            log_msg "Deleting old rotated file: $FILE"
            rm -f "$FILE"

        fi

    done

done

# Phase 4: Clean old reports
log_msg "Deleting reports older than $LOG_RETENTION_DAYS days..."

find "$REPORT_DIR_PATH" -type f -name "*.txt" -mtime +"$LOG_RETENTION_DAYS" -print -delete
find "$REPORT_DIR_PATH" -type f -name "*.gz" -mtime +"$LOG_RETENTION_DAYS" -print -delete
find "$REPORT_DIR_PATH" -type f -name "*.zip" -mtime +"$LOG_RETENTION_DAYS" -print -delete

log_msg "Log rotation completed."
