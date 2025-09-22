include { path = find_in_parent_folders() }

dependency "vpc"     { config_path = "../vpc" }
dependency "bastion" { config_path = "../bastion" }

terraform {
  source = "../../../modules/ec2-app"
}

inputs = {
  name           = "npd-nonprod-app"
  vpc_id         = dependency.vpc.outputs.vpc_id
  subnet_id      = dependency.vpc.outputs.private_subnet_ids[0]
  key_name       = "devops-key"
  instance_type  = "t2.micro"
  bastion_sg_id  = dependency.bastion.outputs.sg_id
  ami_id         = "ami-xxxxxxxx"
  user_data      = ""
}
