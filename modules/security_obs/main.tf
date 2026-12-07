data "aws_caller_identity" "current" {}
data "aws_region" "current" {}
data "aws_partition" "current" {}

locals {
  account_id = data.aws_caller_identity.current.account_id
  region     = data.aws_region.current.name
  partition  = data.aws_partition.current.partition

  ordenes_queue_name        = "${var.name_prefix}-ordenes.fifo"
  ordenes_dlq_name          = "${var.name_prefix}-ordenes-dlq.fifo"
  notificaciones_queue_name = "${var.name_prefix}-notificaciones"
  notificaciones_dlq_name   = "${var.name_prefix}-notificaciones-dlq"
  dynamodb_table_name       = "${var.name_prefix}-ordenes"
}

# -----------------------------------------------------------------------------
# Clave KMS unificada con rotacion automatica y politica para servicios AWS
# -----------------------------------------------------------------------------

resource "aws_kms_key" "main" {
  description             = "Clave KMS unificada para ${var.name_prefix} (S3, SQS, DynamoDB, Redis, Secrets Manager y CloudWatch)"
  deletion_window_in_days = var.kms_deletion_window_in_days
  enable_key_rotation     = true

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "EnableRootAccountPermissions"
        Effect = "Allow"
        Principal = {
          AWS = "arn:${local.partition}:iam::${local.account_id}:root"
        }
        Action   = "kms:*"
        Resource = "*"
      },
      {
        Sid    = "AllowCloudWatchLogsEncryption"
        Effect = "Allow"
        Principal = {
          Service = "logs.${local.region}.amazonaws.com"
        }
        Action = [
          "kms:Encrypt*",
          "kms:Decrypt*",
          "kms:ReEncrypt*",
          "kms:GenerateDataKey*",
          "kms:Describe*",
        ]
        Resource = "*"
        Condition = {
          ArnLike = {
            "kms:EncryptionContext:aws:logs:arn" = "arn:${local.partition}:logs:${local.region}:${local.account_id}:log-group:*"
          }
        }
      },
      {
        Sid    = "AllowAWSServicesEncryption"
        Effect = "Allow"
        Principal = {
          Service = [
            "s3.amazonaws.com",
            "sqs.amazonaws.com",
            "dynamodb.amazonaws.com",
            "elasticache.amazonaws.com",
            "secretsmanager.amazonaws.com",
            "sns.amazonaws.com",
            "cloudfront.amazonaws.com",
          ]
        }
        Action = [
          "kms:Encrypt",
          "kms:Decrypt",
          "kms:ReEncrypt*",
          "kms:GenerateDataKey*",
          "kms:CreateGrant",
          "kms:DescribeKey",
        ]
        Resource = "*"
        Condition = {
          StringEquals = {
            "aws:SourceAccount" = local.account_id
          }
        }
      },
    ]
  })

  tags = {
    Name = "${var.name_prefix}-kms"
  }
}

resource "aws_kms_alias" "main" {
  name          = "alias/${var.name_prefix}"
  target_key_id = aws_kms_key.main.key_id
}

# -----------------------------------------------------------------------------
# Secrets Manager — Llaves de pasarela de pagos (Niubiz / Izipay)
# -----------------------------------------------------------------------------

resource "aws_secretsmanager_secret" "payment_gateway" {
  # checkov:skip=CKV2_AWS_57:Pasarela externa (Niubiz/Izipay) no soporta rotacion automatica nativa via Lambda
  name                    = "${var.name_prefix}/${var.payment_gateway_name}/credentials"
  description             = "Credenciales API de pasarela de pagos (${var.payment_gateway_name}) consumidas por Lambda procesa-compra"
  kms_key_id              = aws_kms_key.main.arn
  recovery_window_in_days = var.environment == "prod" ? 30 : 7

  tags = {
    Name = "${var.name_prefix}-payment-gateway-secret"
  }
}

