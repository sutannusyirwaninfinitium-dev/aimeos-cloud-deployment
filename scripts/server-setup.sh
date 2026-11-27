#!/usr/bin/env bash
# Jalankan SEKALI di EC2 Ubuntu 22.04/24.04:  bash server-setup.sh
set -euo pipefail

sudo apt-get update
sudo apt-get install -y ca-certificates curl ufw
curl -fsSL https://get.docker.com | sudo sh
sudo usermod -aG docker "$USER"

# Swap 2 GB (penting untuk instance RAM kecil)
if ! swapon --show | grep -q /swapfile; then
  sudo fallocate -l 2G /swapfile && sudo chmod 600 /swapfile
  sudo mkswap /swapfile && sudo swapon /swapfile
  echo '/swapfile none swap sw 0 0' | sudo tee -a /etc/fstab
fi

# Firewall host (catatan: port yang dipublish Docker tidak lewat UFW,
# jadi hanya publish port yang memang perlu - lihat docker-compose.yml)
sudo ufw allow OpenSSH
sudo ufw allow 80/tcp
sudo ufw allow 443/tcp
sudo ufw --force enable

sudo mkdir -p /opt/aimeos && sudo chown "$USER":"$USER" /opt/aimeos
echo "Selesai. Logout lalu login lagi agar grup docker aktif."
