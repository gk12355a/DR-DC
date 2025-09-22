resource "aws_vpc" "this" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true
  tags = { Name = "${var.project}-vpc" }
}

resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.this.id
  tags   = { Name = "${var.project}-igw" }
}

# Public subnets
resource "aws_subnet" "public" {
  for_each = { for i in range(2) : i => i }
  vpc_id                  = aws_vpc.this.id
  cidr_block        = var.public_subnet_cidrs[each.key]
  availability_zone = var.azs[each.key]
  map_public_ip_on_launch = true
  tags = { Name = "${var.project}-public-${each.key+1}" }
}

# Private subnets
resource "aws_subnet" "private" {
  for_each = { for i in range(2) : i => i }
  vpc_id            = aws_vpc.this.id
  cidr_block        = var.private_subnet_cidrs[each.key]
  availability_zone = var.azs[each.key]
  tags = { Name = "${var.project}-private-${each.key+1}" }
}

# One NAT Gateway (cost-saving)
resource "aws_eip" "nat" {
  domain = "vpc"
  tags   = { Name = "${var.project}-eip-nat" }
}

resource "aws_nat_gateway" "nat" {
  allocation_id = aws_eip.nat.id
  subnet_id     = aws_subnet.public["0"].id
  tags          = { Name = "${var.project}-nat" }
  depends_on    = [aws_internet_gateway.igw]
}

# Route table: public -> IGW
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.this.id
  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.igw.id
  }
  tags = { Name = "${var.project}-rtb-public" }
}

resource "aws_route_table_association" "public_assoc" {
  for_each       = aws_subnet.public
  subnet_id      = each.value.id
  route_table_id = aws_route_table.public.id
}

# Route table: private -> NAT
resource "aws_route_table" "private" {
  vpc_id = aws_vpc.this.id
  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.nat.id
  }
  tags = { Name = "${var.project}-rtb-private" }
}

resource "aws_route_table_association" "private_assoc" {
  for_each       = aws_subnet.private
  subnet_id      = each.value.id
  route_table_id = aws_route_table.private.id
}
