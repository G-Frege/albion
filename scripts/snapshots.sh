#!/bin/bash
set -e

ROOT_MOUNT="/mnt/immutable-root"
SNAP_NAME="$1"

if [ -z "$SNAP_NAME" ]; then
    echo "Usage: $0 <snapshot-name>"
    exit 1
fi

sudo btrfs subvolume snapshot $ROOT_MOUNT/@ $ROOT_MOUNT/@snapshots/$SNAP_NAME
echo "Snapshot $SNAP_NAME created."
