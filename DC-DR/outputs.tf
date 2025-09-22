# VPC Outputs
output "vpc_id" {
  description = "ID of the VPC"
  value       = aws_vpc.this.id
}

output "vpc_cidr_block" {
  description = "CIDR block of the VPC"
  value       = aws_vpc.this.cidr_block
}

# Subnet Outputs
output "public_subnet_ids" {
  description = "IDs of public subnets"
  value       = { for k, v in aws_subnet.public : k => v.id }
}

output "private_subnet_ids" {
  description = "IDs of private subnets"
  value       = { for k, v in aws_subnet.private : k => v.id }
}

# EC2 Instance Outputs
output "bastion_public_ip" {
  description = "Public IP of the bastion instance"
  value       = aws_instance.bastion.public_ip
}

output "nginx_dc_public_ip" {
  description = "Public IP of the Nginx DC instance"
  value       = aws_eip.nginx_dc_eip.public_ip
}

output "nginx_dr_public_ip" {
  description = "Public IP of the Nginx DR instance"
  value       = aws_eip.nginx_dr_eip.public_ip
}

output "app_dc_private_ip" {
  description = "Private IP of the combined app instance (DC)"
  value       = aws_instance.app_dc.private_ip
}

output "app_dr_private_ip" {
  description = "Private IP of the combined app instance (DR)"
  value       = aws_instance.app_dr.private_ip
}

output "mysql_dc_private_ip" {
  description = "Private IP of the MySQL DC instance"
  value       = aws_instance.mysql_dc.private_ip
}

output "mysql_dr_private_ip" {
  description = "Private IP of the MySQL DR instance"
  value       = aws_instance.mysql_dr.private_ip
}

# Route 53 Outputs
#output "public_zone_dns" {
#  description = "DNS name of the public Route 53 zone"
#  value       = aws_route53_zone.public.name
#}



#output "private_zone_dns" {
#  description = "DNS name of the private Route 53 zone"
#  value       = aws_route53_zone.private.name
#}


# Elastic IP Outputs
output "nat_eip" {
  description = "Public IP of the NAT Gateway EIP"
  value       = aws_eip.nat.public_ip
}

# Security Group Outputs
output "bastion_sg_id" {
  description = "ID of the bastion security group"
  value       = aws_security_group.bastion_sg.id
}

output "nginx_sg_id" {
  description = "ID of the Nginx security group"
  value       = aws_security_group.nginx_sg.id
}

output "app_sg_id" {
  description = "ID of the combined app security group"
  value       = aws_security_group.app_sg.id
}

output "db_sg_id" {
  description = "ID of the database security group"
  value       = aws_security_group.db_sg.id
}

output "dns_server_private_ip" {
  description = "Private IP of the DNS server instance"
  value       = aws_instance.dns_server.private_ip
}