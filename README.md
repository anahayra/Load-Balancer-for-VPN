# 🚀 VPN ECMP Load Balancer

A production-grade solution for balancing traffic across multiple VPN tunnels on Linux using **Equal-Cost Multi-Path (ECMP)** routing and **WireGuard**.

This setup provides high availability, increased bandwidth for multiple connections, and automatic failover if a VPN server goes down.

---

## 🛠 Features

- **ECMP Load Balancing**: Distributes traffic across `wg01`, `wg02`, and `wg03`.
- **Automatic Failover**: Watchdog script detects dead tunnels and reroutes traffic in seconds.
- **Sticky Sessions**: Uses kernel hashing to ensure individual connections stay on the same VPN (prevents breaking HTTPS/banking sites).
- **Persistent Design**: Managed via `systemd` to ensure it survives reboots.

---

## 📋 Prerequisites

- Ubuntu/Debian based Linux VM.
- **WireGuard**: `sudo apt update && sudo apt install wireguard -y`
- **iproute2 & curl**: Essential for routing and testing (`sudo apt install iproute2 curl -y`).
- **iptables-persistent**: To save NAT/Masquerade rules (`sudo apt install iptables-persistent -y`).
- Multiple VPN configuration files (ProtonVPN, etc.).
- Basic knowledge of CIDR subnets.

---

## ⚙️ Step-by-Step Configuration

### 1. Prepare WireGuard Interfaces
Each VPN interface must be configured **not** to manage its own routing, otherwise they will fight each other for the default route.

- Edit `/etc/wireguard/wg01.conf` (and `wg02`, `wg03`).
- Under the `[Interface]` section, add:
  ```ini
  Table = off
  ```
- Start the services:
  ```bash
  sudo systemctl enable --now wg-quick@wg01 wg-quick@wg02 wg-quick@wg03
  ```

### 2. Define Custom Routing Table
We use a separate routing table named `vpn_balance` to keep the VPN traffic isolated from the main system traffic.

- Create the table mapping:
  ```bash
  echo "200 vpn_balance" | sudo tee -a /etc/iproute2/rt_tables
  ```

### 3. Deploy the Watchdog Script
The script handles health checks and dynamic route updates.

- Download/Copy `vpn-watchdog.sh` to `/usr/local/bin/`.
- **CRITICAL**: Edit the script to set your VPN server IPs (Endpoints) and your local Gateway IP.
- Make it executable:
  ```bash
  sudo chmod +x /usr/local/bin/vpn-watchdog.sh
  ```

### 4. Enable the Systemd Service
This ensures the watchdog runs in the background and starts on boot.

- Copy the service file:
  ```bash
  sudo cp systemd/vpn-watchdog.service /etc/systemd/system/
  sudo systemctl daemon-reload
  sudo systemctl enable --now vpn-watchdog
  ```

---

## 🔍 Verification & Monitoring

### Check Routing Table
Run this to see if the ECMP balancing is active:
```bash
ip route show table vpn_balance
```
*Expected Output:* `default table vpn_balance nexthop dev wg01 weight 1 nexthop dev wg03 weight 1 ...`

### Monitor Health Status
Watch the watchdog logs in real-time:
```bash
tail -f /var/log/vpn-watchdog.log
```

### Check IPs
Verify traffic is actually going through different tunnels:
```bash
curl --interface wg01 ifconfig.me
curl --interface wg03 ifconfig.me
```

---

## ⚠️ Troubleshooting

| Issue | Solution |
| :--- | :--- |
| **"Cannot find device"** | Ensure the `wg` interfaces are UP before the watchdog starts. |
| **No Internet on WiFi** | Verify your NAT/Masquerade rules: `sudo iptables -t nat -A POSTROUTING -o wg+ -j MASQUERADE`. |
| **DNS Resolution Fails** | Hardcode a nameserver in `/etc/resolv.conf`: `nameserver 8.8.8.8`. |
| **SSH Lockout** | Ensure the main gateway has a higher priority than the `vpn_balance` table for your admin IP. |
| **Duplicates in `ip rule`** | The latest version of the script automatically cleans duplicate rules on startup. |

---

## 🚀 Advanced: Policy Routing

To force your WiFi clients (e.g., `192.168.111.0/25`) through the load balancer:
```bash
sudo ip rule add from 192.168.111.0/25 table vpn_balance
```

### Check for Deletion
If you delete a rule and want to verify it is gone:
```bash
ip rule show | grep "192.168.111.0/25"
```
**If it returns no output, the rule is successfully deleted.**

*(Note: Rule management is already handled automatically by the latest `vpn-watchdog.sh` script).*
