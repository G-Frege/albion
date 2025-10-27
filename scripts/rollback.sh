#!/bin/bash
set -e

ROOT_MOUNT="/mnt/immutable-root"
SNAP_NAME="$1"

if [ -z "$SNAP_NAME" ]; then
    echo "Usage: $0 <snapshot-name>"
    exit 1
fi

sudo btrfs subvolume delete $ROOT_MOUNT/@
sudo btrfs subvolume snapshot $ROOT_MOUNT/@snapshots/$SNAP_NAME $ROOT_MOUNT/@
sudo btrfs property set $ROOT_MOUNT/@ ro true

echo "Rolled back to snapshot $SNAP_NAME"
