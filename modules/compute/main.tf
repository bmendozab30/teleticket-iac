# -----------------------------------------------------------------------------
# Empaquetado de codigo Python placeholder con archive_file
# -----------------------------------------------------------------------------

data "archive_file" "reservar_compra" {
  type        = "zip"
  source_dir  = "${path.root}/src/reservar_compra"
  output_path = "${path.root}/build/reservar_compra.zip"
}

data "archive_file" "procesa_compra" {
  type        = "zip"
  source_dir  = "${path.root}/src/procesa_compra"
  output_path = "${path.root}/build/procesa_compra.zip"
}

data "archive_file" "notificaciones" {
  type        = "zip"
  source_dir  = "${path.root}/src/notificaciones"
  output_path = "${path.root}/build/notificaciones.zip"
}

# -----------------------------------------------------------------------------
# Lambda 1: reservar-compra (DENTRO de subredes privadas de aplicacion)
# -----------------------------------------------------------------------------

resource "aws_lambda_function" "reservar_compra" {
  # checkov:skip=CKV_AWS_115:Escalado elastico requerido para absorber picos de preventa (50k+); concurrencia reservada aplicada en procesa-compra
  # checkov:skip=CKV_AWS_116:Invocacion sincrona desde API Gateway REST (retorna HTTP 4xx/5xx al cliente)
  # checkov:skip=CKV_AWS_272:Empaquetado determinista via archive_file desde CI/CD verificado
  function_name    = "${var.name_prefix}-reservar-compra"
  description      = "Gestiona cola virtual / hold atomico 10 min en Redis y encola orden en SQS FIFO"
  role             = var.lambda_reservar_role_arn
  runtime          = var.lambda_runtime
  handler          = "handler.lambda_handler"
  architectures    = ["arm64"]
  filename         = data.archive_file.reservar_compra.output_path
  source_code_hash = data.archive_file.reservar_compra.output_base64sha256
  memory_size      = var.lambda_reservar_memory_mb
  timeout          = var.lambda_reservar_timeout
  kms_key_arn      = var.kms_key_arn

  vpc_config {
    subnet_ids         = var.private_app_subnet_ids
    security_group_ids = [var.lambda_sg_id]
  }

  tracing_config {
    mode = "Active"
  }

  logging_config {
    log_format = "JSON"
    log_group  = var.lambda_reservar_log_group_name
  }

  environment {
    variables = {
      ENVIRONMENT      = var.environment
      REDIS_ENDPOINT   = var.redis_endpoint
      ORDERS_QUEUE_URL = var.ordenes_queue_url
    }
  }

  tags = {
    Name = "${var.name_prefix}-reservar-compra"
    Tier = "private-app"
  }
}

# -----------------------------------------------------------------------------
# Lambda 2: procesa-compra (DENTRO de VPC + Reserved Concurrency)
# -----------------------------------------------------------------------------

resource "aws_lambda_function" "procesa_compra" {
  # checkov:skip=CKV_AWS_116:Disparada por SQS FIFO que ya aisla fallos en SQS DLQ tras 3 reintentos
  # checkov:skip=CKV_AWS_272:Empaquetado determinista via archive_file desde CI/CD verificado
  function_name                  = "${var.name_prefix}-procesa-compra"
  description                    = "Procesa cobro en pasarela externa, confirma venta en DynamoDB y encola notificacion"
  role                           = var.lambda_procesa_role_arn
  runtime                        = var.lambda_runtime
  handler                        = "handler.lambda_handler"
  architectures                  = ["arm64"]
  filename                       = data.archive_file.procesa_compra.output_path
  source_code_hash               = data.archive_file.procesa_compra.output_base64sha256
  memory_size                    = var.lambda_procesa_memory_mb
  timeout                        = var.lambda_procesa_timeout
  reserved_concurrent_executions = var.lambda_procesa_reserved_concurrency
  kms_key_arn                    = var.kms_key_arn

  vpc_config {
    subnet_ids         = var.private_app_subnet_ids
    security_group_ids = [var.lambda_sg_id]
  }

  tracing_config {
    mode = "Active"
  }

  logging_config {
    log_format = "JSON"
    log_group  = var.lambda_procesa_log_group_name
  }

  environment {
    variables = {
      ENVIRONMENT             = var.environment
      PAYMENT_SECRET_ARN      = var.payment_gateway_secret_arn
      DYNAMODB_TABLE          = var.dynamodb_table_name
      NOTIFICATIONS_QUEUE_URL = var.notificaciones_queue_url
    }
  }

  tags = {
    Name = "${var.name_prefix}-procesa-compra"
    Tier = "private-app"
  }
}

# -----------------------------------------------------------------------------
# Lambda 3: notificaciones (FUERA de VPC — cero costo NAT / Endpoints)
# -----------------------------------------------------------------------------

resource "aws_lambda_function" "notificaciones" {
  # checkov:skip=CKV_AWS_115:Escalado elastico controlado por la cola SQS Notificaciones
  # checkov:skip=CKV_AWS_116:Disparada por SQS Notificaciones que ya cuenta con DLQ tras 3 fallos
  # checkov:skip=CKV_AWS_117:Por arquitectura FinOps opera FUERA de VPC para acceder a SQS, S3 Plantillas y SES sin NAT/Endpoints
  # checkov:skip=CKV_AWS_272:Empaquetado determinista via archive_file desde CI/CD verificado
  function_name    = "${var.name_prefix}-notificaciones"
  description      = "Renderiza plantilla HTML desde S3 y envia entrada/comprobante via Amazon SES (fuera de VPC)"
  role             = var.lambda_notificaciones_role_arn
  runtime          = var.lambda_runtime
  handler          = "handler.lambda_handler"
  architectures    = ["arm64"]
  filename         = data.archive_file.notificaciones.output_path
  source_code_hash = data.archive_file.notificaciones.output_base64sha256
  memory_size      = var.lambda_notif_memory_mb
  timeout          = var.lambda_notif_timeout
  kms_key_arn      = var.kms_key_arn

  tracing_config {
    mode = "Active"
  }

  logging_config {
    log_format = "JSON"
    log_group  = var.lambda_notificaciones_log_group_name
  }

  environment {
    variables = {
      ENVIRONMENT      = var.environment
      TEMPLATES_BUCKET = var.plantillas_bucket_name
      SES_SENDER_EMAIL = var.ses_sender_email
    }
  }

  tags = {
    Name = "${var.name_prefix}-notificaciones"
    Tier = "serverless-outside-vpc"
  }
}

# -----------------------------------------------------------------------------
# Event Source Mappings (SQS FIFO Ordenes -> procesa-compra | SQS Notif -> notificaciones)
# -----------------------------------------------------------------------------

resource "aws_lambda_event_source_mapping" "ordenes_to_procesa" {
  event_source_arn        = var.ordenes_queue_arn
  function_name           = aws_lambda_function.procesa_compra.arn
  batch_size              = 10
  enabled                 = true
  function_response_types = ["ReportBatchItemFailures"]
}

resource "aws_lambda_event_source_mapping" "notificaciones_to_notif" {
  event_source_arn                   = var.notificaciones_queue_arn
  function_name                      = aws_lambda_function.notificaciones.arn
  batch_size                         = 10
  maximum_batching_window_in_seconds = 5
  enabled                            = true
  function_response_types            = ["ReportBatchItemFailures"]
}
