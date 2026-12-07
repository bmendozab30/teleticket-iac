variable "name_prefix" {
  description = "Prefijo estandar de nombrado (ej. teleticket-iac-dev)"
  type        = string
}

variable "environment" {
  description = "Entorno de despliegue (dev o prod)"
  type        = string
}

variable "kms_key_arn" {
  description = "ARN de la clave KMS unificada para cifrado de S3 y WAF logs"
  type        = string
}

variable "log_retention_days" {
  description = "Retencion en dias para CloudWatch Log Group de AWS WAFv2"
  type        = number
}

variable "api_gateway_log_group_arn" {
  description = "ARN del CloudWatch Log Group cifrado para access logs de API Gateway"
  type        = string
}

variable "waf_rate_limit" {
  description = "Limite de peticiones por IP en ventana de 5 minutos en AWS WAFv2"
  type        = number
}

variable "api_throttling_burst_limit" {
  description = "Limite de rafaga (burst) en API Gateway REST"
  type        = number
}

variable "api_throttling_rate_limit" {
  description = "Limite sostenido de peticiones por segundo en API Gateway REST"
  type        = number
}

variable "cloudfront_price_class" {
  description = "Clase de precio FinOps para la distribucion CloudFront"
  type        = string
}

variable "reservar_lambda_invoke_arn" {
  description = "Invoke ARN de Lambda reservar-compra para integracion AWS_PROXY"
  type        = string
}

variable "reservar_lambda_name" {
  description = "Nombre de Lambda reservar-compra para permiso de invocacion"
  type        = string
}
