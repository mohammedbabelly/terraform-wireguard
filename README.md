# WireGuard VPN Server with Terraform

This Terraform configuration deploys a WireGuard VPN server on **AWS Lightsail** with a web-based management interface ([wg-easy](https://github.com/wg-easy/wg-easy) v15 behind an Nginx HTTPS proxy).

> The original EC2 version lives on the `main` branch. This branch (`lightsail`) uses Lightsail for a fixed, predictable monthly price.

## Features

- 🚀 **One-command deployment** of a WireGuard VPN server
- 🔧 **Web-based management** interface (wg-easy) over HTTPS
- 💰 **Fixed monthly price** — Lightsail plans include IPv4, SSD and a data transfer allowance
- 🔒 **Static IP** (free while attached) for a consistent endpoint
- 🛡️ **Firewall** limited to SSH, WireGuard (UDP 51820), HTTP and HTTPS
- 🌍 **Multi-region support** across Lightsail regions

## Prerequisites

1. **AWS account** with an IAM user/access key allowed to manage Lightsail (e.g. a policy granting `lightsail:*`)
2. **Terraform installed** (>= 1.0)
3. **SSH key pair** on your machine (Terraform uploads the public key for you)

### Install Terraform (if not installed)

**macOS:**
```bash
brew install terraform
```

**Ubuntu/Debian:**
```bash
wget -O- https://apt.releases.hashicorp.com/gpg | sudo gpg --dearmor -o /usr/share/keyrings/hashicorp-archive-keyring.gpg
echo "deb [signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com $(lsb_release -cs) main" | sudo tee /etc/apt/sources.list.d/hashicorp.list
sudo apt update && sudo apt install terraform
```

**Windows:**
Download from [terraform.io](https://www.terraform.io/downloads)

### Create an SSH Key

```bash
ssh-keygen -t rsa -b 4096 -f ~/.ssh/wireguard_lightsail
```

You will paste the contents of `~/.ssh/wireguard_lightsail.pub` into `terraform.tfvars`.

## Quick Start

### 1. Clone the Repository

```bash
git clone https://github.com/mohammedbabelly/terraform-wireguard.git
cd terraform-wireguard
git checkout lightsail
```

> ⚠️ **Use a separate folder from any EC2 deployment.** `terraform.tfstate` is git-ignored, so it is shared across branches in the same folder. Running this branch where the EC2 state lives would mix the two. Use a fresh clone or `git worktree add ../terraform-wireguard-lightsail lightsail`.

### 2. Configure Your Settings

```bash
cp terraform.tfvars.example terraform.tfvars
chmod 600 terraform.tfvars
```

Edit `terraform.tfvars`:

```hcl
aws_region     = "eu-central-1"                 # Lightsail region
aws_access_key = "your-aws-access-key"
aws_secret_key = "your-aws-secret-key"
bundle_id      = "nano_3_0"                     # Lightsail plan, see below
ssh_public_key = "ssh-rsa AAAA... you@host"     # contents of ~/.ssh/wireguard_lightsail.pub
instance_name  = "wireguard-lightsail"
```

`terraform.tfvars` is git-ignored. **Never commit your keys** — this repository is public.

### 3. Deploy

```bash
terraform init
terraform plan     # should show 5 resources to add, nothing to change or destroy
terraform apply
```

Resources created:
- `aws_lightsail_key_pair` — your SSH public key
- `aws_lightsail_instance` — Ubuntu 24.04, provisioned by `user_data.sh`
- `aws_lightsail_instance_public_ports` — firewall (22/tcp, 51820/udp, 80/tcp, 443/tcp)
- `aws_lightsail_static_ip` + `aws_lightsail_static_ip_attachment`

### 4. Access Your VPN

After deployment, wait ~3 minutes for `user_data.sh` to install Docker and start the containers. Check with:

```bash
ssh -i ~/.ssh/wireguard_lightsail ubuntu@YOUR_IP 'docker ps --format "{{.Names}} {{.Status}}"'
```

Then open the web UI at `https://YOUR_IP` (accept the self-signed certificate warning) and complete the wg-easy setup.

<img width="991" height="540" alt="Screenshot 2025-08-21 at 11 54 58" src="https://github.com/user-attachments/assets/c3fdb401-0990-45cc-8ab4-2450e7ad78ae" />

## Lightsail Plans and Cost

| `bundle_id` | vCPU / RAM | SSD | Transfer allowance | Price |
|---|---|---|---|---|
| `nano_3_0`  | 2 / 512 MB | 20 GB | ~1 TB/month | ~$5/month |
| `micro_3_0` | 2 / 1 GB   | 40 GB | ~2 TB/month | ~$7/month |
| `small_3_0` | 2 / 2 GB   | 60 GB | ~3 TB/month | ~$12/month |

- The price includes the public IPv4 address. The static IP is free while attached to an instance.
- Data transfer **in and out** counts toward the allowance; only **outbound** traffic above it is billed (~$0.09/GB in US/EU regions).
- With a full-tunnel client (`AllowedIPs = 0.0.0.0/0`), each GB you browse counts roughly twice (in from the internet, out to you).
- Check current plans and prices with `aws lightsail get-bundles` or the [Lightsail pricing page](https://aws.amazon.com/lightsail/pricing/).

## Use a Domain as the Endpoint (Recommended)

Point a DNS record (e.g. `vpn.example.com`) at the static IP and use it as the client endpoint instead of the raw IP. If you ever rebuild or move the server, you only update the DNS record — no client changes.

1. Create an **A record** `vpn.example.com` → static IP. On Cloudflare, set it to **DNS only** (grey cloud): WireGuard is UDP and cannot be proxied.
2. In the wg-easy web UI, set **Host** to `vpn.example.com` so downloaded configs use it.
3. In existing clients, change only the `Endpoint` line:
   ```ini
   Endpoint = vpn.example.com:51820
   ```

## Migrating from an Existing wg-easy Server

You can move to a new server **without reconfiguring clients**: copy the wg-easy data volume (server keys, clients, settings) to the new instance, then change only the client endpoint.

```bash
OLD="ssh -i ~/.ssh/old-key.pem ubuntu@OLD_IP"
NEW="ssh -i ~/.ssh/wireguard_lightsail ubuntu@NEW_IP"

# 1. Check the volume name on both (normally wireguard_etc_wireguard)
$OLD 'docker volume ls | grep etc_wireguard'
$NEW 'docker volume ls | grep etc_wireguard'

# 2. Back up from the old server (keep this file private, it contains private keys)
$OLD 'docker run --rm -v wireguard_etc_wireguard:/data:ro alpine tar czf - -C /data .' > ~/wg-easy-backup.tgz

# 3. Restore on the new server
$NEW 'cd ~/wireguard && docker-compose stop wg-easy'
$NEW 'docker run --rm -i -v wireguard_etc_wireguard:/data alpine sh -c "rm -rf /data/* && tar xzf - -C /data"' < ~/wg-easy-backup.tgz
$NEW 'cd ~/wireguard && docker-compose start wg-easy'

# 4. Verify: the public keys must match and all peers must be present
$OLD 'docker exec wg-easy wg show wg0 public-key'
$NEW 'docker exec wg-easy wg show wg0 public-key'
$NEW 'docker exec wg-easy wg show wg0 | grep -c peer'
```

Then switch the endpoint (DNS record and/or each client's `Endpoint` line). Move one client first to test, and keep the old server running until all clients are moved — clients on different servers cannot reach each other. The old server is your rollback: switch the endpoint back.

## WireGuard Client Setup

Get each client's config from the web UI (`https://YOUR_IP`): QR code for mobile, `.conf` download for desktop.

### 📱 Mobile (Android / iOS)
1. Install WireGuard from [Google Play](https://play.google.com/store/apps/details?id=com.wireguard.android) or the [App Store](https://apps.apple.com/us/app/wireguard/id1441195209)
2. Tap **"+"** / **"Add a tunnel"** → **Scan QR code** from the web UI
3. Name the tunnel and toggle it on

### 💻 Desktop (Windows / macOS / Linux)
1. Install WireGuard from [wireguard.com/install](https://www.wireguard.com/install/) (macOS: [Mac App Store](https://apps.apple.com/us/app/wireguard/id1451685025))
2. Download the client's `.conf` from the web UI
3. **Import tunnel(s) from file** and activate

## Managing Your VPN

### SSH to the Server
```bash
ssh -i ~/.ssh/wireguard_lightsail ubuntu@YOUR_IP
```

### View Logs
```bash
# On the server
cd ~/wireguard
docker-compose logs wg-easy
```

### Restrict SSH to Your IP
Edit the SSH `port_info` block in `main.tf`:
```hcl
port_info {
  protocol  = "tcp"
  from_port = 22
  to_port   = 22
  cidrs     = ["YOUR_IP/32"]
}
```

## Cleanup

```bash
terraform destroy
```

This deletes the instance, static IP, firewall rules and key pair. **Back up the wg-easy volume first** (see migration step 2) if you want to keep your keys and clients.

## Troubleshooting

**WireGuard not starting**
```bash
sudo tail -f /var/log/cloud-init-output.log
cd ~/wireguard && docker-compose logs wg-easy
```

**Can't access the web UI**
- Wait a few minutes after `apply` for provisioning to finish
- Check containers: `docker ps`
- Check the firewall: Lightsail console → instance → Networking

**Terraform permission errors**
Ensure your IAM user can manage Lightsail resources (`lightsail:*`).

## Security Considerations

- Set a strong web UI password during wg-easy setup
- Restrict SSH to known IPs
- Regularly update the Docker images
- Keep wg-easy backups private — they contain private keys

Happy VPN-ing! 🔐
