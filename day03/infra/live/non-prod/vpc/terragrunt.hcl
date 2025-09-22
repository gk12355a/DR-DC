include { path = find_in_parent_folders() }

terraform {
  source = "../../../modules/vpc"
}

inputs = {
  name_prefix     = "npd-nonprod"
  vpc_cidr        = "10.70.0.0/16"
  public_subnets  = ["10.70.1.0/24","10.70.2.0/24"]
  private_subnets = ["10.70.11.0/24","10.70.12.0/24"]
  azs             = ["ap-southeast-1a","ap-southeast-1b"]
  single_nat_gateway = true
}
