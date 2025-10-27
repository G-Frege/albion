#!/usr/bin/env bash
set -e
KEY_DIR="$(pwd)/keys"

if ! command -v mokutil &>/dev/null; then
  echo "Install mokutil first: sudo apt install mokutil"
  exit 1
fi

echo "[+] Enrolling Secure Boot keys..."
sudo mokutil --import "$KEY_DIR/secureboot.crt"
echo "[!] Reboot required to complete enrollment."
