output "redis_primary_endpoint_address" {
  description = "Endpoint primario TLS de ElastiCache Redis Multi-AZ"
  value       = aws_elasticache_replication_group.redis.primary_endpoint_address
}

output "redis_reader_endpoint_address" {
  description = "Endpoint de lectura TLS de ElastiCache Redis Multi-AZ"
  value       = aws_elasticache_replication_group.redis.reader_endpoint_address
}

output "redis_port" {
  description = "Puerto TLS de ElastiCache Redis"
  value       = aws_elasticache_replication_group.redis.port
}

output "ordenes_queue_url" {
  description = "URL de la cola SQS FIFO de ordenes"
  value       = aws_sqs_queue.ordenes.url
}

output "ordenes_queue_arn" {
  description = "ARN de la cola SQS FIFO de ordenes"
  value       = aws_sqs_queue.ordenes.arn
}

output "ordenes_dlq_url" {
  description = "URL de la DLQ FIFO de ordenes"
  value       = aws_sqs_queue.ordenes_dlq.url
}

output "ordenes_dlq_arn" {
  description = "ARN de la DLQ FIFO de ordenes"
  value       = aws_sqs_queue.ordenes_dlq.arn
}

output "notificaciones_queue_url" {
  description = "URL de la cola SQS de notificaciones"
  value       = aws_sqs_queue.notificaciones.url
}

output "notificaciones_queue_arn" {
  description = "ARN de la cola SQS de notificaciones"
  value       = aws_sqs_queue.notificaciones.arn
}

output "notificaciones_dlq_url" {
  description = "URL de la DLQ de notificaciones"
  value       = aws_sqs_queue.notificaciones_dlq.url
}

output "notificaciones_dlq_arn" {
  description = "ARN de la DLQ de notificaciones"
  value       = aws_sqs_queue.notificaciones_dlq.arn
}

output "dynamodb_table_name" {
  description = "Nombre de la tabla DynamoDB transaccional de ordenes"
  value       = aws_dynamodb_table.ordenes.name
}

output "dynamodb_table_arn" {
  description = "ARN de la tabla DynamoDB transaccional de ordenes"
  value       = aws_dynamodb_table.ordenes.arn
}

output "plantillas_bucket_name" {
  description = "Nombre del bucket S3 privado de plantillas HTML"
  value       = aws_s3_bucket.plantillas.id
}

output "plantillas_bucket_arn" {
  description = "ARN del bucket S3 privado de plantillas HTML"
  value       = aws_s3_bucket.plantillas.arn
}

output "ses_sender_identity_arn" {
  description = "ARN de la identidad de correo configurada en Amazon SES"
  value       = aws_ses_email_identity.sender.arn
}
