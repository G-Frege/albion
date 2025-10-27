#!/usr/bin/env bash
set -e

BASE_DIR=$(dirname "$(realpath "$0")")
ROOTFS="$BASE_DIR/rootfs"
REPO="/srv/ostree/repo"
UBUNTU_RELEASE="noble"
MIRROR="http://archive.ubuntu.com/ubuntu"

echo "[+] Building immutable Ubuntu ${UBUNTU_RELEASE}"

sudo rm -rf "$ROOTFS"
sudo debootstrap --variant=minbase "$UBUNTU_RELEASE" "$ROOTFS" "$MIRROR"

echo "[+] Installing base packages"
xargs -a "$BASE_DIR/config/packages.txt" -I{} chroot "$ROOTFS" apt install -y {}

echo "[+] Applying overlay files"
sudo rsync -a "$BASE_DIR/config/overlay/" "$ROOTFS/"

echo "[+] Sanitizing rootfs"
sudo ./scripts/sanitize_rootfs.sh "$ROOTFS"

echo "[+] Committing to OSTree"
sudo mkdir -p "$REPO"
sudo ostree --repo="$REPO" init --mode=archive-z2 || true
sudo ostree --repo="$REPO" commit \
  -b ubuntu-immutable/noble \
  --subject="Immutable build $(date +%F)" \
  --tree=dir="$ROOTFS" \
  --exclude dev --exclude proc --exclude sys --exclude tmp

sudo ./scripts/sign_commit.sh
echo "[✓] Build complete. OSTree repo at: $REPO"
