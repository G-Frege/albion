#!/usr/bin/env bash
set -e
DEVICE="$1"
REPO="/srv/ostree/repo"
BRANCH="ubuntu-immutable/noble"

if [ -z "$DEVICE" ]; then
  echo "Usage: $0 /dev/sdX"
  exit 1
fi

echo "[+] Creating USB image on $DEVICE"
sudo parted -s "$DEVICE" mklabel gpt
sudo parted -s "$DEVICE" mkpart primary ext4 1MiB 100%

sudo mkfs.ext4 -L IMMUTABLE "$DEVICE"1
MNT=$(mktemp -d)
sudo mount "$DEVICE"1 "$MNT"

echo "[+] Deploying base system..."
sudo ostree admin --sysroot="$MNT" init-fs "$MNT"
sudo ostree admin --sysroot="$MNT" deploy --os=ubuntu-immutable "$BRANCH" --repo="$REPO"

echo "[+] Installing bootloader"
sudo grub-install --root-directory="$MNT" "$DEVICE"

sudo umount "$MNT"
rmdir "$MNT"
echo "[✓] USB stick ready."
