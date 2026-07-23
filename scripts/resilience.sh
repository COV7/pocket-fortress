#!/usr/bin/env bash
# Layer 3 of the resilience design: a self-healing DNS watchdog.
# (Layer 1 = fallback upstreams in docker-compose. Layer 4 = router backup DNS.)
#
# The watchdog probes a KNOWN-BLOCKED domain, which Pi-hole answers from its local
# blocklist WITHOUT needing the internet — so it never false-restarts during a real
# internet outage. If Pi-hole stops answering, it restarts the DNS containers.
set -e

STACK_DIR="${STACK_DIR:-$HOME/pocket-fortress/stack}"

sudo tee /usr/local/bin/dns-watchdog.sh >/dev/null <<EOF
#!/usr/bin/env bash
check() { [ "\$(dig +short +time=2 +tries=1 @127.0.0.1 doubleclick.net 2>/dev/null | head -1)" = "0.0.0.0" ]; }
if check; then exit 0; fi
sleep 3
if check; then exit 0; fi
logger -t dns-watchdog "Pi-hole unresponsive twice; restarting DNS stack"
cd "$STACK_DIR" && /usr/bin/docker compose restart dnscrypt pihole
EOF
sudo chmod +x /usr/local/bin/dns-watchdog.sh

sudo tee /etc/systemd/system/dns-watchdog.service >/dev/null <<'EOF'
[Unit]
Description=Pi-hole DNS self-healing watchdog
After=docker.service
[Service]
Type=oneshot
ExecStart=/usr/local/bin/dns-watchdog.sh
EOF

sudo tee /etc/systemd/system/dns-watchdog.timer >/dev/null <<'EOF'
[Unit]
Description=Run DNS watchdog every 2 minutes
[Timer]
OnBootSec=3min
OnUnitActiveSec=2min
[Install]
WantedBy=timers.target
EOF

sudo systemctl daemon-reload
sudo systemctl enable --now dns-watchdog.timer
echo "Watchdog active: $(systemctl is-active dns-watchdog.timer)"

# --- also make the whole stack come up on boot even if a container was stopped ---
sudo tee /etc/systemd/system/pocket-fortress.service >/dev/null <<EOF
[Unit]
Description=Pocket Fortress gateway stack
Requires=docker.service
After=docker.service network-online.target
Wants=network-online.target
[Service]
Type=oneshot
RemainAfterExit=yes
WorkingDirectory=$STACK_DIR
ExecStart=/usr/bin/docker compose up -d
ExecStop=/usr/bin/docker compose down
[Install]
WantedBy=multi-user.target
EOF
sudo systemctl daemon-reload
sudo systemctl enable pocket-fortress.service
echo "Boot autostart enabled."
