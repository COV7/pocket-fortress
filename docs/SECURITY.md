# Security notes

## Threat model
This box isn't internet-exposed (no port-forwarding; remote access is via Tailscale).
The realistic risks are: other devices on the LAN, weak credentials, and the box's own
attack surface. Hardening focuses there.

## Host hardening (`scripts/harden.sh`)
- **fail2ban** on SSH (whitelists your own LAN + Tailscale range so you're never banned)
- **Root SSH login disabled**, `MaxAuthTries 3`, X11 forwarding off
- **Key-only SSH** — set up a key, confirm it works, *then* set `PasswordAuthentication no`

## Encrypted DNS
Upstream DNS leaves the box over **DoH** (dnscrypt-proxy → Cloudflare/Quad9), so your ISP
can't see or tamper with your lookups. Quad9 also blocks known-malicious domains as a bonus.

## Network-level protection (all devices, free)
- Pi-hole blocklists include **malware C2 / phishing / scam** feeds → every device is
  protected from a huge chunk of threats at the DNS layer.
- On the **router**: use WPA2/WPA3 + a strong WiFi password, **disable WPS**, **disable
  remote/WAN management**, and put IoT/guests on a **separate guest network**.

## What DNS blocking can't do (be honest)
- It can't block **YouTube app ads** or other **first-party** ads (served from the same
  domain as the content). Use a browser blocker (uBlock Origin / Brave) for those.
- It can't inspect **encrypted traffic** — for true IDS/IPS you need an inline firewall
  appliance (OPNsense/pfSense) at the gateway, which a low-power handheld shouldn't be.
- **Endpoint antivirus stays on the devices** (e.g. Windows Defender). Network filtering
  complements it; it doesn't replace it.

## Secrets hygiene
- Never commit `.env`, `wg.env`, `Caddyfile`, or any private key (see `.gitignore`).
- Don't reuse your account/login password for service web UIs.
