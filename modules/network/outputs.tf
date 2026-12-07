output "vpc_id" {
  description = "ID de la VPC principal"
  value       = aws_vpc.main.id
}

output "vpc_cidr_block" {
  description = "CIDR de la VPC principal"
  value       = aws_vpc.main.cidr_block
}

output "public_subnet_ids" {
  description = "IDs de las subredes publicas"
  value       = aws_subnet.public[*].id
}

output "private_app_subnet_ids" {
  description = "IDs de las subredes privadas de aplicacion (Lambdas)"
  value       = aws_subnet.private_app[*].id
}

output "private_data_subnet_ids" {
  description = "IDs de las subredes privadas de datos (Redis y Endpoints)"
  value       = aws_subnet.private_data[*].id
}

output "nat_gateway_ids" {
  description = "IDs de los NAT Gateways desplegados (1 en dev, 2 en prod)"
  value       = aws_nat_gateway.main[*].id
}

output "nat_gateway_public_ips" {
  description = "IPs publicas Elastic IP de salida de los NAT Gateways"
  value       = aws_eip.nat[*].public_ip
}

output "s3_vpc_endpoint_id" {
  description = "ID del VPC Gateway Endpoint para S3"
  value       = aws_vpc_endpoint.s3.id
}

output "dynamodb_vpc_endpoint_id" {
  description = "ID del VPC Gateway Endpoint para DynamoDB"
  value       = aws_vpc_endpoint.dynamodb.id
}

output "sqs_vpc_endpoint_id" {
  description = "ID del VPC Interface Endpoint para SQS"
  value       = aws_vpc_endpoint.sqs.id
}

output "secretsmanager_vpc_endpoint_id" {
  description = "ID del VPC Interface Endpoint para Secrets Manager"
  value       = aws_vpc_endpoint.secretsmanager.id
}

output "vpc_flow_logs_log_group_name" {
  description = "Nombre del CloudWatch Log Group de VPC Flow Logs"
  value       = aws_cloudwatch_log_group.vpc_flow_logs.name
}
