#!/usr/bin/env bash
set -e

DISK="$1"
REPO_URL="https://ostree.example.com/ostree"
BRANCH="ubuntu-immutable/noble"
OSNAME="ubuntu-immutable"

if [ -z "$DISK" ]; then
  echo "Usage: $0 /dev/sdX"
  exit 1
fi

echo "[+] Installing immutable system to $DISK"
sudo parted -s "$DISK" mklabel gpt
sudo parted -s "$DISK" mkpart ESP fat32 1MiB 513MiB
sudo parted -s "$DISK" set 1 boot on
sudo parted -s "$DISK" mkpart root ext4 513MiB 100%

ESP="${DISK}1"
ROOT="${DISK}2"

sudo mkfs.vfat -n EFI "$ESP"
sudo mkfs.ext4 -L ROOT "$ROOT"

MNT=$(mktemp -d)
sudo mount "$ROOT" "$MNT"
sudo mkdir -p "$MNT/boot/efi"
sudo mount "$ESP" "$MNT/boot/efi"

echo "[+] Deploying OSTree base..."
sudo ostree admin --sysroot="$MNT" init-fs "$MNT"
sudo ostree admin --sysroot="$MNT" deploy --os="$OSNAME" "$BRANCH" --remote="$OSNAME" --repo="/run/ostree/repo"

echo "[+] Setting up fstab..."
UUID_ROOT=$(sudo blkid -s UUID -o value "$ROOT")
cat <<EOF | sudo tee "$MNT/etc/fstab"
UUID=$UUID_ROOT / ext4 defaults 0 1
UUID=$(sudo blkid -s UUID -o value "$ESP") /boot/efi vfat umask=0077 0 1
EOF

echo "[+] Installing bootloader..."
sudo grub-install --target=x86_64-efi --efi-directory="$MNT/boot/efi" --boot-directory="$MNT/boot" --removable --recheck
sudo grub-mkconfig -o "$MNT/boot/grub/grub.cfg"

sudo umount -R "$MNT"
rmdir "$MNT"

echo "[✓] Installation complete. You can now boot from $DISK."
