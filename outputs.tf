output "project_name" {
  description = "Nombre del proyecto IaC"
  value       = var.project_name
}

output "environment" {
  description = "Entorno activo de despliegue"
  value       = var.environment
}

output "aws_region" {
  description = "Region AWS configurada"
  value       = var.aws_region
}

output "name_prefix" {
  description = "Prefijo estandar utilizado en el nombrado de recursos"
  value       = local.name_prefix
}

# -----------------------------------------------------------------------------
# FASE 2 — Red (modules/network)
# -----------------------------------------------------------------------------

output "vpc_id" {
  description = "ID de la VPC principal Multi-AZ"
  value       = module.network.vpc_id
}

output "public_subnet_ids" {
  description = "IDs de las subredes publicas"
  value       = module.network.public_subnet_ids
}

output "private_app_subnet_ids" {
  description = "IDs de las subredes privadas de aplicacion"
  value       = module.network.private_app_subnet_ids
}

output "private_data_subnet_ids" {
  description = "IDs de las subredes privadas de datos"
  value       = module.network.private_data_subnet_ids
}

output "nat_gateway_ids" {
  description = "IDs de los NAT Gateways activos"
  value       = module.network.nat_gateway_ids
}

# -----------------------------------------------------------------------------
# FASE 2 — Seguridad y Observabilidad (modules/security_obs)
# -----------------------------------------------------------------------------

output "kms_key_arn" {
  description = "ARN de la clave KMS unificada"
  value       = module.security_obs.kms_key_arn
}

output "payment_gateway_secret_arn" {
  description = "ARN del secreto de credenciales de pasarela de pagos en Secrets Manager"
  value       = module.security_obs.payment_gateway_secret_arn
}

output "security_group_ids" {
  description = "Mapa de Security Groups encadenados (lambda, redis y endpoints)"
  value = {
    lambda    = module.security_obs.lambda_sg_id
    redis     = module.security_obs.redis_sg_id
    endpoints = module.security_obs.endpoints_sg_id
  }
}

output "dlq_alarm_arns" {
  description = "ARNs de alarmas CloudWatch configuradas sobre las DLQ"
  value = {
    ordenes        = module.security_obs.ordenes_dlq_alarm_arn
    notificaciones = module.security_obs.notificaciones_dlq_alarm_arn
  }
}

# -----------------------------------------------------------------------------
# FASE 3 — Capa Edge (modules/edge) y Computo Serverless (modules/compute)
# -----------------------------------------------------------------------------

output "cloudfront_domain_name" {
  description = "Dominio HTTPS de entrada en CloudFront"
  value       = module.edge.cloudfront_domain_name
}

output "frontend_bucket_name" {
  description = "Nombre del bucket S3 privado de frontend y sala de espera"
  value       = module.edge.frontend_bucket_name
}

output "waf_web_acl_arn" {
  description = "ARN del Web ACL de AWS WAFv2 (CLOUDFRONT)"
  value       = module.edge.waf_web_acl_arn
}

output "api_gateway_invoke_url" {
  description = "URL del stage activo en API Gateway REST"
  value       = module.edge.api_gateway_invoke_url
}

output "cognito_user_pool_id" {
  description = "ID del User Pool de Amazon Cognito (JWT)"
  value       = module.edge.cognito_user_pool_id
}

output "cognito_user_pool_client_id" {
  description = "ID del App Client de Amazon Cognito"
  value       = module.edge.cognito_user_pool_client_id
}

output "lambda_function_names" {
  description = "Nombres de las 3 funciones Lambda serverless"
  value = {
    reservar_compra = module.compute.reservar_lambda_name
    procesa_compra  = module.compute.procesa_lambda_name
    notificaciones  = module.compute.notificaciones_lambda_name
  }
}

# -----------------------------------------------------------------------------
# FASE 4 — Datos y Colas Asincronas (modules/async_data)
# -----------------------------------------------------------------------------

output "redis_primary_endpoint" {
  description = "Endpoint primario TLS de ElastiCache Redis Multi-AZ"
  value       = module.async_data.redis_primary_endpoint_address
}

output "redis_reader_endpoint" {
  description = "Endpoint de lectura TLS de ElastiCache Redis Multi-AZ"
  value       = module.async_data.redis_reader_endpoint_address
}

output "sqs_queue_urls" {
  description = "URLs de las colas SQS principales y Dead-Letter Queues"
  value = {
    ordenes_fifo       = module.async_data.ordenes_queue_url
    ordenes_dlq        = module.async_data.ordenes_dlq_url
    notificaciones     = module.async_data.notificaciones_queue_url
    notificaciones_dlq = module.async_data.notificaciones_dlq_url
  }
}

output "dynamodb_table_name" {
  description = "Nombre de la tabla DynamoDB On-Demand de ordenes confirmadas"
  value       = module.async_data.dynamodb_table_name
}

output "plantillas_bucket_name" {
  description = "Nombre del bucket S3 privado de plantillas HTML"
  value       = module.async_data.plantillas_bucket_name
}

output "ses_sender_identity_arn" {
  description = "ARN de la identidad de correo en Amazon SES"
  value       = module.async_data.ses_sender_identity_arn
}
