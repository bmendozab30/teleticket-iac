# =============================================================================
# Entorno DEV — Configuracion FinOps economica (sin sacrificar seguridad)
# =============================================================================

environment = "dev"
aws_region  = "us-east-1"

# Red: 1 NAT Gateway para reducir costos fijos en dev
single_nat_gateway = true

# Capa Edge
waf_rate_limit             = 1000
api_throttling_burst_limit = 200
api_throttling_rate_limit  = 500
cloudfront_price_class     = "PriceClass_100"

# Computo Serverless
lambda_reservar_memory_mb           = 256
lambda_reservar_timeout             = 15
lambda_procesa_memory_mb            = 512
lambda_procesa_timeout              = 30
lambda_procesa_reserved_concurrency = 10
lambda_notif_memory_mb              = 256
lambda_notif_timeout                = 15

# Datos y Colas: Redis cache.t4g.micro con 1 replica (2 nodos total = Multi-AZ)
redis_node_type                  = "cache.t4g.micro"
redis_engine_version             = "7.1"
redis_num_cache_clusters         = 2
redis_automatic_failover_enabled = true
redis_multi_az_enabled           = true
sqs_max_receive_count            = 3
ses_sender_email                 = "notificaciones-dev@teleticket-demo.example.com"

# Seguridad y Observabilidad
log_retention_days          = 30
kms_deletion_window_in_days = 7
payment_gateway_name        = "niubiz-izipay"
