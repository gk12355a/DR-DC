region               = "ap-southeast-1"
project              = "non-prod-vpc"
my_ip                = "0.0.0.0/0"

azs                  = ["ap-southeast-1a", "ap-southeast-1b"]

vpc_cidr             = "10.0.0.0/16"
public_subnet_cidrs  = ["10.110.1.0/24", "10.110.2.0/24"]
private_subnet_cidrs = ["10.110.3.0/24", "10.110.4.0/24"]

instance_type_bastion = "t3.small"
instance_type_private = "t3.small"

db_instance_class     = "db.t3.medium"
db_name               = "mydb"
