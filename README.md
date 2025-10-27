# Albion
Ubuntu Immutable OS (OSTree-based)
==================================

An immutable Ubuntu 24.04 LTS system that supports atomic upgrades and rollbacks via your own OSTree image server.

This repo includes all build scripts, configuration, and systemd automation to deploy and maintain it.

------------------------------------------------------------

1. Clone this repo
------------------
git clone https://github.com/YOURNAME/ubuntu-immutable.git
cd ubuntu-immutable

2. Build your immutable base image
----------------------------------
sudo ./build.sh

This:
- Builds a minimal Ubuntu LTS rootfs
- Installs packages from config/packages.txt
- Applies branding from config/overlay/
- Sanitizes /dev, /proc, /sys
- Commits to an OSTree repo at /srv/ostree/repo

3. Serve the repo
-----------------
sudo ./scripts/init_repo.sh
sudo ./scripts/publish_repo.sh

Your OSTree repository will be available at:
https://ostree.example.com/ostree/

4. Prepare client terminals
---------------------------
On a target system (or USB stick):
sudo ./scripts/setup_client.sh https://ostree.example.com/ostree
sudo reboot

It will boot into your immutable OS.

5. Deploy updates atomically
----------------------------
After updating the base image and re-committing:
sudo ./scripts/publish_repo.sh

Clients can pull updates with:
sudo ostree admin upgrade
sudo reboot

Roll back if needed:
sudo ostree admin rollback
sudo reboot

6. Create USB Image
-------------------
sudo ./scripts/make_usb_image.sh /dev/sdX

This writes the immutable base image to a USB stick (/dev/sdX) for deployment.

License
-------
