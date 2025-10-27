#!/usr/bin/env bash
set -e
REPO="/srv/ostree/repo"
WEB="/var/www/html/ostree"

echo "[+] Updating summary and publishing to web..."
sudo ostree --repo="$REPO" summary -u
sudo mkdir -p "$WEB"
sudo rsync -a --delete "$REPO/" "$WEB/"
echo "[✓] OSTree repo published at $WEB"
