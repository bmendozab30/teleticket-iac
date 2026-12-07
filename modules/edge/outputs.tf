output "frontend_bucket_name" {
  description = "Nombre del bucket S3 privado para frontend y sala de espera"
  value       = aws_s3_bucket.frontend.id
}

output "frontend_bucket_arn" {
  description = "ARN del bucket S3 privado para frontend y sala de espera"
  value       = aws_s3_bucket.frontend.arn
}

output "waf_web_acl_arn" {
  description = "ARN del Web ACL de AWS WAFv2 (scope CLOUDFRONT)"
  value       = aws_wafv2_web_acl.cloudfront.arn
}

output "cloudfront_distribution_id" {
  description = "ID de la distribucion CloudFront"
  value       = aws_cloudfront_distribution.main.id
}

output "cloudfront_domain_name" {
  description = "Dominio HTTPS de la distribucion CloudFront"
  value       = aws_cloudfront_distribution.main.domain_name
}

output "api_gateway_id" {
  description = "ID de API Gateway REST"
  value       = aws_api_gateway_rest_api.main.id
}

output "api_gateway_invoke_url" {
  description = "URL base del stage de API Gateway REST"
  value       = aws_api_gateway_stage.main.invoke_url
}

output "cognito_user_pool_id" {
  description = "ID del User Pool de Amazon Cognito"
  value       = aws_cognito_user_pool.main.id
}

output "cognito_user_pool_client_id" {
  description = "ID del App Client web de Amazon Cognito"
  value       = aws_cognito_user_pool_client.web.id
}
