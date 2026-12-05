variable "aws_region" {
  description = "Región del bucket y la tabla; la misma que usa infra/backend.tf."
  type        = string
  default     = "us-east-1"
}

variable "state_bucket_name" {
  description = "Nombre del bucket del estado. Es único en todo AWS: se usa tero-tfstate-<sufijo propio de la cuenta>."
  type        = string
}

variable "lock_table_name" {
  description = "Nombre de la tabla DynamoDB del lock; debe coincidir con dynamodb_table en infra/backend.tf."
  type        = string
  default     = "tero-tfstate-lock"
}
