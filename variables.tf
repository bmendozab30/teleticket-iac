# -----------------------------------------------------------------------------
# General / Etiquetado
# -----------------------------------------------------------------------------

variable "project_name" {
  description = "Nombre base del proyecto usado para prefijos y etiquetas"
  type        = string
  default     = "teleticket-iac"
}

variable "environment" {
  description = "Entorno de despliegue (dev o prod)"
  type        = string
  default     = "dev"

  validation {
    condition     = contains(["dev", "prod"], var.environment)
    error_message = "La variable environment debe ser 'dev' o 'prod'."
  }
}

variable "aws_region" {
  description = "Region AWS obligatoria (us-east-1 requerida por WAFv2 scope CLOUDFRONT)"
  type        = string
  default     = "us-east-1"

  validation {
    condition     = var.aws_region == "us-east-1"
    error_message = "La arquitectura Teleticket requiere desplegarse en 'us-east-1' para AWS WAFv2 CLOUDFRONT."
  }
}

# -----------------------------------------------------------------------------
# Red — modules/network
# -----------------------------------------------------------------------------

variable "vpc_cidr" {
  description = "Bloque CIDR principal de la VPC"
  type        = string
  default     = "10.10.0.0/16"
}

variable "availability_zones" {
  description = "Zonas de disponibilidad Multi-AZ en us-east-1"
  type        = list(string)
  default     = ["us-east-1a", "us-east-1b"]

  validation {
    condition     = length(var.availability_zones) == 2
    error_message = "Se requieren exactamente 2 zonas de disponibilidad para la topologia Multi-AZ."
  }
}

variable "public_subnet_cidrs" {
  description = "CIDRs de subredes publicas (solo NAT Gateway e Internet Gateway)"
  type        = list(string)
  default     = ["10.10.1.0/24", "10.10.2.0/24"]

  validation {
    condition     = length(var.public_subnet_cidrs) == 2
    error_message = "Se requieren exactamente 2 subredes publicas."
  }
}

variable "private_app_subnet_cidrs" {
  description = "CIDRs de subredes privadas de aplicacion (Lambdas transaccionales)"
  type        = list(string)
  default     = ["10.10.11.0/24", "10.10.12.0/24"]

  validation {
    condition     = length(var.private_app_subnet_cidrs) == 2
    error_message = "Se requieren exactamente 2 subredes privadas de aplicacion."
  }
}

variable "private_data_subnet_cidrs" {
  description = "CIDRs de subredes privadas de datos (ElastiCache Redis y VPC Endpoints)"
  type        = list(string)
  default     = ["10.10.21.0/24", "10.10.22.0/24"]

  validation {
    condition     = length(var.private_data_subnet_cidrs) == 2
    error_message = "Se requieren exactamente 2 subredes privadas de datos."
  }
}

variable "single_nat_gateway" {
  description = "Si es true crea 1 NAT Gateway (FinOps dev); si es false crea 1 NAT Gateway por AZ (HA prod)"
  type        = bool
  default     = true
}

# -----------------------------------------------------------------------------
# Capa Edge — modules/edge
# -----------------------------------------------------------------------------

variable "waf_rate_limit" {
  description = "Limite de peticiones por IP en ventana de 5 minutos en AWS WAFv2"
  type        = number
  default     = 1000

  validation {
    condition     = var.waf_rate_limit >= 100
    error_message = "AWS WAFv2 requiere un rate limit minimo de 100 peticiones."
  }
}

variable "api_throttling_burst_limit" {
  description = "Limite de rafaga (burst) en el stage de API Gateway REST"
  type        = number
  default     = 200
}

variable "api_throttling_rate_limit" {
  description = "Limite sostenido de peticiones por segundo en API Gateway REST"
  type        = number
  default     = 500
}

variable "cloudfront_price_class" {
  description = "Clase de precio de CloudFront para optimizar costos FinOps"
  type        = string
  default     = "PriceClass_100"

  validation {
    condition     = contains(["PriceClass_100", "PriceClass_200", "PriceClass_All"], var.cloudfront_price_class)
    error_message = "cloudfront_price_class debe ser PriceClass_100, PriceClass_200 o PriceClass_All."
  }
}