# -----------------------------------------------------------------------------
# CloudWatch Log Groups cifrados con KMS (retencion de 30 dias)
# -----------------------------------------------------------------------------

resource "aws_cloudwatch_log_group" "lambda_reservar" {
  # checkov:skip=CKV_AWS_338:Retencion de 30 dias definida por politica FinOps del proyecto
  name              = "/aws/lambda/${var.name_prefix}-reservar-compra"
  retention_in_days = var.log_retention_days
  kms_key_id        = aws_kms_key.main.arn

  tags = {
    Name = "${var.name_prefix}-logs-reservar-compra"
  }
}

resource "aws_cloudwatch_log_group" "lambda_procesa" {
  # checkov:skip=CKV_AWS_338:Retencion de 30 dias definida por politica FinOps del proyecto
  name              = "/aws/lambda/${var.name_prefix}-procesa-compra"
  retention_in_days = var.log_retention_days
  kms_key_id        = aws_kms_key.main.arn

  tags = {
    Name = "${var.name_prefix}-logs-procesa-compra"
  }
}

resource "aws_cloudwatch_log_group" "lambda_notificaciones" {
  # checkov:skip=CKV_AWS_338:Retencion de 30 dias definida por politica FinOps del proyecto
  name              = "/aws/lambda/${var.name_prefix}-notificaciones"
  retention_in_days = var.log_retention_days
  kms_key_id        = aws_kms_key.main.arn

  tags = {
    Name = "${var.name_prefix}-logs-notificaciones"
  }
}

resource "aws_cloudwatch_log_group" "api_gateway" {
  # checkov:skip=CKV_AWS_338:Retencion de 30 dias definida por politica FinOps del proyecto
  name              = "/aws/apigateway/${var.name_prefix}"
  retention_in_days = var.log_retention_days
  kms_key_id        = aws_kms_key.main.arn

  tags = {
    Name = "${var.name_prefix}-logs-api-gateway"
  }
}

# -----------------------------------------------------------------------------
# CloudWatch Alarms sobre Dead-Letter Queues (Ordenes y Notificaciones)
# -----------------------------------------------------------------------------

resource "aws_cloudwatch_metric_alarm" "ordenes_dlq_messages" {
  alarm_name          = "${var.name_prefix}-ordenes-dlq-messages"
  alarm_description   = "Alerta critica: existen ordenes fallidas tras 3 reintentos en la DLQ de ordenes"
  namespace           = "AWS/SQS"
  metric_name         = "ApproximateNumberOfMessagesVisible"
  statistic           = "Sum"
  period              = 60
  evaluation_periods  = 1
  threshold           = 0
  comparison_operator = "GreaterThanThreshold"
  treat_missing_data  = "notBreaching"

  dimensions = {
    QueueName = local.ordenes_dlq_name
  }

  tags = {
    Name = "${var.name_prefix}-alarm-ordenes-dlq"
  }
}

resource "aws_cloudwatch_metric_alarm" "notificaciones_dlq_messages" {
  alarm_name          = "${var.name_prefix}-notificaciones-dlq-messages"
  alarm_description   = "Alerta: existen notificaciones fallidas tras 3 reintentos en la DLQ de notificaciones"
  namespace           = "AWS/SQS"
  metric_name         = "ApproximateNumberOfMessagesVisible"
  statistic           = "Sum"
  period              = 60
  evaluation_periods  = 1
  threshold           = 0
  comparison_operator = "GreaterThanThreshold"
  treat_missing_data  = "notBreaching"

  dimensions = {
    QueueName = local.notificaciones_dlq_name
  }

  tags = {
    Name = "${var.name_prefix}-alarm-notificaciones-dlq"
  }
}

# -----------------------------------------------------------------------------
# Roles IAM de minimo privilegio (1 rol dedicado por funcion Lambda)
# -----------------------------------------------------------------------------

