include { path = find_in_parent_folders() }

dependency "vpc" {
  config_path = "../vpc"
}
dependency "bastion" {
  config_path = "../bastion"
  mock_outputs = { sg_id = "sg-0" }
}

terraform {
  source = "../../../modules/ec2-app"
}

inputs = {
  name           = "npd-prod-app"
  vpc_id         = dependency.vpc.outputs.vpc_id
  subnet_id      = dependency.vpc.outputs.private_subnet_ids[0]
  key_name       = "devops-key"
  instance_type  = "t3.micro"
  bastion_sg_id  = dependency.bastion.outputs.sg_id
  ami_id         = "ami-xxxxxxxx"   # Ubuntu
  # SG mở thêm các cổng 80,443,3000,5000,8080,8443 cho phép từ bastion SG (module xử lý)
  user_data      = <<-EOF
    #!/bin/bash
    apt-get update -y
    apt-get install -y nginx
    systemctl enable nginx && systemctl start nginx
  EOF
}
