# Resilience design

The goal: **no single failure takes the network down, and if the whole box dies, the internet still works.**

## The five layers

| Layer | Failure | Protection | Where |
|---|---|---|---|
| 1 | Encrypted-DNS proxy dies | Pi-hole falls back to `9.9.9.9` / `1.1.1.1` | `FTLCONF_dns_upstreams` in compose |
| 2 | A container crashes | Docker restarts it | `restart: unless-stopped` |
| 3 | Pi-hole hangs (alive, not answering) | watchdog restarts the DNS containers | `scripts/resilience.sh` |
| 4 | **The whole box dies** | router's backup DNS answers | router DHCP secondary DNS = `9.9.9.9` |
| 5 | Reboot / power-cut | everything auto-starts | systemd + restart policy |

## Why Pi-hole must have a fallback upstream
If Pi-hole's *only* upstream is a single DoH proxy and that proxy dies, **every device loses DNS** — the whole network looks "offline." Always list a direct resolver after the encrypted one:
```
FTLCONF_dns_upstreams: "127.0.0.1#5053;9.9.9.9;1.1.1.1"
```

## The watchdog is internet-independent
It probes a **known-blocked** domain (`doubleclick.net` → `0.0.0.0`), which Pi-hole answers from its local blocklist without touching the internet. So it detects "Pi-hole is dead" without false-triggering during a real internet outage.

## Testing each layer (safely)
```bash
# Layer 1 — kill the DoH proxy; DNS must still resolve via fallback:
docker stop dnscrypt
dig +short @192.168.0.181 example.com     # still works
docker start dnscrypt

# Layer 4 — with the router backup DNS set, stopping Pi-hole should NOT
# take the network down (devices fail over to 9.9.9.9). Test briefly:
docker stop pihole
dig +short example.com                     # still resolves via backup
docker start pihole
```

> Trade-off of Layer 4: a device occasionally using the backup resolver won't get
> ad-blocking for those queries. That's the price of "internet never goes down."
