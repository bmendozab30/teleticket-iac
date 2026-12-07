data "aws_caller_identity" "current" {}

locals {
  account_id = data.aws_caller_identity.current.account_id
}

# -----------------------------------------------------------------------------
# ElastiCache Redis Multi-AZ (Subredes privadas de datos, TLS + KMS + AuthToken)
# -----------------------------------------------------------------------------

resource "random_password" "redis_auth_token" {
  length  = 32
  special = false
}

resource "aws_elasticache_subnet_group" "redis" {
  name        = "${var.name_prefix}-redis-subnets"
  description = "Subredes privadas de datos Multi-AZ para ElastiCache Redis"
  subnet_ids  = var.private_data_subnet_ids

  tags = {
    Name = "${var.name_prefix}-redis-subnets"
  }
}

resource "aws_elasticache_replication_group" "redis" {
  replication_group_id       = "${var.name_prefix}-redis"
  description                = "Redis Multi-AZ para cola virtual y hold atomico de 10 minutos (cero sobreventa)"
  engine                     = "redis"
  engine_version             = var.redis_engine_version
  node_type                  = var.redis_node_type
  port                       = 6379
  parameter_group_name       = "default.redis7"
  num_cache_clusters         = var.redis_num_cache_clusters
  automatic_failover_enabled = var.redis_automatic_failover_enabled
  multi_az_enabled           = var.redis_multi_az_enabled
  auto_minor_version_upgrade = true
  subnet_group_name          = aws_elasticache_subnet_group.redis.name
  security_group_ids         = [var.redis_sg_id]
  at_rest_encryption_enabled = true
  kms_key_id                 = var.kms_key_arn
  transit_encryption_enabled = true
  auth_token                 = random_password.redis_auth_token.result
  snapshot_retention_limit   = var.environment == "prod" ? 7 : 0
  apply_immediately          = var.environment == "dev"

  tags = {
    Name = "${var.name_prefix}-redis"
    Tier = "private-data"
  }
}

# -----------------------------------------------------------------------------
# SQS FIFO de Ordenes (Deduplicacion + KMS) + DLQ tras 3 fallos
# -----------------------------------------------------------------------------

resource "aws_sqs_queue" "ordenes_dlq" {
  name                              = "${var.name_prefix}-ordenes-dlq.fifo"
  fifo_queue                        = true
  content_based_deduplication       = true
  message_retention_seconds         = 1209600
  kms_master_key_id                 = var.kms_key_arn
  kms_data_key_reuse_period_seconds = 300

  tags = {
    Name = "${var.name_prefix}-ordenes-dlq"
    Role = "dlq"
  }
}

resource "aws_sqs_queue" "ordenes" {
  name                              = "${var.name_prefix}-ordenes.fifo"
  fifo_queue                        = true
  content_based_deduplication       = true
  deduplication_scope               = "messageGroup"
  fifo_throughput_limit             = "perMessageGroupId"
  visibility_timeout_seconds        = 180
  message_retention_seconds         = 345600
  kms_master_key_id                 = var.kms_key_arn
  kms_data_key_reuse_period_seconds = 300

  redrive_policy = jsonencode({
    deadLetterTargetArn = aws_sqs_queue.ordenes_dlq.arn
    maxReceiveCount     = var.sqs_max_receive_count
  })

  tags = {
    Name = "${var.name_prefix}-ordenes-fifo"
  }
}

resource "aws_sqs_queue_redrive_allow_policy" "ordenes_dlq" {
  queue_url = aws_sqs_queue.ordenes_dlq.id

  redrive_allow_policy = jsonencode({
    redrivePermission = "byQueue"
    sourceQueueArns   = [aws_sqs_queue.ordenes.arn]
  })
}

resource "aws_sqs_queue_policy" "ordenes_tls" {
  queue_url = aws_sqs_queue.ordenes.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "DenyInsecureTransport"
        Effect    = "Deny"
        Principal = "*"
        Action    = "sqs:*"
        Resource  = aws_sqs_queue.ordenes.arn
        Condition = {
          Bool = {
            "aws:SecureTransport" = "false"
          }
        }
      },
    ]
  })
}

# -----------------------------------------------------------------------------
# SQS de Notificaciones (KMS) + DLQ tras 3 fallos
# -----------------------------------------------------------------------------

resource "aws_sqs_queue" "notificaciones_dlq" {
  name                              = "${var.name_prefix}-notificaciones-dlq"
  message_retention_seconds         = 1209600
  kms_master_key_id                 = var.kms_key_arn
  kms_data_key_reuse_period_seconds = 300

  tags = {
    Name = "${var.name_prefix}-notificaciones-dlq"
    Role = "dlq"
  }
}

resource "aws_sqs_queue" "notificaciones" {
  name                              = "${var.name_prefix}-notificaciones"
  visibility_timeout_seconds        = 90
  message_retention_seconds         = 345600
  kms_master_key_id                 = var.kms_key_arn
  kms_data_key_reuse_period_seconds = 300

  redrive_policy = jsonencode({
    deadLetterTargetArn = aws_sqs_queue.notificaciones_dlq.arn
    maxReceiveCount     = var.sqs_max_receive_count
  })

  tags = {
    Name = "${var.name_prefix}-notificaciones"
  }
}

