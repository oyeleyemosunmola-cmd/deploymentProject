output "public_ip" {
  description = "Public IP address of the EC2 instance"
  value       = aws_instance.hello_svc.public_ip
}

output "public_dns" {
  description = "Public DNS name of the EC2 instance"
  value       = aws_instance.hello_svc.public_dns
}

output "http_url" {
  description = "HTTP URL (will redirect to HTTPS)"
  value       = "http://${aws_instance.hello_svc.public_dns}/hello"
}

output "https_url" {
  description = "HTTPS URL"
  value       = "https://${aws_instance.hello_svc.public_dns}/hello"
}

output "cloudwatch_log_group" {
  description = "CloudWatch log group name"
  value       = aws_cloudwatch_log_group.hello_svc.name
}

output "ssh_command" {
  description = "SSH command to connect to the instance"
  value       = var.ssh_key_name != "" ? "ssh -i ~/.ssh/${var.ssh_key_name}.pem ec2-user@${aws_instance.hello_svc.public_ip}" : "SSH key not configured"
}
