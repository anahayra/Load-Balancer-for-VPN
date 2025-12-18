# VPN ECMP Load Balancer

This project implements a high-performance VPN load balancing solution using ECMP (Equal-Cost Multi-Path) routing and WireGuard on Linux. It is designed to distribute traffic across multiple VPN tunnels, providing both increased throughput and automatic failover.

## Core Features

- **Equal-Cost Multi-Path (ECMP)**: Distributes outgoing traffic across all active VPN interfaces (`wg01`, `wg02`, `wg03`) based on hashing of source/destination IPs.
- **Dynamic Health Monitoring**: A watchdog script constantly pings through each interface to detect "silent failures" or server outages.
- **Automatic Rerouting**: If a VPN server goes down, the watchdog instantly removes it from the routing table. When it comes back online, it is automatically restored.
- **Policy-Based Routing**: Cleanly separates normal server traffic from client traffic (e.g., WiFi clients), ensuring only specific subnets use the VPN pool.
- **Boot Persistence**: Includes systemd integration to ensure the load balancer starts automatically after a reboot.

## Project Structure

- `configs/`: Directory for WireGuard configuration files. (Note: These files use `Table = off` to allow the watchdog to manage routes manually).
- `scripts/vpn-watchdog.sh`: The "brain" of the operation. Handles health checks, endpoint routing, and ECMP updates.
- `systemd/vpn-watchdog.service`: Systemd unit file for managing the watchdog as a background service.

## Setup & Installation

1. **WireGuard**: Install WireGuard `sudo apt install wireguard`.
2. **Configurations**: Place your `wg01.conf`, `wg02.conf`, etc., in `/etc/wireguard/`. Ensure each has `Table = off` under the `[Interface]` section.
3. **Endpoint Routes**: The watchdog script needs static routes to your VPN servers to maintain connectivity. Update the `ip route add` lines in `vpn-watchdog.sh` with your server IPs.
4. **Deploy Script**:
   ```bash
   sudo cp scripts/vpn-watchdog.sh /usr/local/bin/
   sudo chmod +x /usr/local/bin/vpn-watchdog.sh
   ```
5. **Install Service**:
   ```bash
   sudo cp systemd/vpn-watchdog.service /etc/systemd/system/
   sudo systemctl daemon-reload
   sudo systemctl enable --now vpn-watchdog
   ```

## Verification

Check the routing table to see the active load balancer:
```bash
ip route show table vpn_balance
```

Monitor the watchdog logs for health status:
```bash
tail -f /var/log/vpn-watchdog.log
```
