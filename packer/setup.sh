#!/bin/bash
set -e

echo "=== Starting Packer provisioning ==="

# Update system
echo "Updating system packages..."
sudo yum update -y

# Install Docker
echo "Installing Docker..."
sudo yum install -y docker
sudo systemctl enable docker

# Install Docker Compose V2 (plugin, not standalone)
echo "Installing Docker Compose V2..."
sudo mkdir -p /usr/local/lib/docker/cli-plugins
sudo curl -SL https://github.com/docker/compose/releases/download/v2.24.5/docker-compose-linux-x86_64 -o /usr/local/lib/docker/cli-plugins/docker-compose
sudo chmod +x /usr/local/lib/docker/cli-plugins/docker-compose

# Install git
echo "Installing git..."
sudo yum install -y git

# Install CloudWatch agent
echo "Installing CloudWatch agent..."
cd /tmp
curl -O https://s3.amazonaws.com/amazoncloudwatch-agent/amazon_linux/amd64/latest/amazon-cloudwatch-agent.rpm
sudo rpm -U ./amazon-cloudwatch-agent.rpm
rm -f ./amazon-cloudwatch-agent.rpm

# Add ec2-user to docker group
sudo usermod -aG docker ec2-user

# Pre-pull common images to speed up first boot
echo "Pre-pulling Docker images..."
sudo systemctl start docker
sleep 5
sudo docker pull nginx:alpine
sudo docker pull golang:1.24-alpine

echo "=== Packer provisioning complete ==="
echo "Installed versions:"
docker --version
git --version
echo "CloudWatch agent installed"
