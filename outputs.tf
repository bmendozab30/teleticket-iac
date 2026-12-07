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

# Los outputs de red, seguridad, edge, computo y datos se habilitaran en las Fases 2 a 4.
