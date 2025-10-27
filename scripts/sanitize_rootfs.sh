#!/usr/bin/env bash
set -e
ROOTFS="$1"

[ -z "$ROOTFS" ] && { echo "Usage: $0 <rootfs>"; exit 1; }

echo "[+] Cleaning transient directories..."
sudo rm -rf "$ROOTFS"/{dev,proc,sys,tmp,run,var/tmp}
sudo mkdir -p "$ROOTFS"/{dev,proc,sys,tmp,run,var,tmp}

echo "[+] Removing apt cache..."
sudo rm -rf "$ROOTFS/var/cache/apt/archives/*"

echo "[+] Sanitization done."
