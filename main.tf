terraform {
  required_version = ">= 1.5.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
  backend "s3" {
    bucket = "sctp-ce11-tfstate"
    key    = "alfatah-s3-tf-ci.tfstate"
    region = "us-east-1"
  }
}
