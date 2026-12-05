# Bootstrap del backend remoto: configuración del bucket S3 del estado y tabla DynamoDB del lock.
# Es un root module aparte, con estado LOCAL: el estado de infra/ no puede guardarse en un bucket
# que él mismo administra. Se aplica una vez por cuenta, antes del primer `terraform init` de infra/.
#
# El bucket en sí se crea con un comando: en AWS Academy el recurso aws_s3_bucket no se puede usar,
# porque el provider lee la configuración de Object Lock de cada bucket y una SCP del lab niega
# s3:GetBucketObjectLockConfiguration (comprobado con terraform import el 05/12/2026). Todo lo demás
# (versionado, cifrado, bloqueo de acceso público y la tabla del lock) sí queda en Terraform.
#
#   aws s3api create-bucket --bucket tero-tfstate-<sufijo-unico> --region us-east-1
#   cd infra/bootstrap
#   terraform init
#   terraform apply -var="state_bucket_name=tero-tfstate-<sufijo-unico>"
#
# Si la configuración y la tabla ya existen, se importan en lugar de recrearlas; después `plan` no
# muestra cambios:
#
#   terraform import -var="state_bucket_name=<bucket>" aws_s3_bucket_versioning.state <bucket>
#   (igual para aws_s3_bucket_server_side_encryption_configuration.state y
#    aws_s3_bucket_public_access_block.state; aws_dynamodb_table.lock con el nombre de la tabla)

provider "aws" {
  region = var.aws_region
}

# Versionado: se puede volver a una versión anterior del estado si un apply lo deja mal.
resource "aws_s3_bucket_versioning" "state" {
  bucket = var.state_bucket_name

  versioning_configuration {
    status = "Enabled"
  }
}

# Cifrado en reposo: el estado contiene las contraseñas que genera el módulo data.
resource "aws_s3_bucket_server_side_encryption_configuration" "state" {
  bucket = var.state_bucket_name

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_public_access_block" "state" {
  bucket = var.state_bucket_name

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_dynamodb_table" "lock" {
  name         = var.lock_table_name
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "LockID"

  attribute {
    name = "LockID"
    type = "S"
  }

  # Sin la tabla, dos applys simultáneos pueden pisar el estado.
  lifecycle {
    prevent_destroy = true
  }
}