data "aws_iam_policy_document" "lambda_assume_role" {
  statement {
    sid     = "AllowLambdaAssumeRole"
    effect  = "Allow"
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["lambda.amazonaws.com"]
    }
  }
}

# --- Rol 1: Lambda reservar-compra (en VPC privada de aplicacion) ---

resource "aws_iam_role" "lambda_reservar" {
  name               = "${var.name_prefix}-reservar-compra-role"
  assume_role_policy = data.aws_iam_policy_document.lambda_assume_role.json

  tags = {
    Name = "${var.name_prefix}-reservar-compra-role"
  }
}

resource "aws_iam_role_policy_attachment" "lambda_reservar_vpc" {
  role       = aws_iam_role.lambda_reservar.name
  policy_arn = "arn:${local.partition}:iam::aws:policy/service-role/AWSLambdaVPCAccessExecutionRole"
}

data "aws_iam_policy_document" "lambda_reservar_policy" {
  statement {
    sid    = "AllowCloudWatchLogs"
    effect = "Allow"
    actions = [
      "logs:CreateLogStream",
      "logs:PutLogEvents",
    ]
    resources = [
      aws_cloudwatch_log_group.lambda_reservar.arn,
      "${aws_cloudwatch_log_group.lambda_reservar.arn}:*",
    ]
  }

  statement {
    sid    = "AllowEnqueueOrdersFifo"
    effect = "Allow"
    actions = [
      "sqs:SendMessage",
      "sqs:GetQueueAttributes",
      "sqs:GetQueueUrl",
    ]
    resources = [
      "arn:${local.partition}:sqs:${local.region}:${local.account_id}:${local.ordenes_queue_name}",
    ]
  }

  statement {
    sid    = "AllowKMSForSQS"
    effect = "Allow"
    actions = [
      "kms:GenerateDataKey",
      "kms:Decrypt",
    ]
    resources = [aws_kms_key.main.arn]
  }
}

resource "aws_iam_role_policy" "lambda_reservar" {
  name   = "${var.name_prefix}-reservar-compra-policy"
  role   = aws_iam_role.lambda_reservar.id
  policy = data.aws_iam_policy_document.lambda_reservar_policy.json
}

# --- Rol 2: Lambda procesa-compra (en VPC privada de aplicacion) ---

resource "aws_iam_role" "lambda_procesa" {
  name               = "${var.name_prefix}-procesa-compra-role"
  assume_role_policy = data.aws_iam_policy_document.lambda_assume_role.json

  tags = {
    Name = "${var.name_prefix}-procesa-compra-role"
  }
}

resource "aws_iam_role_policy_attachment" "lambda_procesa_vpc" {
  role       = aws_iam_role.lambda_procesa.name
  policy_arn = "arn:${local.partition}:iam::aws:policy/service-role/AWSLambdaVPCAccessExecutionRole"
}