# -----------------------------------------------------------------------------
# Computo Serverless — modules/compute
# -----------------------------------------------------------------------------

variable "lambda_runtime" {
  description = "Runtime Python para las funciones AWS Lambda"
  type        = string
  default     = "python3.12"
}

variable "lambda_reservar_memory_mb" {
  description = "Memoria asignada (MB) a Lambda reservar-compra"
  type        = number
  default     = 256
}

variable "lambda_reservar_timeout" {
  description = "Timeout en segundos para Lambda reservar-compra"
  type        = number
  default     = 15
}

variable "lambda_procesa_memory_mb" {
  description = "Memoria asignada (MB) a Lambda procesa-compra"
  type        = number
  default     = 512
}

variable "lambda_procesa_timeout" {
  description = "Timeout en segundos para Lambda procesa-compra"
  type        = number
  default     = 30
}

variable "lambda_procesa_reserved_concurrency" {
  description = "Concurrencia reservada para proteger pasarela de pagos y recursos aguas abajo"
  type        = number
  default     = 10

  validation {
    condition     = var.lambda_procesa_reserved_concurrency >= 1
    error_message = "lambda_procesa_reserved_concurrency debe ser al menos 1."
  }
}

variable "lambda_notif_memory_mb" {
  description = "Memoria asignada (MB) a Lambda notificaciones (fuera de VPC)"
  type        = number
  default     = 256
}

variable "lambda_notif_timeout" {
  description = "Timeout en segundos para Lambda notificaciones"
  type        = number
  default     = 15
}

# -----------------------------------------------------------------------------
# Datos y Colas Asincronas — modules/async_data
# -----------------------------------------------------------------------------

variable "redis_node_type" {
  description = "Tipo de nodo ElastiCache Redis (cache.t4g.micro en dev, mayor en prod)"
  type        = string
  default     = "cache.t4g.micro"
}

variable "redis_engine_version" {
  description = "Version del motor Redis en ElastiCache"
  type        = string
  default     = "7.1"
}

variable "redis_num_cache_clusters" {
  description = "Numero total de nodos en el grupo de replicacion Redis (2 = primario + 1 replica; 3 = primario + 2 replicas)"
  type        = number
  default     = 2

  validation {
    condition     = var.redis_num_cache_clusters >= 1 && var.redis_num_cache_clusters <= 6
    error_message = "ElastiCache Redis requiere entre 1 y 6 nodos."
  }
}

variable "redis_automatic_failover_enabled" {
  description = "Habilita failover automatico en ElastiCache Redis (requiere al menos 2 nodos)"
  type        = bool
  default     = true
}

variable "redis_multi_az_enabled" {
  description = "Habilita distribucion Multi-AZ en ElastiCache Redis (requiere automatic_failover_enabled = true)"
  type        = bool
  default     = true
}

variable "sqs_max_receive_count" {
  description = "Numero de intentos fallidos antes de mover mensajes a la DLQ"
  type        = number
  default     = 3

  validation {
    condition     = var.sqs_max_receive_count >= 1
    error_message = "sqs_max_receive_count debe ser mayor o igual a 1."
  }
}

variable "ses_sender_email" {
  description = "Direccion de correo base registrada en Amazon SES para envio de comprobantes"
  type        = string
  default     = "notificaciones@teleticket-demo.example.com"
}

# -----------------------------------------------------------------------------
# Seguridad y Observabilidad — modules/security_obs
# -----------------------------------------------------------------------------

variable "log_retention_days" {
  description = "Dias de retencion en CloudWatch Log Groups"
  type        = number
  default     = 30

  validation {
    condition     = var.log_retention_days >= 30
    error_message = "La retencion minima de logs requerida es de 30 dias."
  }
}

variable "kms_deletion_window_in_days" {
  description = "Ventana de espera (7-30 dias) antes de eliminar la clave KMS"
  type        = number
  default     = 7

  validation {
    condition     = var.kms_deletion_window_in_days >= 7 && var.kms_deletion_window_in_days <= 30
    error_message = "kms_deletion_window_in_days debe estar entre 7 y 30 dias."
  }
}

variable "payment_gateway_name" {
  description = "Identificador logico de la pasarela de pagos para Secrets Manager"
  type        = string
  default     = "niubiz-izipay"
}
