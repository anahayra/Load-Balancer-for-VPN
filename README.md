# VPN ECMP Load Balancer

This project implements a VPN load balancing solution using ECMP (Equal-Cost Multi-Path) routing and multiple WireGuard interfaces on Linux.

## Project Structure

- `configs/`: Contains WireGuard configuration files (`wg01.conf`, `wg02.conf`, `wg03.conf`). These use `Table = off` to allow manual routing control.
- `scripts/`: Contains the `vpn-watchdog.sh` script which performs health checks on the VPN tunnels and updates the routing table dynamically.
- `systemd/`: Contains the `vpn-watchdog.service` unit file.

## Features

- **ECMP Routing**: Traffic is distributed across multiple active VPN tunnels.
- **Health Check Watchdog**: Automatically detects when a VPN tunnel is down and removes it from the routing table.
- **Policy Routing**: Specific client traffic (e.g., WiFi clients) is directed through the VPN load balancer.
- **Automatic Failover**: Ensures high availability by routing traffic through healthy tunnels only.

## Setup Instructions

1. Install WireGuard: `sudo apt install wireguard`
2. Place configurations in `/etc/wireguard/`.
3. Put `vpn-watchdog.sh` in `/usr/local/bin/` and make it executable.
4. Install the systemd service: `sudo cp systemd/vpn-watchdog.service /etc/systemd/system/`
5. Enable and start the service: `sudo systemctl enable --now vpn-watchdog`
6. (Optional) Set up NAT/Masquerade rules for client traffic.