data "aws_iam_policy_document" "lambda_procesa_policy" {
  statement {
    sid    = "AllowCloudWatchLogs"
    effect = "Allow"
    actions = [
      "logs:CreateLogStream",
      "logs:PutLogEvents",
    ]
    resources = [
      aws_cloudwatch_log_group.lambda_procesa.arn,
      "${aws_cloudwatch_log_group.lambda_procesa.arn}:*",
    ]
  }

  statement {
    sid    = "AllowConsumeOrdersFifo"
    effect = "Allow"
    actions = [
      "sqs:ReceiveMessage",
      "sqs:DeleteMessage",
      "sqs:GetQueueAttributes",
      "sqs:ChangeMessageVisibility",
    ]
    resources = [
      "arn:${local.partition}:sqs:${local.region}:${local.account_id}:${local.ordenes_queue_name}",
    ]
  }

  statement {
    sid    = "AllowEnqueueNotifications"
    effect = "Allow"
    actions = [
      "sqs:SendMessage",
      "sqs:GetQueueAttributes",
      "sqs:GetQueueUrl",
    ]
    resources = [
      "arn:${local.partition}:sqs:${local.region}:${local.account_id}:${local.notificaciones_queue_name}",
    ]
  }

  statement {
    sid       = "AllowReadPaymentGatewaySecret"
    effect    = "Allow"
    actions   = ["secretsmanager:GetSecretValue"]
    resources = [aws_secretsmanager_secret.payment_gateway.arn]
  }

  statement {
    sid    = "AllowWriteConfirmedOrdersDynamoDB"
    effect = "Allow"
    actions = [
      "dynamodb:PutItem",
      "dynamodb:UpdateItem",
      "dynamodb:GetItem",
      "dynamodb:ConditionCheckItem",
    ]
    resources = [
      "arn:${local.partition}:dynamodb:${local.region}:${local.account_id}:table/${local.dynamodb_table_name}",
    ]
  }

  statement {
    sid    = "AllowKMSCryptoOperations"
    effect = "Allow"
    actions = [
      "kms:Decrypt",
      "kms:Encrypt",
      "kms:GenerateDataKey",
    ]
    resources = [aws_kms_key.main.arn]
  }
}

resource "aws_iam_role_policy" "lambda_procesa" {
  name   = "${var.name_prefix}-procesa-compra-policy"
  role   = aws_iam_role.lambda_procesa.id
  policy = data.aws_iam_policy_document.lambda_procesa_policy.json
}

# --- Rol 3: Lambda notificaciones (FUERA de VPC — sin permisos ENI/VPC) ---

resource "aws_iam_role" "lambda_notificaciones" {
  name               = "${var.name_prefix}-notificaciones-role"
  assume_role_policy = data.aws_iam_policy_document.lambda_assume_role.json

  tags = {
    Name = "${var.name_prefix}-notificaciones-role"
  }
}

data "aws_iam_policy_document" "lambda_notificaciones_policy" {
  statement {
    sid    = "AllowCloudWatchLogs"
    effect = "Allow"
    actions = [
      "logs:CreateLogStream",
      "logs:PutLogEvents",
    ]
    resources = [
      aws_cloudwatch_log_group.lambda_notificaciones.arn,
      "${aws_cloudwatch_log_group.lambda_notificaciones.arn}:*",
    ]
  }

  statement {
    sid    = "AllowConsumeNotificationsQueue"
    effect = "Allow"
    actions = [
      "sqs:ReceiveMessage",
      "sqs:DeleteMessage",
      "sqs:GetQueueAttributes",
      "sqs:ChangeMessageVisibility",
    ]
    resources = [
      "arn:${local.partition}:sqs:${local.region}:${local.account_id}:${local.notificaciones_queue_name}",
    ]
  }

  statement {
    sid       = "AllowReadHtmlTemplatesFromS3"
    effect    = "Allow"
    actions   = ["s3:GetObject"]
    resources = ["arn:${local.partition}:s3:::${var.name_prefix}-plantillas-*/*"]
  }

  statement {
    sid    = "AllowSendEmailViaSES"
    effect = "Allow"
    actions = [
      "ses:SendEmail",
      "ses:SendRawEmail",
    ]
    resources = ["arn:${local.partition}:ses:${local.region}:${local.account_id}:identity/*"]
  }

  statement {
    sid       = "AllowKMSDecrypt"
    effect    = "Allow"
    actions   = ["kms:Decrypt"]
    resources = [aws_kms_key.main.arn]
  }
}

resource "aws_iam_role_policy" "lambda_notificaciones" {
  name   = "${var.name_prefix}-notificaciones-policy"
  role   = aws_iam_role.lambda_notificaciones.id
  policy = data.aws_iam_policy_document.lambda_notificaciones_policy.json
}

# -----------------------------------------------------------------------------
# Security Groups encadenados (sg-lambda -> sg-redis:6379 y sg-endpoints:443)
# -----------------------------------------------------------------------------

