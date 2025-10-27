#!/usr/bin/env bash
set -e
REPO="/ostree/repo"                  # local OSTree repo path
REMOTE="ubuntu-immutable"            # remote name configured on client
OSNAME="ubuntu-immutable"            # OS name
LOGFILE="/var/log/immutable-updater.log"

echo "[$(date '+%F %T')] Checking for new updates..." | tee -a "$LOGFILE"

# Step 1: Refresh remote metadata
sudo ostree remote refs --repo="$REPO" "$REMOTE"

# Step 2: Get latest remote commit
REMOTE_LATEST=$(ostree --repo="$REPO" rev-parse "$REMOTE/$OSNAME" 2>/dev/null)
CURRENT_DEPLOY=$(ostree admin status --json | jq -r '.[0].deployment.commit')

if [ "$REMOTE_LATEST" == "$CURRENT_DEPLOY" ]; then
    echo "[$(date '+%F %T')] Already up-to-date." | tee -a "$LOGFILE"
    exit 0
fi

echo "[$(date '+%F %T')] New update found: $REMOTE_LATEST" | tee -a "$LOGFILE"

# Step 3: Pull new commit atomically
sudo ostree pull --repo="$REPO" "$REMOTE" "$OSNAME"

# Step 4: Deploy new commit for next boot
sudo ostree admin deploy --os="$OSNAME" "$REMOTE_LATEST" --repo="$REPO"

echo "[$(date '+%F %T')] Update deployed. It will be active on next reboot." | tee -a "$LOGFILE"

