#!/bin/bash
set -e

ROOT_MOUNT="$1"      # e.g., /mnt/immutable-root
DISK="$2"            # e.g., /dev/sdX

if [ -z "$ROOT_MOUNT" ] || [ -z "$DISK" ]; then
    echo "Usage: $0 <mount-point> <disk>"
    exit 1
fi

sudo mkfs.btrfs -f $DISK
sudo mount $DISK $ROOT_MOUNT

sudo btrfs subvolume create $ROOT_MOUNT/@
sudo btrfs subvolume create $ROOT_MOUNT/@home
sudo btrfs subvolume create $ROOT_MOUNT/@var
sudo btrfs subvolume create $ROOT_MOUNT/@snapshots

sudo umount $ROOT_MOUNT

sudo mount -o subvol=@ $DISK $ROOT_MOUNT
mkdir -p $ROOT_MOUNT/{home,var,.snapshots}
sudo mount -o subvol=@home $DISK $ROOT_MOUNT/home
sudo mount -o subvol=@var $DISK $ROOT_MOUNT/var
sudo mount -o subvol=@snapshots $DISK $ROOT_MOUNT/.snapshots

# Set root as read-only
sudo btrfs property set $ROOT_MOUNT ro true

echo "Subvolumes created:
@ (read-only), @home (writable), @var (writable), @snapshots (readonly)"