resource "aws_sqs_queue_redrive_allow_policy" "notificaciones_dlq" {
  queue_url = aws_sqs_queue.notificaciones_dlq.id

  redrive_allow_policy = jsonencode({
    redrivePermission = "byQueue"
    sourceQueueArns   = [aws_sqs_queue.notificaciones.arn]
  })
}

resource "aws_sqs_queue_policy" "notificaciones_tls" {
  queue_url = aws_sqs_queue.notificaciones.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "DenyInsecureTransport"
        Effect    = "Deny"
        Principal = "*"
        Action    = "sqs:*"
        Resource  = aws_sqs_queue.notificaciones.arn
        Condition = {
          Bool = {
            "aws:SecureTransport" = "false"
          }
        }
      },
    ]
  })
}

# -----------------------------------------------------------------------------
# Amazon DynamoDB On-Demand + PITR + Cifrado KMS
# -----------------------------------------------------------------------------

resource "aws_dynamodb_table" "ordenes" {
  name                        = "${var.name_prefix}-ordenes"
  billing_mode                = "PAY_PER_REQUEST"
  hash_key                    = "order_id"
  deletion_protection_enabled = var.environment == "prod"

  attribute {
    name = "order_id"
    type = "S"
  }

  attribute {
    name = "user_id"
    type = "S"
  }

  global_secondary_index {
    name            = "user_id-index"
    hash_key        = "user_id"
    projection_type = "ALL"
  }

  point_in_time_recovery {
    enabled = true
  }

  server_side_encryption {
    enabled     = true
    kms_key_arn = var.kms_key_arn
  }

  tags = {
    Name = "${var.name_prefix}-ordenes"
  }
}

# -----------------------------------------------------------------------------
# S3 Privado de Plantillas HTML (PAB total + Versionado + KMS + Lifecycle)
# -----------------------------------------------------------------------------

resource "random_id" "plantillas_bucket" {
  byte_length = 4
}

resource "aws_s3_bucket" "plantillas" {
  # checkov:skip=CKV_AWS_18:Bucket interno de plantillas HTML leido unicamente por Lambda notificaciones; evita bucket de logs con ACLs
  # checkov:skip=CKV_AWS_144:Arquitectura single-region en us-east-1; plantillas HTML versionadas en repositorio Git
  # checkov:skip=CKV2_AWS_62:Bucket de lectura de plantillas HTML sin requerimientos de eventos S3
  bucket        = "${var.name_prefix}-plantillas-${random_id.plantillas_bucket.hex}"
  force_destroy = var.environment == "dev"

  tags = {
    Name = "${var.name_prefix}-plantillas-html"
  }
}

resource "aws_s3_bucket_ownership_controls" "plantillas" {
  bucket = aws_s3_bucket.plantillas.id

  rule {
    object_ownership = "BucketOwnerEnforced"
  }
}

resource "aws_s3_bucket_public_access_block" "plantillas" {
  bucket = aws_s3_bucket.plantillas.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_versioning" "plantillas" {
  bucket = aws_s3_bucket.plantillas.id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "plantillas" {
  bucket = aws_s3_bucket.plantillas.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm     = "aws:kms"
      kms_master_key_id = var.kms_key_arn
    }
    bucket_key_enabled = true
  }
}

resource "aws_s3_bucket_lifecycle_configuration" "plantillas" {
  bucket = aws_s3_bucket.plantillas.id

  rule {
    id     = "cleanup-noncurrent-and-multipart"
    status = "Enabled"

    filter {}

    abort_incomplete_multipart_upload {
      days_after_initiation = 7
    }

    noncurrent_version_expiration {
      noncurrent_days = 30
    }
  }

  depends_on = [aws_s3_bucket_versioning.plantillas]
}

resource "aws_s3_bucket_policy" "plantillas" {
  bucket = aws_s3_bucket.plantillas.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "DenyInsecureTransport"
        Effect    = "Deny"
        Principal = "*"
        Action    = "s3:*"
        Resource = [
          aws_s3_bucket.plantillas.arn,
          "${aws_s3_bucket.plantillas.arn}/*",
        ]
        Condition = {
          Bool = {
            "aws:SecureTransport" = "false"
          }
        }
      },
      {
        Sid    = "DenyCrossAccountAccess"
        Effect = "Deny"
        Principal = {
          AWS = "*"
        }
        Action = "s3:*"
        Resource = [
          aws_s3_bucket.plantillas.arn,
          "${aws_s3_bucket.plantillas.arn}/*",
        ]
        Condition = {
          StringNotEquals = {
            "aws:PrincipalAccount" = local.account_id
          }
        }
      },
    ]
  })

  depends_on = [aws_s3_bucket_public_access_block.plantillas]
}

# -----------------------------------------------------------------------------
# Amazon SES — Identidad de correo base (sin exigir dominio en Route 53)
# -----------------------------------------------------------------------------

resource "aws_ses_email_identity" "sender" {
  email = var.ses_sender_email
}
