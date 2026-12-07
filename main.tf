locals {
  name_prefix = "${var.project_name}-${var.environment}"
}

# =============================================================================
# FASE 2 — Red (modules/network) y Seguridad / Observabilidad (modules/security_obs)
# =============================================================================

module "network" {
  source = "./modules/network"

  name_prefix               = local.name_prefix
  aws_region                = var.aws_region
  vpc_cidr                  = var.vpc_cidr
  availability_zones        = var.availability_zones
  public_subnet_cidrs       = var.public_subnet_cidrs
  private_app_subnet_cidrs  = var.private_app_subnet_cidrs
  private_data_subnet_cidrs = var.private_data_subnet_cidrs
  single_nat_gateway        = var.single_nat_gateway
  endpoints_sg_id           = module.security_obs.endpoints_sg_id
  flow_logs_kms_key_arn     = module.security_obs.kms_key_arn
  log_retention_days        = var.log_retention_days
}

module "security_obs" {
  source = "./modules/security_obs"

  name_prefix                 = local.name_prefix
  environment                 = var.environment
  vpc_id                      = module.network.vpc_id
  vpc_cidr                    = var.vpc_cidr
  kms_deletion_window_in_days = var.kms_deletion_window_in_days
  log_retention_days          = var.log_retention_days
  payment_gateway_name        = var.payment_gateway_name
}

# =============================================================================
# FASE 4 — Datos y Colas Asincronas (modules/async_data)
# =============================================================================

module "async_data" {
  source = "./modules/async_data"

  name_prefix                      = local.name_prefix
  environment                      = var.environment
  private_data_subnet_ids          = module.network.private_data_subnet_ids
  redis_sg_id                      = module.security_obs.redis_sg_id
  kms_key_arn                      = module.security_obs.kms_key_arn
  redis_node_type                  = var.redis_node_type
  redis_engine_version             = var.redis_engine_version
  redis_num_cache_clusters         = var.redis_num_cache_clusters
  redis_automatic_failover_enabled = var.redis_automatic_failover_enabled
  redis_multi_az_enabled           = var.redis_multi_az_enabled
  sqs_max_receive_count            = var.sqs_max_receive_count
  ses_sender_email                 = var.ses_sender_email
}

# =============================================================================
# FASE 3 — Computo Serverless (modules/compute) y Capa Edge (modules/edge)
# =============================================================================

module "compute" {
  source = "./modules/compute"

  name_prefix                          = local.name_prefix
  environment                          = var.environment
  lambda_runtime                       = var.lambda_runtime
  private_app_subnet_ids               = module.network.private_app_subnet_ids
  lambda_sg_id                         = module.security_obs.lambda_sg_id
  kms_key_arn                          = module.security_obs.kms_key_arn
  lambda_reservar_role_arn             = module.security_obs.lambda_reservar_role_arn
  lambda_procesa_role_arn              = module.security_obs.lambda_procesa_role_arn
  lambda_notificaciones_role_arn       = module.security_obs.lambda_notificaciones_role_arn
  lambda_reservar_log_group_name       = module.security_obs.lambda_reservar_log_group_name
  lambda_procesa_log_group_name        = module.security_obs.lambda_procesa_log_group_name
  lambda_notificaciones_log_group_name = module.security_obs.lambda_notificaciones_log_group_name
  payment_gateway_secret_arn           = module.security_obs.payment_gateway_secret_arn
  lambda_reservar_memory_mb            = var.lambda_reservar_memory_mb
  lambda_reservar_timeout              = var.lambda_reservar_timeout
  lambda_procesa_memory_mb             = var.lambda_procesa_memory_mb
  lambda_procesa_timeout               = var.lambda_procesa_timeout
  lambda_procesa_reserved_concurrency  = var.lambda_procesa_reserved_concurrency
  lambda_notif_memory_mb               = var.lambda_notif_memory_mb
  lambda_notif_timeout                 = var.lambda_notif_timeout
  ses_sender_email                     = var.ses_sender_email
  redis_endpoint                       = module.async_data.redis_primary_endpoint_address
  ordenes_queue_url                    = module.async_data.ordenes_queue_url
  ordenes_queue_arn                    = module.async_data.ordenes_queue_arn
  notificaciones_queue_url             = module.async_data.notificaciones_queue_url
  notificaciones_queue_arn             = module.async_data.notificaciones_queue_arn
  dynamodb_table_name                  = module.async_data.dynamodb_table_name
  plantillas_bucket_name               = module.async_data.plantillas_bucket_name
}

module "edge" {
  source = "./modules/edge"

  name_prefix                = local.name_prefix
  environment                = var.environment
  kms_key_arn                = module.security_obs.kms_key_arn
  log_retention_days         = var.log_retention_days
  api_gateway_log_group_arn  = module.security_obs.api_gateway_log_group_arn
  waf_rate_limit             = var.waf_rate_limit
  api_throttling_burst_limit = var.api_throttling_burst_limit
  api_throttling_rate_limit  = var.api_throttling_rate_limit
  cloudfront_price_class     = var.cloudfront_price_class
  reservar_lambda_invoke_arn = module.compute.reservar_lambda_invoke_arn
  reservar_lambda_name       = module.compute.reservar_lambda_name
}
