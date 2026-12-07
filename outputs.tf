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

# Los outputs de edge, computo y datos se habilitaran en las Fases 3 y 4.
