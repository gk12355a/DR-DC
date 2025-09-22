variable "region" {
  description = "AWS region"
  type        = string
  default     = "ap-southeast-1"
}

variable "project" {
  description = "Tag prefix"
  type        = string
  default     = "npd-vpc"
}

variable "my_ip" {
  description = "Your public IP with /32 for SSH to bastion"
  type        = string
  default     = "0.0.0.0/0"
}

variable "azs" {
  description = "Two AZs to use"
  type        = list(string)
  default     = ["ap-southeast-1a", "ap-southeast-1b"]
}

variable "vpc_cidr" {
  type    = string
  default = "10.0.0.0/16"
}

variable "public_subnet_cidrs" {
  type    = list(string)
  default = ["10.0.1.0/24", "10.0.2.0/24"]
}

variable "private_subnet_cidrs" {
  type    = list(string)
  default = ["10.0.3.0/24", "10.0.4.0/24"]
}

variable "instance_type_bastion" {
  type    = string
  default = "t3.micro"
}

variable "instance_type_private" {
  type    = string
  default = "t3.small"
}

variable "instance_type_nginx" {
  type    = string
  default = "t3.micro"
}

variable "instance_type_db" {
  type    = string
  default = "t3.micro"
}

variable "instance_type_dns" {
  type    = string
  default = "t3.micro"
}

variable "key_name" {
  description = "SSH key pair name"
  type        = string
  default     = "devops-key"  # Create this in AWS console
}

variable "domain" {
  description = "Public domain name"
  type        = string
  default     = "example.com"
}
