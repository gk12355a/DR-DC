include { path = find_in_parent_folders() }

dependency "vpc" { config_path = "../vpc" }

terraform {
  source = "../../../modules/bastion"
}

inputs = {
  name          = "npd-nonprod-bastion"
  vpc_id        = dependency.vpc.outputs.vpc_id
  subnet_id     = dependency.vpc.outputs.public_subnet_ids[0]
  key_name      = "devops-key"
  instance_type = "t2.micro"
  ami_id        = "ami-xxxxxxxx"
  my_ip         = "0.0.0.0/0"
}
