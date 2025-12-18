#!/bin/bash
set -e

# --- STARTUP CONFIGURATION ---
# 1. Add static routes to VPN endpoints via your specific gateway (e.g., ens18)
# Replace these with your actual VPN server IPs and Gateway
ip route add 1.2.3.4/32 via 192.168.1.1 dev ens18 2>/dev/null || true
ip route add 5.6.7.8/32 via 192.168.1.1 dev ens18 2>/dev/null || true
ip route add 9.10.11.12/32 via 192.168.1.1 dev ens18 2>/dev/null || true

# 2. Clean up duplicate rules and add the policy rule fresh
# Replace '10.0.0.0/24' with your client subnet
while ip rule show | grep -q "from 10.0.0.0/24 lookup vpn_balance"; do
    ip rule del from 10.0.0.0/24 table vpn_balance
done
ip rule add from 10.0.0.0/24 table vpn_balance
# -----------------------------

INTERFACES=("wg01" "wg02" "wg03")
PING_TARGET="8.8.8.8"
PING_COUNT=2
PING_TIMEOUT=3
ROUTING_TABLE="vpn_balance"
CHECK_INTERVAL=10
LOG_FILE="/var/log/vpn-watchdog.log"

declare -A INTERFACE_STATUS

log() {
    echo "$(date '+%Y-%m-%d %H:%M:%S') - $1" | tee -a "$LOG_FILE"
}

check_interface() {
    local iface=$1
    if ! ip link show "$iface" &>/dev/null; then return 1; fi
    ping -I "$iface" -c "$PING_COUNT" -W "$PING_TIMEOUT" "$PING_TARGET" &>/dev/null
}

update_routes() {
    local healthy=()
    for iface in "${INTERFACES[@]}"; do
        if [[ "${INTERFACE_STATUS[$iface]}" == "up" ]]; then
            healthy+=("$iface")
        fi
    done
    
    if [[ ${#healthy[@]} -eq 0 ]]; then
        log "ERROR: No healthy VPN interfaces available!"
        return 1
    fi
    
    # FIX: table must come before nexthop
    local cmd="ip route replace default table $ROUTING_TABLE scope global"
    for iface in "${healthy[@]}"; do
        cmd+=" nexthop dev $iface weight 1"
    done
    
    if eval "$cmd" 2>/dev/null; then
        log "Routes updated: ${healthy[*]} (${#healthy[@]} active)"
    else
        log "ERROR: Failed to update routes."
        return 1
    fi
}

main_loop() {
    log "Watchdog started - monitoring: ${INTERFACES[*]}"
    for iface in "${INTERFACES[@]}"; do INTERFACE_STATUS[$iface]="unknown"; done
    
    while true; do
        local changed=false
        for iface in "${INTERFACES[@]}"; do
            local old="${INTERFACE_STATUS[$iface]}"
            if check_interface "$iface"; then
                INTERFACE_STATUS[$iface]="up"
                [[ "$old" != "up" ]] && log "$iface is UP" && changed=true
            else
                INTERFACE_STATUS[$iface]="down"
                [[ "$old" != "down" ]] && log "$iface is DOWN" && changed=true
            fi
        done
        [[ "$changed" == true ]] && update_routes
        sleep "$CHECK_INTERVAL"
    done
}

trap 'log "Watchdog stopped"; exit 0' SIGTERM SIGINT
main_loop
