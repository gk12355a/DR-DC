# Bastion SG – chỉ cho SSH từ IP của bạn
resource "aws_security_group" "bastion" {
  name        = "${var.project}-sg-bastion"
  description = "Bastion SSH"
  vpc_id      = aws_vpc.this.id

  ingress {
    description = "SSH from my IP"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.my_ip]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "${var.project}-sg-bastion" }
}

# App SG – mở các cổng yêu cầu trong private VPC
resource "aws_security_group" "app" {
  name        = "${var.project}-sg-app"
  description = "App ports in VPC"
  vpc_id      = aws_vpc.this.id

  dynamic "ingress" {
    for_each = [
      22, 80, 443, 3306, 3000, 5000, 8080, 8443
    ]
    content {
      from_port   = ingress.value
      to_port     = ingress.value
      protocol    = "tcp"
      cidr_blocks = [aws_vpc.this.cidr_block]
    }
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "${var.project}-sg-app" }
}

# RDS SG – chỉ cho phép từ App SG
resource "aws_security_group" "rds" {
  name        = "${var.project}-sg-rds"
  description = "RDS MySQL from app sg"
  vpc_id      = aws_vpc.this.id

  ingress {
    description     = "MySQL from app sg"
    from_port       = 3306
    to_port         = 3306
    protocol        = "tcp"
    security_groups = [aws_security_group.app.id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "${var.project}-sg-rds" }
}
