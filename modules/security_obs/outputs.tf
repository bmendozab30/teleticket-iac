output "kms_key_arn" {
  description = "ARN de la clave KMS unificada"
  value       = aws_kms_key.main.arn
}

output "kms_key_id" {
  description = "ID de la clave KMS unificada"
  value       = aws_kms_key.main.key_id
}

output "kms_alias_name" {
  description = "Alias de la clave KMS unificada"
  value       = aws_kms_alias.main.name
}

output "payment_gateway_secret_arn" {
  description = "ARN del secreto de pasarela de pagos en Secrets Manager"
  value       = aws_secretsmanager_secret.payment_gateway.arn
}

output "payment_gateway_secret_name" {
  description = "Nombre del secreto de pasarela de pagos en Secrets Manager"
  value       = aws_secretsmanager_secret.payment_gateway.name
}

output "lambda_sg_id" {
  description = "ID del Security Group sg-lambda"
  value       = aws_security_group.lambda.id
}

output "redis_sg_id" {
  description = "ID del Security Group sg-redis"
  value       = aws_security_group.redis.id
}

output "endpoints_sg_id" {
  description = "ID del Security Group sg-endpoints"
  value       = aws_security_group.endpoints.id
}

output "lambda_reservar_role_arn" {
  description = "ARN del rol IAM para Lambda reservar-compra"
  value       = aws_iam_role.lambda_reservar.arn
}

output "lambda_procesa_role_arn" {
  description = "ARN del rol IAM para Lambda procesa-compra"
  value       = aws_iam_role.lambda_procesa.arn
}

output "lambda_notificaciones_role_arn" {
  description = "ARN del rol IAM para Lambda notificaciones"
  value       = aws_iam_role.lambda_notificaciones.arn
}

output "lambda_reservar_log_group_name" {
  description = "Nombre del Log Group de Lambda reservar-compra"
  value       = aws_cloudwatch_log_group.lambda_reservar.name
}

output "lambda_procesa_log_group_name" {
  description = "Nombre del Log Group de Lambda procesa-compra"
  value       = aws_cloudwatch_log_group.lambda_procesa.name
}

output "lambda_notificaciones_log_group_name" {
  description = "Nombre del Log Group de Lambda notificaciones"
  value       = aws_cloudwatch_log_group.lambda_notificaciones.name
}

output "api_gateway_log_group_arn" {
  description = "ARN del Log Group de API Gateway"
  value       = aws_cloudwatch_log_group.api_gateway.arn
}

output "ordenes_dlq_alarm_arn" {
  description = "ARN de la alarma CloudWatch sobre la DLQ de ordenes"
  value       = aws_cloudwatch_metric_alarm.ordenes_dlq_messages.arn
}

output "notificaciones_dlq_alarm_arn" {
  description = "ARN de la alarma CloudWatch sobre la DLQ de notificaciones"
  value       = aws_cloudwatch_metric_alarm.notificaciones_dlq_messages.arn
}
