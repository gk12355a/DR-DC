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
  default = "10.100.1.0/24"
}

variable "public_subnet_cidrs" {
  type    = list(string)
  default = ["10.100.1.0/24"]
}

variable "private_subnet_cidrs" {
  type    = list(string)
  default = ["10.100.1.0/24"]
}

variable "instance_type_bastion" {
  type    = string
  default = "t3.micro"
}

variable "instance_type_private" {
  type    = string
  default = "t3.micro"
}

variable "db_instance_class" {
  type    = string
  default = "db.t3.micro"
}

variable "db_name" {
  type    = string
  default = "appdb"
}
