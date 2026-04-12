#!/bin/sh

MEMORY_THRESHOLD=80
LOG_FILE="/var/log/blog_10012/resource_alert.log"

log_alert() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" >> "$LOG_FILE"
}

while true; do
    if [ -f /proc/meminfo ]; then
        TOTAL_MEM=$(grep MemTotal /proc/meminfo | awk '{print $2}')
        FREE_MEM=$(grep MemFree /proc/meminfo | awk '{print $2}')
        BUFFERS=$(grep Buffers /proc/meminfo | awk '{print $2}')
        CACHED=$(grep ^Cached /proc/meminfo | awk '{print $2}')
        
        USED_MEM=$((TOTAL_MEM - FREE_MEM - BUFFERS - CACHED))
        
        if [ "$TOTAL_MEM" -gt 0 ]; then
            MEM_PERCENT=$((USED_MEM * 100 / TOTAL_MEM))
            
            if [ "$MEM_PERCENT" -gt "$MEMORY_THRESHOLD" ]; then
                ALERT_MSG="WARNING: Memory usage is ${MEM_PERCENT}% (Threshold: ${MEMORY_THRESHOLD}%)"
                log_alert "$ALERT_MSG"
                echo "$ALERT_MSG"
            fi
        fi
    fi
    
    DISK_USAGE=$(df -h /app/data 2>/dev/null | tail -1 | awk '{print $5}' | sed 's/%//')
    if [ -n "$DISK_USAGE" ] && [ "$DISK_USAGE" -gt 90 ]; then
        ALERT_MSG="WARNING: Disk usage on /app/data is ${DISK_USAGE}%"
        log_alert "$ALERT_MSG"
        echo "$ALERT_MSG"
    fi
    
    sleep 60
done
