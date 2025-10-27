#!/bin/bash
set -e

# Usage: ./make-image.sh <snapshot-dir> <output-dir> [iso-name]

# -----------------------------
# Inputs
# -----------------------------
SNAPSHOT_DIR="$1"        # e.g., /build/snapshots/snapshot-20251027-120000-abc1234
IMAGE_OUTPUT_DIR="$2"    # e.g., /build/images
ISO_NAME="${3:-immutable.iso}"  # optional ISO name

GIT_SHA="${GIT_SHA:-unknown}"
DATE_TAG="${DATE_TAG:-$(date +%Y%m%d-%H%M%S)}"

if [ -z "$SNAPSHOT_DIR" ] || [ -z "$IMAGE_OUTPUT_DIR" ]; then
    echo "Usage: $0 <snapshot-dir> <output-dir> [iso-name]"
    exit 1
fi

# -----------------------------
# Setup working directories
# -----------------------------

mkdir -p "$IMAGE_OUTPUT_DIR"
WORKDIR=$(mktemp -d)
ISO_ROOT="$WORKDIR/iso"
EFI_DIR="$ISO_ROOT/EFI/BOOT"
mkdir -p "$ISO_ROOT" "$EFI_DIR"

# -------------------------------
# 1. Copy rootfs snapshot
# -------------------------------
echo "[*] Copying rootfs snapshot..."
cp -a "$SNAPSHOT_DIR/." "$ISO_ROOT/"

# -------------------------------
# 2. Embed Git SHA and build date
# -------------------------------
mkdir -p "$ISO_ROOT/etc"
echo "GIT_SHA=$GIT_SHA" > "$ISO_ROOT/etc/immutable-release"
echo "BUILD_DATE=$DATE_TAG" >> "$ISO_ROOT/etc/immutable-release"

# -------------------------------
# 3. Initramfs hook for Btrfs overlays + last boot snapshot
# -------------------------------
HOOKS_DIR="$ISO_ROOT/etc/initramfs-tools/hooks"
mkdir -p "$HOOKS_DIR"

cat <<'EOF' > "$HOOKS_DIR/btrfs-overlay"
#!/bin/sh
PREREQ=""
prereqs() { echo "$PREREQ"; }
case $1 in
prereqs) prereqs; exit 0;; esac

. /usr/share/initramfs-tools/hook-functions

ROOT_DISK="/dev/sdX1"       # Adjust for your target disk
ROOT_MOUNT="/mnt/root"
SNAP_MOUNT="$ROOT_MOUNT/.snapshots"

mkdir -p $ROOT_MOUNT
mkdir -p $SNAP_MOUNT

# Mount main root subvolume read-only
mount -t btrfs -o subvol=@ $ROOT_DISK $ROOT_MOUNT

