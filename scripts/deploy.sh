#!/bin/bash
set -e

TARGET="$1" # e.g., server or disk

if [ -z "$TARGET" ]; then
    echo "Usage: $0 <target>"
    exit 1
fi

# Example: rsync root filesystem to target
sudo rsync -a --exclude=/proc --exclude=/sys /mnt/immutable-root/@/ $TARGET/
echo "Deployment to $TARGET complete."
