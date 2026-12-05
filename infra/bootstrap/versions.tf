# Mismas versiones que infra/. Sin bloque backend: el estado del bootstrap es local (terraform.tfstate,
# ignorado por .gitignore) y solo describe el bucket y la tabla.
terraform {
  required_version = ">= 1.6"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.70"
    }
  }
}
