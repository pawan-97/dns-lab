#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# DNS Query Monitor
# Captures and logs DNS queries for observability labs
# ─────────────────────────────────────────────────────────────────────────────

LOG_DIR="/var/log/dns"
mkdir -p "$LOG_DIR"

echo "[$(date)] DNS Monitor started" | tee "$LOG_DIR/monitor.log"

# Monitor DNS traffic on the network
while true; do
    echo "[$(date)] Monitoring DNS queries..." >> "$LOG_DIR/monitor.log"
    
    # Check if BIND primary is responding
    if dig @172.25.0.10 lab.dns SOA +short > /dev/null 2>&1; then
        echo "[$(date)] BIND Primary: UP" >> "$LOG_DIR/health.log"
    else
        echo "[$(date)] BIND Primary: DOWN" >> "$LOG_DIR/health.log"
    fi
    
    # Check if BIND secondary is responding
    if dig @172.25.0.11 lab.dns SOA +short > /dev/null 2>&1; then
        echo "[$(date)] BIND Secondary: UP" >> "$LOG_DIR/health.log"
    else
        echo "[$(date)] BIND Secondary: DOWN" >> "$LOG_DIR/health.log"
    fi
    
    # Check if Unbound is responding
    if dig @172.25.0.20 lab.dns SOA +short > /dev/null 2>&1; then
        echo "[$(date)] Unbound Resolver: UP" >> "$LOG_DIR/health.log"
    else
        echo "[$(date)] Unbound Resolver: DOWN" >> "$LOG_DIR/health.log"
    fi
    
    # Check if CoreDNS is responding
    if dig @172.25.0.30 frontend.production.svc.cluster.local +short > /dev/null 2>&1; then
        echo "[$(date)] CoreDNS: UP" >> "$LOG_DIR/health.log"
    else
        echo "[$(date)] CoreDNS: DOWN" >> "$LOG_DIR/health.log"
    fi
    
    sleep 30
done
