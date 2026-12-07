variable "name_prefix" {
  description = "Prefijo estandar de nombrado (ej. teleticket-iac-dev)"
  type        = string
}

variable "environment" {
  description = "Entorno de despliegue (dev o prod)"
  type        = string
}

variable "private_data_subnet_ids" {
  description = "Subredes privadas de datos (Multi-AZ) para ElastiCache Redis"
  type        = list(string)
}

variable "redis_sg_id" {
  description = "ID del Security Group sg-redis (TCP 6379 solo desde sg-lambda)"
  type        = string
}

variable "kms_key_arn" {
  description = "ARN de la clave KMS unificada para cifrado en reposo"
  type        = string
}

variable "redis_node_type" {
  description = "Tipo de nodo de ElastiCache Redis (cache.t4g.micro en dev, mayor en prod)"
  type        = string
}

variable "redis_engine_version" {
  description = "Version del motor Redis en ElastiCache"
  type        = string
}

variable "redis_num_cache_clusters" {
  description = "Numero total de nodos en el grupo de replicacion Redis"
  type        = number
}

variable "redis_automatic_failover_enabled" {
  description = "Habilita failover automatico en ElastiCache Redis"
  type        = bool
}

variable "redis_multi_az_enabled" {
  description = "Habilita despliegue Multi-AZ en ElastiCache Redis"
  type        = bool
}

variable "sqs_max_receive_count" {
  description = "Intentos fallidos antes de mover mensajes a la DLQ"
  type        = number
}

variable "ses_sender_email" {
  description = "Direccion de correo remitente registrada en Amazon SES"
  type        = string
}
