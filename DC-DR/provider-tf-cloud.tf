terraform {
  cloud {
    organization = "npd-project"
    workspaces { name = "npd-app-ap-southeast1" }
  }
  required_providers {
    aws = { source = "hashicorp/aws", version = "~> 5.0" }
  }
  required_version = ">= 1.5.0"
}

provider "aws" {
  region = var.region
}
