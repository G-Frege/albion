#!/usr/bin/env bash
set -e
REPO="/srv/ostree/repo"
BRANCH="ubuntu-immutable/noble"

echo "[+] Signing latest OSTree commit..."
LATEST=$(sudo ostree --repo="$REPO" rev-parse "$BRANCH")
gpg --armor --detach-sign -u builder@immutable.local -o "$REPO/refs/heads/$BRANCH.sig" < <(echo "$LATEST")
echo "[✓] Commit $LATEST signed successfully."