resource "aws_security_group" "lambda" {
  # checkov:skip=CKV2_AWS_5:Adjunto a las funciones Lambda privadas en modules/compute
  name                   = "${var.name_prefix}-sg-lambda"
  description            = "Security Group para Lambdas transaccionales en subredes privadas de aplicacion"
  vpc_id                 = var.vpc_id
  revoke_rules_on_delete = true

  tags = {
    Name = "${var.name_prefix}-sg-lambda"
  }
}

resource "aws_security_group" "redis" {
  # checkov:skip=CKV2_AWS_5:Se adjunta a ElastiCache Redis Multi-AZ en Fase 4 (modules/async_data)
  name                   = "${var.name_prefix}-sg-redis"
  description            = "Security Group para ElastiCache Redis Multi-AZ en subredes privadas de datos"
  vpc_id                 = var.vpc_id
  revoke_rules_on_delete = true

  tags = {
    Name = "${var.name_prefix}-sg-redis"
  }
}

resource "aws_security_group" "endpoints" {
  # checkov:skip=CKV2_AWS_5:Adjunto a los VPC Interface Endpoints de SQS y Secrets Manager en modules/network
  name                   = "${var.name_prefix}-sg-endpoints"
  description            = "Security Group para VPC Interface Endpoints (SQS y Secrets Manager)"
  vpc_id                 = var.vpc_id
  revoke_rules_on_delete = true

  tags = {
    Name = "${var.name_prefix}-sg-endpoints"
  }
}

# Reglas de egreso estrictas para sg-lambda (solo TCP 6379 a Redis y HTTPS 443)
resource "aws_vpc_security_group_egress_rule" "lambda_to_redis" {
  security_group_id            = aws_security_group.lambda.id
  description                  = "Permite salida TCP 6379 TLS desde sg-lambda hacia sg-redis"
  ip_protocol                  = "tcp"
  from_port                    = 6379
  to_port                      = 6379
  referenced_security_group_id = aws_security_group.redis.id
}

resource "aws_vpc_security_group_egress_rule" "lambda_to_endpoints" {
  security_group_id            = aws_security_group.lambda.id
  description                  = "Permite salida HTTPS 443 desde sg-lambda hacia sg-endpoints (SQS y Secrets Manager)"
  ip_protocol                  = "tcp"
  from_port                    = 443
  to_port                      = 443
  referenced_security_group_id = aws_security_group.endpoints.id
}

resource "aws_vpc_security_group_egress_rule" "lambda_to_https_outbound" {
  security_group_id = aws_security_group.lambda.id
  description       = "Permite salida HTTPS 443 via NAT Gateway a pasarela de pagos y Gateway Endpoints DynamoDB/S3"
  ip_protocol       = "tcp"
  from_port         = 443
  to_port           = 443
  cidr_ipv4         = "0.0.0.0/0"
}

# Regla de ingreso exclusiva a sg-redis (TCP 6379 solo desde sg-lambda)
resource "aws_vpc_security_group_ingress_rule" "redis_from_lambda" {
  security_group_id            = aws_security_group.redis.id
  description                  = "Permite ingreso TCP 6379 TLS exclusivamente desde sg-lambda"
  ip_protocol                  = "tcp"
  from_port                    = 6379
  to_port                      = 6379
  referenced_security_group_id = aws_security_group.lambda.id
}

# Regla de ingreso exclusiva a sg-endpoints (HTTPS 443 solo desde sg-lambda)
resource "aws_vpc_security_group_ingress_rule" "endpoints_from_lambda" {
  security_group_id            = aws_security_group.endpoints.id
  description                  = "Permite ingreso HTTPS 443 exclusivamente desde sg-lambda"
  ip_protocol                  = "tcp"
  from_port                    = 443
  to_port                      = 443
  referenced_security_group_id = aws_security_group.lambda.id
}
