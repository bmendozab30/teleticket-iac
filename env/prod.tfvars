# =============================================================================
# Entorno PROD — Alta disponibilidad Multi-AZ para picos de 50,000+ usuarios
# =============================================================================

environment = "prod"
aws_region  = "us-east-1"

# Red: 2 NAT Gateways (1 por AZ en us-east-1a y us-east-1b)
single_nat_gateway = false

# Capa Edge
waf_rate_limit             = 2000
api_throttling_burst_limit = 2500
api_throttling_rate_limit  = 5000
cloudfront_price_class     = "PriceClass_100"

# Computo Serverless
lambda_reservar_memory_mb           = 512
lambda_reservar_timeout             = 15
lambda_procesa_memory_mb            = 1024
lambda_procesa_timeout              = 30
lambda_procesa_reserved_concurrency = 100
lambda_notif_memory_mb              = 256
lambda_notif_timeout                = 15

# Datos y Colas: Redis Multi-AZ completo (1 primario + 2 replicas)
redis_node_type                  = "cache.r6g.large"
redis_engine_version             = "7.1"
redis_num_cache_clusters         = 3
redis_automatic_failover_enabled = true
redis_multi_az_enabled           = true
sqs_max_receive_count            = 3
ses_sender_email                 = "notificaciones@teleticket-demo.example.com"

# Seguridad y Observabilidad
log_retention_days          = 30
kms_deletion_window_in_days = 30
payment_gateway_name        = "niubiz-izipay"
