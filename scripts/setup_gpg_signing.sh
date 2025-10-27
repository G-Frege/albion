#!/usr/bin/env bash
set -e

KEY_DIR="$(pwd)/keys"
REPO="/srv/ostree/repo"

mkdir -p "$KEY_DIR"
echo "[+] Generating GPG key for OSTree signing..."

cat > "$KEY_DIR/gpg_batch" <<EOF
Key-Type: RSA
Key-Length: 4096
Name-Real: Ubuntu Immutable Builder
Name-Email: builder@immutable.local
Expire-Date: 0
%no-protection
%commit
EOF

gpg --batch --gen-key "$KEY_DIR/gpg_batch"

# Export keys for repo use
gpg --armor --export builder@immutable.local > "$KEY_DIR/ostree_signing.pub"
gpg --armor --export-secret-key builder@immutable.local > "$KEY_DIR/ostree_signing.key"

echo "[+] Enabling GPG signing for repo..."
sudo ostree --repo="$REPO" config set core.gpgsign true
sudo ostree --repo="$REPO" config set gpg-verify true
sudo ostree --repo="$REPO" config set remote.origin.gpg-verify true

echo "[✓] GPG setup complete. Public key stored in keys/ostree_signing.pub"
