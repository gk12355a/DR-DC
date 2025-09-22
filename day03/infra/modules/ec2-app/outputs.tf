output "vpc_id" {
  value = aws_vpc.this.id
}

output "bastion_public_ip" {
  value = aws_instance.bastion.public_ip
}

output "app_private_ip" {
  value = aws_instance.app.private_ip
}

output "rds_endpoint" {
  value = aws_db_instance.mysql.address
}

output "db_username" {
  value = aws_db_instance.mysql.username
}

output "db_password" {
  value     = random_password.db.result
  sensitive = true
}

output "ssh_key_pem" {
  value     = local_file.pem.filename
  sensitive = true
}
