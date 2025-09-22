# Lấy Ubuntu 22.04 LTS (Jammy) từ Canonical
data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"] # Canonical
  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-amd64-server-*"]
  }
  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

# Bastion ở public subnet 1
resource "aws_instance" "bastion" {
  ami                         = data.aws_ami.ubuntu.id
  instance_type               = var.instance_type_bastion
  subnet_id                   = aws_subnet.public["0"].id
  vpc_security_group_ids      = [aws_security_group.bastion.id]
  associate_public_ip_address = true
  key_name                    = aws_key_pair.kp.key_name

  tags = { Name = "${var.project}-bastion" }
}

# EC2 private ở private subnet 1
resource "aws_instance" "app" {
  ami                    = data.aws_ami.ubuntu.id
  instance_type          = var.instance_type_private
  subnet_id              = aws_subnet.private["0"].id
  vpc_security_group_ids = [aws_security_group.app.id]
  key_name               = aws_key_pair.kp.key_name

  tags = { Name = "${var.project}-app" }
}
