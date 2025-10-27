#!/usr/bin/env bash
set -e
REMOTE_URL="$1"
OSNAME="ubuntu-immutable"
BRANCH="ubuntu-immutable/noble"

if [ -z "$REMOTE_URL" ]; then
  echo "Usage: $0 <OSTree-Repo-URL>"
  exit 1
fi

echo "[+] Installing OSTree client"
sudo apt update && sudo apt install -y ostree

echo "[+] Initializing OSTree admin..."
sudo ostree admin init-fs /

echo "[+] Adding remote and deploying"
echo "[+] Importing GPG public key..."
sudo mkdir -p /etc/ostree/trusted.gpg.d
sudo cp keys/ostree_signing.pub /etc/ostree/trusted.gpg.d/
sudo ostree remote add --set=gpg-verify=true "$OSNAME" "$REMOTE_URL"
sudo ostree admin deploy --os="$OSNAME" "$BRANCH"

echo "[✓] Deployment complete. Reboot to use your immutable OS."
