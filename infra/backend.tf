# Backend remoto (punto 7.2 de la letra): el estado vive en S3, con lock en DynamoDB
# para que dos applys simultáneos no se pisen.
# El bucket y la tabla no pueden vivir en este estado (el estado no puede guardarse en un bucket que
# él mismo administra): los define infra/bootstrap/, un root module aparte con estado local que se
# aplica una vez por cuenta. Ver infra/bootstrap/main.tf (en AWS Academy el bucket en sí se crea con
# un comando; el resto, en Terraform).
#
# Cada ambiente usa su propia key, así Dev/Test/Prod no comparten estado:
#   terraform init -backend-config="key=dev/terraform.tfstate"
terraform {
  backend "s3" {
    bucket         = "tero-tfstate-CAMBIAR"
    key            = "dev/terraform.tfstate"
    region         = "us-east-1"
    dynamodb_table = "tero-tfstate-lock"
    encrypt        = true
  }
}
