variable "name_prefix" {
  description = "Prefijo estandar de nombrado (ej. teleticket-iac-dev)"
  type        = string
}

variable "environment" {
  description = "Entorno de despliegue (dev o prod)"
  type        = string
}

variable "vpc_id" {
  description = "ID de la VPC donde se crean los Security Groups encadenados"
  type        = string
}

variable "vpc_cidr" {
  description = "CIDR de la VPC"
  type        = string
}

variable "kms_deletion_window_in_days" {
  description = "Ventana de eliminacion (7-30 dias) de la clave KMS"
  type        = number
}

variable "log_retention_days" {
  description = "Dias de retencion en CloudWatch Log Groups"
  type        = number
}

variable "payment_gateway_name" {
  description = "Nombre logico de la pasarela de pagos para Secrets Manager"
  type        = string
}
