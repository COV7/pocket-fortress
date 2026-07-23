# Setup walkthrough

> Assumes a fresh Debian/Ubuntu/Kali box. Replace `192.168.0.181` with your box's IP.

## 1. Docker
```bash
curl -fsSL https://get.docker.com | sudo sh
sudo usermod -aG docker "$USER"      # then log out/in
# Compose plugin (if your distro lacks it):
sudo mkdir -p /usr/local/lib/docker/cli-plugins
sudo curl -fsSL https://github.com/docker/compose/releases/latest/download/docker-compose-linux-x86_64 \
  -o /usr/local/lib/docker/cli-plugins/docker-compose
sudo chmod +x /usr/local/lib/docker/cli-plugins/docker-compose
```

## 2. Lock the box's identity (so nothing wanders)
```bash
# Static IP + pin the MAC so the router reservation can't be orphaned:
sudo nmcli con mod "<your-wifi-conn>" ipv4.method manual \
  ipv4.addresses 192.168.0.181/24 ipv4.gateway 192.168.0.1 ipv4.dns "1.1.1.1" \
  802-11-wireless.cloned-mac-address permanent connection.autoconnect-priority 999
# (wired is better — USB-Ethernet eliminates WiFi drops entirely)
bash scripts/wifi-bulletproof.sh    # if staying on WiFi
```

## 3. Gateway stack
```bash
cd stack
cp .env.example .env && nano .env               # fill everything in
# create wg.env with the wg-easy bcrypt hash (see .env.example)
docker compose up -d
```

## 4. Point your whole network at it
On your **router** (DHCP / LAN settings), set the DNS servers it hands out:
- **Primary DNS:** `192.168.0.181` (this box → Pi-hole)
- **Secondary/backup DNS:** `9.9.9.9` (so the internet keeps working if this box dies)

Reserve the box's IP to its MAC while you're there. Reboot the router or reconnect devices to pick it up.

## 5. Blocklists, resilience, hardening, remote access
```bash
bash scripts/add-blocklists.sh
bash scripts/resilience.sh
bash scripts/harden.sh
bash scripts/tailscale-exitnode.sh     # optional, great behind CGNAT
```

## 6. Dashboard
```bash
cd dashboard
cp Caddyfile.example Caddyfile         # add your gate password hash
# edit config/services.yaml (set your Pi-hole password + device IPs)
docker compose up -d
# browse http://192.168.0.181:3000
```

## Verify
```bash
dig +short @192.168.0.181 example.com          # resolves
dig +short @192.168.0.181 doubleclick.net      # -> 0.0.0.0 (blocked)
```
