variable "name_prefix" {
  description = "Prefijo estandar de nombrado (ej. teleticket-iac-dev)"
  type        = string
}

variable "environment" {
  description = "Entorno de despliegue (dev o prod)"
  type        = string
}

variable "lambda_runtime" {
  description = "Runtime Python para las funciones Lambda"
  type        = string
}

variable "private_app_subnet_ids" {
  description = "Subredes privadas de aplicacion para Lambdas transaccionales"
  type        = list(string)
}

variable "lambda_sg_id" {
  description = "ID del Security Group sg-lambda"
  type        = string
}

variable "kms_key_arn" {
  description = "ARN de la clave KMS unificada para cifrado de variables de entorno"
  type        = string
}

variable "lambda_reservar_role_arn" {
  description = "ARN del rol IAM de minimo privilegio para reservar-compra"
  type        = string
}

variable "lambda_procesa_role_arn" {
  description = "ARN del rol IAM de minimo privilegio para procesa-compra"
  type        = string
}

variable "lambda_notificaciones_role_arn" {
  description = "ARN del rol IAM de minimo privilegio para notificaciones"
  type        = string
}

variable "lambda_reservar_log_group_name" {
  description = "Nombre del Log Group cifrado para reservar-compra"
  type        = string
}

variable "lambda_procesa_log_group_name" {
  description = "Nombre del Log Group cifrado para procesa-compra"
  type        = string
}

variable "lambda_notificaciones_log_group_name" {
  description = "Nombre del Log Group cifrado para notificaciones"
  type        = string
}

variable "payment_gateway_secret_arn" {
  description = "ARN del secreto de pasarela de pagos en Secrets Manager"
  type        = string
}

variable "lambda_reservar_memory_mb" {
  description = "Memoria (MB) para reservar-compra"
  type        = number
}

variable "lambda_reservar_timeout" {
  description = "Timeout (segundos) para reservar-compra"
  type        = number
}

variable "lambda_procesa_memory_mb" {
  description = "Memoria (MB) para procesa-compra"
  type        = number
}

variable "lambda_procesa_timeout" {
  description = "Timeout (segundos) para procesa-compra"
  type        = number
}

variable "lambda_procesa_reserved_concurrency" {
  description = "Concurrencia reservada para proteger la pasarela de pagos"
  type        = number
}

variable "lambda_notif_memory_mb" {
  description = "Memoria (MB) para notificaciones"
  type        = number
}

variable "lambda_notif_timeout" {
  description = "Timeout (segundos) para notificaciones"
  type        = number
}

variable "ses_sender_email" {
  description = "Correo remitente configurado para Amazon SES"
  type        = string
}

# Variables conectadas con modules/async_data (Fase 4)
variable "redis_endpoint" {
  description = "Endpoint primario TLS de ElastiCache Redis Multi-AZ"
  type        = string
}

variable "ordenes_queue_url" {
  description = "URL de la cola SQS FIFO de ordenes"
  type        = string
}

variable "ordenes_queue_arn" {
  description = "ARN de la cola SQS FIFO de ordenes para Event Source Mapping"
  type        = string
}

variable "notificaciones_queue_url" {
  description = "URL de la cola SQS de notificaciones"
  type        = string
}

variable "notificaciones_queue_arn" {
  description = "ARN de la cola SQS de notificaciones para Event Source Mapping"
  type        = string
}

variable "dynamodb_table_name" {
  description = "Nombre de la tabla DynamoDB de ordenes"
  type        = string
}

variable "plantillas_bucket_name" {
  description = "Nombre del bucket S3 privado de plantillas HTML"
  type        = string
}
