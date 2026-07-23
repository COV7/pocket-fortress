#!/usr/bin/env bash
# Add curated + threat-intel + gambling blocklists to Pi-hole, then rebuild gravity.
# Safe: rebuilding gravity does NOT interrupt DNS.
set -e

LISTS=(
  # Firebog "safe" collection (ads/tracking/malicious)
  "https://v.firebog.net/hosts/AdguardDNS.txt"
  "https://v.firebog.net/hosts/Easyprivacy.txt"
  "https://v.firebog.net/hosts/Prigent-Ads.txt"
  # Big aggregate lists (curated to minimise false positives)
  "https://big.oisd.nl"
  "https://raw.githubusercontent.com/hagezi/dns-blocklists/main/adblock/pro.txt"
  # Threat intelligence (malware C2 / phishing / scam)
  "https://raw.githubusercontent.com/hagezi/dns-blocklists/main/adblock/tif.txt"
  # Gambling / casinos
  "https://raw.githubusercontent.com/hagezi/dns-blocklists/main/adblock/gambling.txt"
)

for url in "${LISTS[@]}"; do
  esc=${url//\'/\'\'}
  sudo docker exec pihole pihole-FTL sqlite3 /etc/pihole/gravity.db \
    "INSERT OR IGNORE INTO adlist (address,enabled,comment) VALUES ('$esc',1,'pocket-fortress');"
done

echo "Rebuilding gravity (downloads + compiles all lists)..."
sudo docker exec pihole pihole -g

echo -n "Total blocked domains now: "
sudo docker exec pihole pihole-FTL sqlite3 /etc/pihole/gravity.db "SELECT COUNT(*) FROM gravity;"
echo "Tip: if a legit site ever breaks, allowlist it in the Pi-hole UI (Domains → Allow)."
