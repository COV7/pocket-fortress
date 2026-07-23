# 🛡️ Pocket Fortress

### A handheld home‑network **privacy gateway, VPN, and security operations dashboard** — running on a GPD Pocket with Kali Linux.

Turn a tiny handheld PC into an always‑on appliance that gives **every device on your network** ad/tracker/malware/gambling blocking, encrypted DNS, a remote‑access VPN that beats CGNAT, and a live dashboard — all self‑healing and built so that **if it ever dies, your internet keeps working anyway.**

![Platform](https://img.shields.io/badge/OS-Kali%20Linux-557C94?logo=kalilinux&logoColor=white)
![Docker](https://img.shields.io/badge/Docker-Compose-2496ED?logo=docker&logoColor=white)
![Pi-hole](https://img.shields.io/badge/DNS-Pi--hole-96060C?logo=pi-hole&logoColor=white)
![Tailscale](https://img.shields.io/badge/VPN-Tailscale%20%2F%20WireGuard-000?logo=wireguard&logoColor=white)
![License](https://img.shields.io/badge/License-MIT-green)

---

## ✨ What it does

| Capability | How |
|---|---|
| 🚫 **Network‑wide blocking** — ads, trackers, malware C2, phishing, gambling (~1.6M+ domains) | Pi‑hole + curated blocklists |
| 🔐 **Encrypted DNS** (your ISP can't see your lookups) | DNS‑over‑HTTPS via dnscrypt‑proxy |
| 🌍 **Remote access from anywhere** — even behind CGNAT | Tailscale mesh + exit node |
| 📶 **Ad‑blocking on mobile data** | Tailscale pushes Pi‑hole as DNS |
| ♻️ **Self‑healing & failover** — survives any single component dying | Watchdog + fallback resolvers |
| 🌐 **Internet keeps working even if the whole box dies** | Router hands out a backup DNS |
| 🔒 **Hardened** — key‑only SSH, fail2ban, no internet exposure | See [SECURITY](docs/SECURITY.md) |
| 📊 **Live dashboard** — DNS stats, system metrics, device status | Homepage + Glances |

---

## 🧠 Architecture

```mermaid
flowchart TD
    subgraph Internet
        DoH[Encrypted DNS<br/>Cloudflare / Quad9]
        TS[Tailscale coordination]
    end
    subgraph Router[Home Router]
        DHCP[DHCP hands out<br/>Primary DNS = Pocket<br/>Backup DNS = 9.9.9.9]
    end
    subgraph Pocket[GPD Pocket · Kali · Docker]
        PH[Pi-hole<br/>network-wide blocking]
        DC[dnscrypt-proxy<br/>DoH upstream]
        WG[wg-easy / Tailscale<br/>exit node]
        DD[DuckDNS updater]
        DASH[Homepage + Glances<br/>dashboard]
        PH --> DC --> DoH
    end
    Devices[All LAN + mobile devices] --> DHCP --> PH
    Phone[Phone away from home] -.Tailscale.-> WG
    Pocket --- TS
```

**Key design principle:** the Pocket is the network's **DNS server**, *not* its gateway. Traffic flows through the router as normal — the Pocket only answers DNS. This keeps it fast, and means a Pocket failure degrades gracefully (fall back to a public resolver) instead of taking the whole network down.

---

## 🧰 Hardware

- A small always‑on x86 machine — this was built on a **GPD Pocket** (Intel Atom, 8 GB RAM), but **any mini‑PC, old laptop, or Raspberry Pi works**.
- **Wired is strongly recommended** (USB‑Ethernet if needed). WiFi power‑saving causes intermittent drops — see [gotchas](#-gotchas--lessons-learned).
- Runs on **Kali** here, but **Debian/Ubuntu Server is a better fit** for an always‑on box (Kali rolling isn't ideal for servers).

---

## 🚀 Quick start

> Replace `192.168.0.181` with your box's IP, and fill in the placeholders in `stack/.env`.

```bash
# 1. Install Docker + Compose plugin
curl -fsSL https://get.docker.com | sudo sh
sudo usermod -aG docker "$USER"    # log out/in after

# 2. Clone and configure
git clone https://github.com/<you>/pocket-fortress.git
cd pocket-fortress/stack
cp .env.example .env && nano .env   # set timezone, passwords, DDNS, WG_HOST

# 3. Bring up the gateway stack
docker compose up -d

# 4. Point your router's DHCP DNS at this box (primary),
#    and set a backup DNS (9.9.9.9) so the net survives if this box dies.

# 5. Blocklists, resilience, hardening, dashboard:
sudo bash ../scripts/add-blocklists.sh
sudo bash ../scripts/resilience.sh
sudo bash ../scripts/harden.sh
docker compose -f ../dashboard/docker-compose.yml up -d
```

Full walkthrough: **[docs/SETUP.md](docs/SETUP.md)**

---

## ♻️ Resilience (built to never take the network down)

| Layer | Failure | What saves you |
|---|---|---|
| 1 | Encrypted‑DNS proxy dies | Pi‑hole falls back to direct resolvers (9.9.9.9 / 1.1.1.1) |
| 2 | A container crashes | Docker `restart: unless-stopped` |
| 3 | Pi‑hole hangs (alive but silent) | `dns-watchdog` timer restarts it |
| 4 | **The whole box dies** | Router's backup DNS takes over → internet keeps working |
| 5 | Reboot / power‑cut | Everything auto‑starts (systemd + restart policy) |

Details + how to test each layer: **[docs/RESILIENCE.md](docs/RESILIENCE.md)**

---

## 🔒 Security

- **Key‑only SSH**, root login disabled, `fail2ban`, `MaxAuthTries` lowered
- **Not internet‑exposed** — remote access is via Tailscale, not port‑forwarding
- Firewall scoped to LAN where applicable
- Encrypted upstream DNS

Details: **[docs/SECURITY.md](docs/SECURITY.md)**

---

## 📊 The dashboard

A password‑gated **Security Operations Center** view (Homepage + Glances behind Caddy basic‑auth):
- Live Pi‑hole stats (queries / blocked / %)
- Live system metrics (CPU, RAM, network I/O, uptime)
- Container health + network device ping status

See **[dashboard/](dashboard/)**.

> ⚠️ **Honest limitation:** a central dashboard **cannot** show the CPU/temperature/RAM/FPS of *other* devices (phones, other PCs) — those require an agent running on each device, and phones don't allow it. No dashboard can do this remotely; anyone claiming otherwise is faking it. You *can* show each device's online status, ping, and DNS activity.

---

## 🧱 Gotchas & lessons learned

- **WiFi power‑saving = intermittent "device unreachable"** even though it's powered on. Fix: disable it (`scripts/wifi-bulletproof.sh`) or go **wired**. This is the single biggest reliability gotcha.
- **Never give Pi‑hole a single fragile DNS upstream.** If that upstream dies, the whole network loses DNS. Always configure a fallback (learned the hard way — see [RESILIENCE](docs/RESILIENCE.md)).
- **`cloudflared proxy-dns` was removed** (v2026.2.0). Use **dnscrypt‑proxy** for DoH instead.
- **CGNAT** (private ISP hops in `traceroute`) makes port‑forwarding impossible → use **Tailscale**.
- **Pi‑hole in Docker with published ports hides real client IPs** (shows the docker gateway). Use `network_mode: host` for real per‑device stats.
- **Pin the WiFi MAC** (disable randomization) so the router's DHCP reservation can't be orphaned.

---

## 🗺️ Roadmap

- [ ] Phase 2: **Honeypot + threat‑intel dashboard** — on a *separate* cloud VPS (kept isolated from this trusted gateway)
- [ ] Migrate base OS from Kali → Debian for a cleaner server foundation
- [ ] Per‑device DNS stats view with hostnames (conditional forwarding)

---

## 📜 License

MIT — see [LICENSE](LICENSE). Use it, fork it, share it.

## ⚠️ Disclaimer

Educational / personal‑use project. You're responsible for your own network and for complying with your ISP's and services' terms. No warranty.
