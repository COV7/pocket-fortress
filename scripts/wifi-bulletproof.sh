#!/usr/bin/env bash
# Disable WiFi power-saving — the #1 cause of "device is on but intermittently
# unreachable". Best of all: use a WIRED (USB-Ethernet) connection instead.
#
# Set CONN to your NetworkManager WiFi connection name (see: nmcli connection show).
CONN="${1:-$(nmcli -t -f NAME,TYPE connection show --active | awk -F: '$2=="802-11-wireless"{print $1; exit}')}"
IFACE="${2:-wlan0}"

echo "Connection: $CONN   Interface: $IFACE"

# 1) live (no disconnect)
sudo iw dev "$IFACE" set power_save off 2>/dev/null || sudo iwconfig "$IFACE" power off 2>/dev/null

# 2) persist on the connection profile
[ -n "$CONN" ] && sudo nmcli connection modify "$CONN" 802-11-wireless.powersave 2

# 3) persist globally
sudo tee /etc/NetworkManager/conf.d/wifi-powersave-off.conf >/dev/null <<'EOF'
[connection]
wifi.powersave = 2
EOF

echo -n "power_save now: "; iw dev "$IFACE" get power_save 2>/dev/null || iwconfig "$IFACE" 2>/dev/null | grep -i 'power management'
echo "Done. For a truly rock-solid box, switch to wired (USB-Ethernet)."
