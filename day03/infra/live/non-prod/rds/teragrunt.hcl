include { path = find_in_parent_folders() }

dependency "vpc" { config_path = "../vpc" }
dependency "app" { config_path = "../app" }

terraform {
  source = "../../../modules/rds-mysql"
}

inputs = {
  name           = "npd-nonprod-mysql"
  vpc_id         = dependency.vpc.outputs.vpc_id
  subnet_ids     = dependency.vpc.outputs.private_subnet_ids
  app_sg_id      = dependency.app.outputs.sg_id

  instance_class = "db.t4g.micro"
  db_name        = "appdb"
  username       = "admin"
  password       = "ChangeMe!123"
}
