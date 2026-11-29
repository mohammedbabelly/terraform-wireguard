output "wireguard_public_ip" {
  description = "Public IP address of the WireGuard server"
  value       = aws_lightsail_static_ip.wireguard_ip.ip_address
}

# Updated for HTTPS access
output "wireguard_web_ui_https_url" {
  description = "HTTPS URL to access the WireGuard web interface (recommended)"
  value       = "https://${aws_lightsail_static_ip.wireguard_ip.ip_address}"
}

# HTTP URL (redirects to HTTPS)
output "wireguard_web_ui_http_url" {
  description = "HTTP URL (automatically redirects to HTTPS)"
  value       = "http://${aws_lightsail_static_ip.wireguard_ip.ip_address}"
}

# VPN server endpoint
output "wireguard_vpn_endpoint" {
  description = "WireGuard VPN server endpoint (for client configuration)"
  value       = "${aws_lightsail_static_ip.wireguard_ip.ip_address}:51820"
}

# Output SSH connection command
output "ssh_connection_command" {
  description = "SSH command to connect to the server (use the private key matching ssh_public_key)"
  value       = "ssh -i <private-key> ubuntu@${aws_lightsail_static_ip.wireguard_ip.ip_address}"
}

output "deployed_region" {
  description = "AWS region where the server was deployed"
  value       = var.aws_region
}

output "instance_name" {
  description = "Lightsail instance name"
  value       = aws_lightsail_instance.wireguard_server.name
}

# SSL Certificate info
output "ssl_certificate_info" {
  description = "SSL certificate information"
  value       = "Self-signed certificate - click 'Advanced' → 'Proceed to site' in browser to accept"
}

# Quick setup instructions
output "setup_instructions" {
  description = "Quick setup instructions"
  value       = <<EOT
🚀 WireGuard Server Ready!

1. Web UI (HTTPS): https://${aws_lightsail_static_ip.wireguard_ip.ip_address}
   - Accept the self-signed certificate warning
   - Create your VPN clients

2. VPN Endpoint: ${aws_lightsail_static_ip.wireguard_ip.ip_address}:51820
   - Use this in your WireGuard client apps

3. SSH Access: ssh -i <private-key> ubuntu@${aws_lightsail_static_ip.wireguard_ip.ip_address}

Note: Allow 2-3 minutes for the server to fully initialize after deployment.
EOT
}
