terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
  required_version = ">= 1.0"
}

provider "aws" {
  region     = var.aws_region
  access_key = var.aws_access_key
  secret_key = var.aws_secret_key
}

# SSH key pair (Lightsail key pairs are separate from EC2 key pairs)
resource "aws_lightsail_key_pair" "wireguard_key" {
  name       = "${var.instance_name}-key"
  public_key = var.ssh_public_key
}

# Lightsail instance (Ubuntu 24.04)
resource "aws_lightsail_instance" "wireguard_server" {
  name              = var.instance_name
  availability_zone = "${var.aws_region}a"
  blueprint_id      = "ubuntu_24_04"
  bundle_id         = var.bundle_id
  key_pair_name     = aws_lightsail_key_pair.wireguard_key.name

  user_data = templatefile("${path.module}/user_data.sh", {})

  tags = {
    Name = var.instance_name
  }
}

# Firewall (replaces Lightsail's default open ports)
resource "aws_lightsail_instance_public_ports" "wireguard_ports" {
  instance_name = aws_lightsail_instance.wireguard_server.name

  # SSH access
  port_info {
    protocol  = "tcp"
    from_port = 22
    to_port   = 22
    cidrs     = ["0.0.0.0/0"]
  }

  # WireGuard VPN port
  port_info {
    protocol  = "udp"
    from_port = 51820
    to_port   = 51820
    cidrs     = ["0.0.0.0/0"]
  }

  # HTTP (redirects to HTTPS)
  port_info {
    protocol  = "tcp"
    from_port = 80
    to_port   = 80
    cidrs     = ["0.0.0.0/0"]
  }

  # HTTPS (WireGuard Web UI)
  port_info {
    protocol  = "tcp"
    from_port = 443
    to_port   = 443
    cidrs     = ["0.0.0.0/0"]
  }
}

# Static IP for consistent public IP (free while attached)
resource "aws_lightsail_static_ip" "wireguard_ip" {
  name = "${var.instance_name}-ip"
}

resource "aws_lightsail_static_ip_attachment" "wireguard_ip" {
  static_ip_name = aws_lightsail_static_ip.wireguard_ip.name
  instance_name  = aws_lightsail_instance.wireguard_server.name
}
