output "state_bucket" {
  description = "Bucket a pasar en el init de infra/: -backend-config=\"bucket=<este valor>\"."
  value       = aws_s3_bucket_versioning.state.bucket
}

output "lock_table" {
  description = "Tabla DynamoDB del lock (dynamodb_table en infra/backend.tf)."
  value       = aws_dynamodb_table.lock.name
}
