#!/usr/bin/env bash
set -e
KEY_DIR="$(pwd)/keys"

mkdir -p "$KEY_DIR"
echo "[+] Generating Secure Boot keys..."

openssl req -new -x509 -newkey rsa:4096 -keyout "$KEY_DIR/secureboot.key" -out "$KEY_DIR/secureboot.crt" -days 3650 -subj "/CN=Ubuntu Immutable SecureBoot/"
chmod 600 "$KEY_DIR/secureboot.key"

echo "[✓] Secure Boot keys generated in $KEY_DIR"
echo "[!] Use enroll_secureboot_keys.sh to install keys into firmware (requires mokutil)."
