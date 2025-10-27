#!/usr/bin/env bash
set -e
set -o pipefail

# Base configuration
UBUNTU_RELEASE="noble"
ISO_NAME="ubuntu-immutable-${UBUNTU_RELEASE}-$(date +%Y%m%d).iso"
WORKDIR="$(pwd)/iso-build"
ROOTFS_DIR="$(pwd)/rootfs"
REPO="/srv/ostree/repo"
BRANCH="ubuntu-immutable/${UBUNTU_RELEASE}"
REMOTE_URL="https://ostree.example.com/ostree"

echo "[+] Building installer ISO for Ubuntu Immutable"
sudo rm -rf "$WORKDIR"
mkdir -p "$WORKDIR"/{iso,extract,live}

# Step 1: Prepare base Ubuntu ISO
echo "[+] Downloading official Ubuntu ISO..."
UBU_ISO_URL="https://releases.ubuntu.com/${UBUNTU_RELEASE}/ubuntu-${UBUNTU_RELEASE}-live-server-amd64.iso"
wget -q -O "$WORKDIR/base.iso" "$UBU_ISO_URL"

echo "[+] Extracting base ISO..."
sudo mount -o loop "$WORKDIR/base.iso" "$WORKDIR/extract"
sudo rsync -a "$WORKDIR/extract/" "$WORKDIR/iso/"
sudo umount "$WORKDIR/extract"

# Step 2: Add OSTree system into the ISO filesystem
echo "[+] Adding OSTree-based root filesystem..."
sudo mkdir -p "$WORKDIR/live/rootfs"
sudo ostree checkout --repo="$REPO" "$BRANCH" "$WORKDIR/live/rootfs"

# Step 3: Copy installer and setup scripts
echo "[+] Adding installer scripts..."
sudo cp scripts/install_to_disk.sh "$WORKDIR/live/"
sudo chmod +x "$WORKDIR/live/install_to_disk.sh"

# Step 4: Configure preseed and boot menu
echo "[+] Adding bootloader configuration..."
sudo mkdir -p "$WORKDIR/iso/isolinux"
sudo cp iso/isolinux.cfg "$WORKDIR/iso/isolinux/"
sudo cp iso/preseed.cfg "$WORKDIR/iso/preseed.cfg"

# Step 5: Create the live filesystem (squashfs)
echo "[+] Creating compressed live filesystem..."
sudo mksquashfs "$WORKDIR/live/rootfs" "$WORKDIR/iso/casper/filesystem.squashfs" -e boot

# Step 6: Generate new ISO
echo "[+] Generating final ISO..."
cd "$WORKDIR/iso"
sudo mkisofs -D -r -V "Ubuntu Immutable" -cache-inodes -J -l \
  -b isolinux/isolinux.bin -c isolinux/boot.cat -no-emul-boot -boot-load-size 4 \
  -boot-info-table -o "$WORKDIR/$ISO_NAME" .

echo "[✓] ISO built successfully: $WORKDIR/$ISO_NAME"
