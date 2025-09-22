# Tạo keypair và lưu file .pem
resource "tls_private_key" "kp" {
  algorithm = "RSA"
  rsa_bits  = 4096
}

resource "aws_key_pair" "kp" {
  key_name   = "${var.project}-key"
  public_key = tls_private_key.kp.public_key_openssh
  tags       = { Name = "${var.project}-key" }
}

resource "local_file" "pem" {
  filename = "${path.module}/${var.project}-key.pem"
  content  = tls_private_key.kp.private_key_pem
  file_permission = "0400"
}
