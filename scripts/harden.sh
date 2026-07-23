#!/usr/bin/env bash
# Basic host hardening: fail2ban + SSH lockdown.
# NOTE: set up key-based SSH FIRST and confirm it works before disabling passwords.
set -e

echo "Installing fail2ban..."
sudo DEBIAN_FRONTEND=noninteractive apt-get install -y fail2ban

# Whitelist your own networks so legit devices are never banned.
# Edit ignoreip for your LAN + Tailscale range (100.64.0.0/10) + admin host.
sudo tee /etc/fail2ban/jail.d/sshd.local >/dev/null <<'EOF'
[DEFAULT]
ignoreip = 127.0.0.1/8 ::1 100.64.0.0/10 192.168.0.0/24
bantime = 1h
findtime = 10m
maxretry = 4

[sshd]
enabled = true
EOF
sudo systemctl enable --now fail2ban
sudo systemctl restart fail2ban

echo "Hardening sshd..."
sudo tee /etc/ssh/sshd_config.d/99-hardening.conf >/dev/null <<'EOF'
PermitRootLogin no
MaxAuthTries 3
X11Forwarding no
LoginGraceTime 30
# Uncomment AFTER key auth is confirmed working:
# PasswordAuthentication no
# PubkeyAuthentication yes
EOF
sudo sshd -t && sudo systemctl reload ssh

echo "Done. Effective settings:"
sudo sshd -T | grep -iE '^(permitrootlogin|maxauthtries|passwordauthentication)'
echo "fail2ban: $(sudo systemctl is-active fail2ban)"
