output "public_ip" {
  description = "IP public (Elastic IP) của VPS"
  value       = aws_eip.app.public_ip
}

output "public_dns" {
  value = aws_eip.app.public_dns
}

output "ssh_command" {
  description = "Lệnh SSH vào VPS"
  value       = "ssh -i ${var.private_key_path} ubuntu@${aws_eip.app.public_ip}"
}

output "app_url" {
  value = "http://${aws_eip.app.public_ip}"
}

output "grafana_url" {
  value = "http://${aws_eip.app.public_ip}:3000"
}
