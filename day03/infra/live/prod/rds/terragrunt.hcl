include { path = find_in_parent_folders() }

dependency "vpc" {
  config_path = "../vpc"
}
dependency "app" {
  config_path = "../app"
  mock_outputs = { sg_id = "sg-app" }
}

terraform {
  source = "../../../modules/rds-mysql"
}

inputs = {
  name           = "npd-prod-mysql"
  vpc_id         = dependency.vpc.outputs.vpc_id
  subnet_ids     = dependency.vpc.outputs.private_subnet_ids
  app_sg_id      = dependency.app.outputs.sg_id

  instance_class = "db.t4g.micro"
  db_name        = "appdb"
  username       = "admin"
  password       = "ChangeMe!123"  # PROD thực tế nên lấy từ Secrets Manager/SSM
}
