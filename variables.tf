variable "aws_access_key" {
  description = "AWS access key ID"
  type        = string
  sensitive   = true
}

variable "aws_secret_key" {
  description = "AWS secret access key"
  type        = string
  sensitive   = true
}

# AWS Region - Terraform will prompt for this with descriptive options
variable "aws_region" {
  description = <<EOF
AWS region to deploy the WireGuard server (Lightsail regions only)

Available regions:
  us-east-1      - US East (N. Virginia 🇺🇸)
  us-east-2      - US East (Ohio 🇺🇸)
  us-west-2      - US West (Oregon 🇺🇸)
  ca-central-1   - Canada (Central 🇨🇦)
  eu-west-1      - Europe (Ireland 🇮🇪)
  eu-west-2      - Europe (London 🇬🇧)
  eu-west-3      - Europe (Paris 🇫🇷)
  eu-central-1   - Europe (Frankfurt 🇩🇪)
  eu-north-1     - Europe (Stockholm 🇸🇪)
  ap-south-1     - Asia Pacific (Mumbai 🇮🇳)
  ap-southeast-1 - Asia Pacific (Singapore 🇸🇬)
  ap-southeast-2 - Asia Pacific (Sydney 🇦🇺)
  ap-northeast-1 - Asia Pacific (Tokyo 🇯🇵)
  ap-northeast-2 - Asia Pacific (Seoul 🇰🇷)

Enter region code (e.g., eu-central-1)
EOF
  type = string

  validation {
    condition = contains([
      "us-east-1", "us-east-2", "us-west-2", "ca-central-1",
      "eu-west-1", "eu-west-2", "eu-west-3", "eu-central-1", "eu-north-1",
      "ap-south-1", "ap-southeast-1", "ap-southeast-2",
      "ap-northeast-1", "ap-northeast-2"
    ], var.aws_region)
    error_message = "Please select a valid Lightsail region from the list above."
  }
}

# Lightsail bundle (plan) - fixed monthly price incl. IPv4 and transfer allowance
variable "bundle_id" {
  description = <<EOF
Lightsail bundle (plan)

  nano_3_0   - 2 vCPU, 512MB RAM, 20GB SSD, ~1TB transfer  | ~$5/month
  micro_3_0  - 2 vCPU, 1GB RAM,   40GB SSD, ~2TB transfer  | ~$7/month
  small_3_0  - 2 vCPU, 2GB RAM,   60GB SSD, ~3TB transfer  | ~$12/month

Check current plans: aws lightsail get-bundles
EOF
  type    = string
  default = "nano_3_0"
}

# SSH public key contents (e.g. contents of ~/.ssh/wireguard_lightsail.pub)
variable "ssh_public_key" {
  description = "SSH public key to install on the instance (RSA, OpenSSH format)"
  type        = string
}

# Instance Name - Terraform will prompt for this
variable "instance_name" {
  description = "Name of the Lightsail instance (e.g., 'my-vpn-server')"
  type        = string

  validation {
    condition     = length(var.instance_name) > 0 && length(var.instance_name) <= 255
    error_message = "Instance name must be between 1 and 255 characters."
  }
}
