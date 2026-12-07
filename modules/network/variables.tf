variable "name_prefix" {
  description = "Prefijo estandar de nombrado (ej. teleticket-iac-dev)"
  type        = string
}

variable "aws_region" {
  description = "Region AWS para construir los service_name de VPC Endpoints"
  type        = string
}

variable "vpc_cidr" {
  description = "Bloque CIDR principal de la VPC"
  type        = string
}

variable "availability_zones" {
  description = "Lista de 2 zonas de disponibilidad (Multi-AZ)"
  type        = list(string)
}

variable "public_subnet_cidrs" {
  description = "CIDRs de subredes publicas (NAT Gateway e IGW)"
  type        = list(string)
}

variable "private_app_subnet_cidrs" {
  description = "CIDRs de subredes privadas de aplicacion (Lambdas transaccionales)"
  type        = list(string)
}

variable "private_data_subnet_cidrs" {
  description = "CIDRs de subredes privadas de datos (Redis y VPC Endpoints)"
  type        = list(string)
}

variable "single_nat_gateway" {
  description = "true = 1 NAT Gateway (dev FinOps); false = 2 NAT Gateways Multi-AZ (prod)"
  type        = bool
}

variable "endpoints_sg_id" {
  description = "ID del Security Group sg-endpoints para VPC Interface Endpoints"
  type        = string
}

variable "flow_logs_kms_key_arn" {
  description = "ARN de la clave KMS para cifrar el CloudWatch Log Group de VPC Flow Logs"
  type        = string
}

variable "log_retention_days" {
  description = "Retencion en dias para los logs de VPC Flow Logs"
  type        = number
}
