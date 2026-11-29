#!/usr/bin/env bash
# One-time hardening of a fresh Ubuntu 24.04 server (guide v1.14 section 4).
# Run by the «server» workflow as root over SSH. Safe to run again.
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive

apt-get update -q
apt-get install -yq docker.io docker-compose-v2 ufw fail2ban unattended-upgrades ca-certificates curl
systemctl enable --now docker

# Security updates on their own.
dpkg-reconfigure -f noninteractive unattended-upgrades

# Firewall: SSH and the website only.
ufw default deny incoming
ufw default allow outgoing
ufw allow 22/tcp
ufw allow 80/tcp
ufw allow 443/tcp
ufw --force enable

# Ban repeated failed SSH logins.
systemctl enable --now fail2ban

# Keys only: no more passwords over SSH (the workflow already logs in with a key).
cat > /etc/ssh/sshd_config.d/99-noon.conf <<'CONF'
PasswordAuthentication no
KbdInteractiveAuthentication no
PermitRootLogin prohibit-password
CONF
systemctl reload ssh || systemctl reload sshd || true

mkdir -p /opt/noon/app /opt/noon/secrets
chmod 700 /opt/noon/secrets
echo "setup done"
