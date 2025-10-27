#!/usr/bin/env bash
set -e
REPO="/srv/ostree/repo"

echo "[+] Initializing OSTree repo..."
sudo mkdir -p "$REPO"
sudo ostree --repo="$REPO" init --mode=archive-z2
echo "[✓] Repo ready at $REPO"
