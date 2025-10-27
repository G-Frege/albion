#!/bin/bash
set -e

ROOTFS_DIR="$1"  # e.g., /build/rootfs
MIRROR="http://archive.ubuntu.com/ubuntu"
DISTRO="focal"   # LTS release

mkdir -p "$ROOTFS_DIR"

echo "[*] Bootstrapping Ubuntu rootfs..."
sudo debootstrap --variant=minbase $DISTRO "$ROOTFS_DIR" $MIRROR

# Optional: install essential packages
sudo chroot "$ROOTFS_DIR" apt-get update
sudo chroot "$ROOTFS_DIR" apt-get install -y --no-install-recommends \
    linux-image-generic grub-pc-bin grub-efi-amd64-bin btrfs-progs initramfs-tools

echo "[*] Rootfs built at $ROOTFS_DIR"
