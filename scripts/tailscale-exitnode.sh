#!/usr/bin/env bash
# Install Tailscale and advertise this box as an exit node.
# Great for reaching your gateway from anywhere when you're behind CGNAT
# (i.e. router port-forwarding is impossible).
set -e

curl -fsSL https://tailscale.com/install.sh | sudo sh

# Enable IP forwarding (needed for exit-node routing)
printf 'net.ipv4.ip_forward = 1\nnet.ipv6.conf.all.forwarding = 1\n' | sudo tee /etc/sysctl.d/99-tailscale.conf
sudo sysctl --system >/dev/null

# Bring up + advertise as exit node. Opens a login URL — approve it in your browser.
sudo tailscale up --advertise-exit-node --hostname=pocket-fortress

echo
echo "Next, in the Tailscale admin console (https://login.tailscale.com/admin):"
echo "  1. Machines -> this node -> Edit route settings -> enable 'Use as exit node'"
echo "  2. DNS -> add your Pi-hole's Tailscale IP as a nameserver + 'Override local DNS'"
echo "     (gives you ad-blocking on mobile data too)"
echo "On each device: Tailscale app -> Exit node -> pick this node."
