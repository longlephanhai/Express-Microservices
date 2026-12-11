output "endpoint" {
  description = "RDS connection endpoint (host:port)"
  value       = aws_db_instance.mysql.endpoint
}

output "address" {
  description = "RDS hostname"
  value       = aws_db_instance.mysql.address
}

output "port" {
  description = "RDS port"
  value       = aws_db_instance.mysql.port
}

output "identifier" {
  description = "RDS instance identifier"
  value       = aws_db_instance.mysql.identifier
}

output "multi_az" {
  description = "Whether Multi-AZ failover is enabled"
  value       = aws_db_instance.mysql.multi_az
}

