output "reservar_lambda_name" {
  description = "Nombre de la funcion Lambda reservar-compra"
  value       = aws_lambda_function.reservar_compra.function_name
}

output "reservar_lambda_arn" {
  description = "ARN de la funcion Lambda reservar-compra"
  value       = aws_lambda_function.reservar_compra.arn
}

output "reservar_lambda_invoke_arn" {
  description = "Invoke ARN de la funcion Lambda reservar-compra para API Gateway"
  value       = aws_lambda_function.reservar_compra.invoke_arn
}

output "procesa_lambda_name" {
  description = "Nombre de la funcion Lambda procesa-compra"
  value       = aws_lambda_function.procesa_compra.function_name
}

output "procesa_lambda_arn" {
  description = "ARN de la funcion Lambda procesa-compra"
  value       = aws_lambda_function.procesa_compra.arn
}

output "notificaciones_lambda_name" {
  description = "Nombre de la funcion Lambda notificaciones (fuera de VPC)"
  value       = aws_lambda_function.notificaciones.function_name
}

output "notificaciones_lambda_arn" {
  description = "ARN de la funcion Lambda notificaciones (fuera de VPC)"
  value       = aws_lambda_function.notificaciones.arn
}
