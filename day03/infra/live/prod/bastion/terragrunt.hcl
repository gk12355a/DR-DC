include { path = find_in_parent_folders() }

dependency "vpc" {
  config_path = "../vpc"
  mock_outputs = { vpc_id = "vpc-0", public_subnet_ids = ["subnet-a","subnet-b"] }
}

terraform {
  source = "../../../modules/bastion"
}

inputs = {
  name          = "npd-prod-bastion"
  vpc_id        = dependency.vpc.outputs.vpc_id
  subnet_id     = dependency.vpc.outputs.public_subnet_ids[0]
  key_name      = "devops-key"        # tên keypair đã tạo sẵn trong AWS
  instance_type = "t3.micro"
  ami_id        = "ami-xxxxxxxx"      # Ubuntu đúng region
  my_ip         = "0.0.0.0/0"         # LAB; prod nên siết IP công ty của bạn
}