# Keep only last snapshot
DATE_TAG=$(date +%Y%m%d-%H%M%S)
SNAP_NAME="snapshot-$DATE_TAG"
if [ "$(ls -1 $SNAP_MOUNT 2>/dev/null | wc -l)" -gt 0 ]; then
    rm -rf $SNAP_MOUNT/*
fi

# Create snapshot for rollback
btrfs subvolume snapshot $ROOT_MOUNT $SNAP_MOUNT/$SNAP_NAME

# Mount persistent overlays
mkdir -p $ROOT_MOUNT/home $ROOT_MOUNT/var
mount -t btrfs -o subvol=@home $ROOT_DISK $ROOT_MOUNT/home || true
mount -t btrfs -o subvol=@var $ROOT_DISK $ROOT_MOUNT/var || true

# Switch root
exec switch_root $ROOT_MOUNT /sbin/init
EOF

chmod +x "$HOOKS_DIR/btrfs-overlay"

# -------------------------------
# 4. Add snapshot management script
# -------------------------------
MANAGE_SCRIPT="$ISO_ROOT/usr/local/sbin/manage-snapshots.sh"
mkdir -p "$(dirname "$MANAGE_SCRIPT")"

cat <<'EOF' > "$MANAGE_SCRIPT"
#!/bin/bash
set -e

SNAPSHOT_DIR="/.snapshots"

case "$1" in
    list)
        echo "Available snapshots:"
        ls -1 $SNAPSHOT_DIR
        ;;
    rollback)
        SNAP_NAME=$(ls -1 $SNAPSHOT_DIR | tail -n1)
        if [ -z "$SNAP_NAME" ]; then
            echo "No snapshot available!"
            exit 1
        fi
        echo "Rolling back to snapshot: $SNAP_NAME"
        rm -rf /@  # Remove current root
        btrfs subvolume snapshot $SNAPSHOT_DIR/$SNAP_NAME /@
        echo "Rollback complete."
        ;;
    *)
        echo "Usage: $0 {list|rollback}"
        exit 1
        ;;
esac
EOF

chmod +x "$MANAGE_SCRIPT"

# -------------------------------
# 5. Generate initramfs
# -------------------------------
sudo chroot "$ISO_ROOT" /bin/bash -c "update-initramfs -c -k all"

# -------------------------------
# 6. Generate GRUB config
# -------------------------------
mkdir -p "$ISO_ROOT/boot/grub"
cat <<EOF > "$ISO_ROOT/boot/grub/grub.cfg"
set timeout=5
set default=0

menuentry "Immutable Ubuntu (default)" {
    linux /boot/vmlinuz root=/dev/sr0 ro
    initrd /boot/initrd.img
}

menuentry "Immutable Ubuntu (rollback last boot snapshot)" {
    linux /boot/vmlinuz root=/dev/sr0 ro root_snapshot=last
    initrd /boot/initrd.img
}
EOF

# -------------------------------
# 7. Prepare EFI boot
# -------------------------------
grub-mkstandalone \
  -O x86_64-efi \
  -o "$EFI_DIR/BOOTX64.EFI" \
  "boot/grub/grub.cfg=$ISO_ROOT/boot/grub/grub.cfg"

# -------------------------------
# 8. Create ISO (BIOS + UEFI)
# -------------------------------
echo "[*] Creating ISO..."
grub-mkrescue -o "$IMAGE_OUTPUT_DIR/$ISO_NAME" "$ISO_ROOT" --compress=xz

# -------------------------------
# 9. Cleanup
# -------------------------------
rm -rf "$WORKDIR"
echo "[*] ISO created: $IMAGE_OUTPUT_DIR/$ISO_NAME"
echo "[*] Embedded metadata: GIT_SHA=$GIT_SHA, BUILD_DATE=$DATE_TAG"
echo "[*] Snapshot management script available at /usr/local/sbin/manage-snapshots.sh"


#!/bin/bash
set -e

mkdir -p "$IMAGE_OUTPUT_DIR"
WORKDIR=$(mktemp -d)
ISO_ROOT="$WORKDIR/iso"
EFI_DIR="$ISO_ROOT/EFI/BOOT"

mkdir -p "$ISO_ROOT"
mkdir -p "$ISO_ROOT/boot/grub"
mkdir -p "$EFI_DIR"

# -----------------------------
# 1. Copy root filesystem snapshot
# -----------------------------
echo "[*] Copying snapshot..."
cp -a "$SNAPSHOT_DIR/." "$ISO_ROOT/"

# -----------------------------
# 2. Embed Git SHA and build date
# -----------------------------
mkdir -p "$ISO_ROOT/etc"
echo "GIT_SHA=$GIT_SHA" > "$ISO_ROOT/etc/immutable-release"
echo "BUILD_DATE=$DATE_TAG" >> "$ISO_ROOT/etc/immutable-release"

# -----------------------------
# 3. Generate initramfs
# -----------------------------
echo "[*] Generating initramfs..."
sudo chroot "$ISO_ROOT" /bin/bash -c "update-initramfs -c -k all"

# Copy initrd.img to boot directory
cp "$ISO_ROOT/boot/initrd.img"* "$ISO_ROOT/boot/"

# -----------------------------
# 4. Generate GRUB config
# -----------------------------
cat <<EOF > "$ISO_ROOT/boot/grub/grub.cfg"
set timeout=5
set default=0

menuentry "Immutable Ubuntu" {
    linux /boot/vmlinuz root=/dev/sr0 ro
    initrd /boot/initrd.img
}
EOF

# -----------------------------
# 5. Prepare EFI boot
# -----------------------------
grub-mkstandalone \
  -O x86_64-efi \
  -o "$EFI_DIR/BOOTX64.EFI" \
  "boot/grub/grub.cfg=$ISO_ROOT/boot/grub/grub.cfg"

# -----------------------------
# 6. Create the ISO (BIOS + UEFI)
# -----------------------------
echo "[*] Creating ISO..."
grub-mkrescue -o "$IMAGE_OUTPUT_DIR/$ISO_NAME" "$ISO_ROOT" --compress=xz

# -----------------------------
# 7. Cleanup
# -----------------------------
rm -rf "$WORKDIR"

echo "[*] ISO created: $IMAGE_OUTPUT_DIR/$ISO_NAME"
echo "[*] Embedded metadata: GIT_SHA=$GIT_SHA, BUILD_DATE=$DATE_TAG"
