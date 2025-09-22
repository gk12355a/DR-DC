terraform {
  backend "s3" {
    bucket         = "tf-state-kevin"   # tên bucket bạn tạo
    key            = "day01/terraform.tfstate"     # đường dẫn file state trong bucket
    region         = "ap-southeast-1"              # region của bucket
    dynamodb_table = "terraform-locks"             # table DynamoDB bạn tạo
    encrypt        = true
  }
}