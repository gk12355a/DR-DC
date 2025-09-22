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

# Bastion

resource "aws_instance" "bastion" {
  ami           = data.aws_ami.ubuntu.id
  instance_type = var.instance_type_bastion
  subnet_id     = aws_subnet.public["ap-southeast-1a"].id  # Public subnet in AZ 1a
  key_name      = var.key_name
  vpc_security_group_ids = [aws_security_group.bastion_sg.id]
  tags = { Name = "${var.project}-bastion" }
}

# DNS Server
resource "aws_instance" "dns_server" {
  ami           = data.aws_ami.ubuntu.id
  instance_type = var.instance_type_dns
  subnet_id     = aws_subnet.public["ap-southeast-1a"].id
  key_name      = var.key_name
  vpc_security_group_ids = [aws_security_group.dns_sg.id]
  user_data = <<-EOF
              #!/bin/bash
              apt update -y
              apt install bind9 -y
              cat <<EOT > /etc/bind/named.conf.local
              zone "app.internal" {
                  type master;
                  file "/etc/bind/db.app.internal";
              };
              EOT
              cat <<EOT > /etc/bind/db.app.internal
              \$TTL    604800
              @       IN      SOA     ns.app.internal. admin.app.internal. (
                                    1         ; Serial
                               604800         ; Refresh
                                86400         ; Retry
                              2419200         ; Expire
                               604800 )       ; Negative Cache TTL
              ;
              @       IN      NS      ns.app.internal.
              ns      IN      A       127.0.0.1
              app     IN      A       ${aws_instance.app_dc.private_ip}
              app-dr  IN      A       ${aws_instance.app_dr.private_ip}
              mysql   IN      A       ${aws_instance.mysql_dc.private_ip}
              mysql-dr IN     A       ${aws_instance.mysql_dr.private_ip}
              EOT
              systemctl enable named
              systemctl start named
              EOF
  tags = { Name = "${var.project}-dns-server" }
}



# Nginx DC

resource "aws_eip" "nginx_dc_eip" {
  domain = "vpc"
  tags = {
    Name = "${var.project}-nginx-dc-eip"
  }
}

resource "aws_instance" "nginx_dc" {
  ami           = data.aws_ami.ubuntu.id
  instance_type = var.instance_type_nginx
  subnet_id     = aws_subnet.public["ap-southeast-1a"].id  # Public subnet in AZ 1a
  key_name      = var.key_name
  vpc_security_group_ids = [aws_security_group.nginx_sg.id]
  user_data = <<-EOF
              #!/bin/bash
              sudo apt update -y
              sudo apt install nginx -y
              sudo systemctl enable nginx
              sudo systemctl start nginx
              sudo echo "server { listen 80; location / { proxy_pass http://localhost:8080; } }" > /etc/nginx/sites-available/default
              sudo systemctl restart nginx
              EOF
  tags = { Name = "${var.project}-nginx-dc" }
}

# App DC
resource "aws_instance" "app_dc" {
  ami           = data.aws_ami.ubuntu.id
  instance_type = var.instance_type_private
  subnet_id     = aws_subnet.private["ap-southeast-1a"].id  # Private subnet in AZ 1a
  key_name      = var.key_name
  vpc_security_group_ids = [aws_security_group.app_sg.id]
  user_data = <<-EOF
              #!/bin/bash
              sudo apt update -y
              apt install openjdk-11-jdk -y
              sudo apt install git maven wget -y
              cd /tmp/
              sudo wget https://archive.apache.org/dist/tomcat/tomcat-8/v8.5.37/bin/apache-tomcat-8.5.37.tar.gz
              sudo tar xzvf apache-tomcat-8.5.37.tar.gz
              sudo mkdir -p /usr/local/tomcat8
              sudo useradd --home-dir /usr/local/tomcat8 --shell /sbin/nologin tomcat
              sudo cp -r /tmp/apache-tomcat-8.5.37/* /usr/local/tomcat8/
              sudo chown -R tomcat.tomcat /usr/local/tomcat8
              sudo cat <<EOT > /etc/systemd/system/tomcat.service
              [Unit]
              Description=Tomcat
              After=network.target
              [Service]
              User=tomcat
              WorkingDirectory=/usr/local/tomcat8
              Environment=JRE_HOME=/usr/lib/jvm/java-11-openjdk-amd64
              Environment=JAVA_HOME=/usr/lib/jvm/java-11-openjdk-amd64
              Environment=CATALINA_HOME=/usr/local/tomcat8
              Environment=CATALINE_BASE=/usr/local/tomcat8
              ExecStart=/usr/local/tomcat8/bin/catalina.sh run
              ExecStop=/usr/local/tomcat8/bin/shutdown.sh
              SyslogIdentifier=tomcat-%i
              [Install]
              WantedBy=multi-user.target
              EOT
              sudo systemctl daemon-reload
              sudo systemctl enable tomcat
              sudo systemctl start tomcat
              sleep 100
              # Install RabbitMQ
              sudo apt install rabbitmq-server -y
              sudo systemctl enable rabbitmq-server
              sudo systemctl start rabbitmq-server
              sudo rabbitmq-plugins enable rabbitmq_management
              sleep 100
              # Install Memcached
              sudo apt install memcached -y
              sudo systemctl enable memcached
              sudo systemctl start memcached
              EOF
  tags = { Name = "${var.project}-app-dc" }
}

# MySQL DC
resource "aws_instance" "mysql_dc" {
  ami           = data.aws_ami.ubuntu.id
  instance_type = var.instance_type_db
  subnet_id     = aws_subnet.private["ap-southeast-1a"].id  # Private subnet in AZ 1a
  key_name      = var.key_name
  vpc_security_group_ids = [aws_security_group.db_sg.id]
  user_data = <<-EOF
              #!/bin/bash
              set -euxo pipefail
          
              # Log user-data ra file riêng để lần sau tra nhanh
              exec > >(tee -a /var/log/user-data.log) 2>&1
          
              export DEBIAN_FRONTEND=noninteractive
          
              # Ép apt dùng IPv4 để tránh lỗi IPv6 (101: Network is unreachable)
              echo 'Acquire::ForceIPv4 "true";' >/etc/apt/apt.conf.d/99force-ipv4
          
              # Thay mirror về global để tránh cụm ap-southeast-1 chập chờn
              sed -i 's|http://.*\\.ec2\\.archive\\.ubuntu\\.com/ubuntu|http://archive.ubuntu.com/ubuntu|g' /etc/apt/sources.list
          
              # Chờ network ổn định
              sleep 10
          
              # Retry apt update vài lần
              for i in {1..5}; do
                apt-get update && break || sleep 5
              done
          
              # Nếu vẫn lỗi index, thử fix-missing
              apt-get -o Acquire::Retries=5 --fix-missing update || true
          
              # Cài MySQL Server
              apt-get install -y mysql-server
          
              # Enable & start
              systemctl enable mysql
              systemctl start mysql
          
              # In version để xác nhận
              mysql --version || true
            EOF
  tags = { Name = "${var.project}-mysql-dc" }
}

# MQ DC
#resource "aws_instance" "mq_dc" {
#  ami           = data.aws_ami.ubuntu.id
#  instance_type = var.instance_type_private
#  subnet_id     = aws_subnet.private["ap-southeast-1a"].id  # Private subnet in AZ 1a
#  key_name      = var.key_name
#  vpc_security_group_ids = [aws_security_group.mq_sg.id]
#  user_data = <<-EOF
#              #!/bin/bash
#              apt update -y
#              apt install rabbitmq-server -y
#              systemctl enable rabbitmq-server
#              systemctl start rabbitmq-server
#              rabbitmq-plugins enable rabbitmq_management
#              EOF
#  tags = { Name = "${var.project}-mq-dc" }
#}

# Cache DC
#resource "aws_instance" "cache_dc" {
#  ami           = data.aws_ami.ubuntu.id
#  instance_type = var.instance_type_private
#  subnet_id     = aws_subnet.private["ap-southeast-1a"].id  # Private subnet in AZ 1a
#  key_name      = var.key_name
#  vpc_security_group_ids = [aws_security_group.cache_sg.id]
#  user_data = <<-EOF
#              #!/bin/bash
#              apt update -y
#              apt install memcached -y
#              systemctl enable memcached
#              systemctl start memcached
#              EOF
#  tags = { Name = "${var.project}-cache-dc" }
#}

# Nginx DR

resource "aws_eip" "nginx_dr_eip" {
  domain = "vpc"
  tags = {
    Name = "${var.project}-nginx-dr-eip"
  }
}

resource "aws_instance" "nginx_dr" {
  ami           = data.aws_ami.ubuntu.id
  instance_type = var.instance_type_nginx
  subnet_id     = aws_subnet.public["ap-southeast-1b"].id  # Public subnet in AZ 1b
  key_name      = var.key_name
  vpc_security_group_ids = [aws_security_group.nginx_sg.id]
  user_data = <<-EOF
              #!/bin/bash
              sudo apt update -y
              sudo apt install nginx -y
              sudo systemctl enable nginx
              sudo systemctl start nginx
              sudo echo "server { listen 80; location / { proxy_pass http://localhost:8080; } }" > /etc/nginx/sites-available/default
              sudo systemctl restart nginx
              EOF
  tags = { Name = "${var.project}-nginx-dr" }
}

# App DR
resource "aws_instance" "app_dr" {
  ami           = data.aws_ami.ubuntu.id
  instance_type = var.instance_type_private
  subnet_id     = aws_subnet.private["ap-southeast-1b"].id  # Private subnet in AZ 1b
  key_name      = var.key_name
  vpc_security_group_ids = [aws_security_group.app_sg.id]
  user_data = <<-EOF
              #!/bin/bash
              sudo apt update -y
              apt install openjdk-11-jdk -y
              sudo apt install git maven wget -y
              cd /tmp/
              sudo wget https://archive.apache.org/dist/tomcat/tomcat-8/v8.5.37/bin/apache-tomcat-8.5.37.tar.gz
              ssudo tar xzvf apache-tomcat-8.5.37.tar.gz
              sudo mkdir -p /usr/local/tomcat8
              sudo useradd --home-dir /usr/local/tomcat8 --shell /sbin/nologin tomcat
              sudo cp -r /tmp/apache-tomcat-8.5.37/* /usr/local/tomcat8/
              sudo chown -R tomcat.tomcat /usr/local/tomcat8
              sudo cat <<EOT > /etc/systemd/system/tomcat.service
              [Unit]
              Description=Tomcat
              After=network.target
              [Service]
              User=tomcat
              WorkingDirectory=/usr/local/tomcat8
              Environment=JRE_HOME=/usr/lib/jvm/java-11-openjdk-amd64
              Environment=JAVA_HOME=/usr/lib/jvm/java-11-openjdk-amd64
              Environment=CATALINA_HOME=/usr/local/tomcat8
              Environment=CATALINE_BASE=/usr/local/tomcat8
              ExecStart=/usr/local/tomcat8/bin/catalina.sh run
              ExecStop=/usr/local/tomcat8/bin/shutdown.sh
              SyslogIdentifier=tomcat-%i
              [Install]
              WantedBy=multi-user.target
              EOT
              sudo systemctl daemon-reload
              sudo systemctl enable tomcat
              sudo systemctl start tomcat
              sleep 100
              # Install RabbitMQ
              sudo apt install rabbitmq-server -y
              sudo systemctl enable rabbitmq-server
              sudo systemctl start rabbitmq-server
              sudo rabbitmq-plugins enable rabbitmq_management
              sleep 100
              # Install Memcached
              sudo apt install memcached -y
              sudo systemctl enable memcached
              sudo systemctl start memcached
              EOF
  tags = { Name = "${var.project}-app-dr" }
}

# MySQL DR
resource "aws_instance" "mysql_dr" {
  ami           = data.aws_ami.ubuntu.id
  instance_type = var.instance_type_db
  subnet_id     = aws_subnet.private["ap-southeast-1b"].id  # Private subnet in AZ 1b
  key_name      = var.key_name
  vpc_security_group_ids = [aws_security_group.db_sg.id]
  user_data = <<-EOF
              #!/bin/bash
              set -euxo pipefail
          
              # Log user-data ra file riêng để lần sau tra nhanh
              exec > >(tee -a /var/log/user-data.log) 2>&1
          
              export DEBIAN_FRONTEND=noninteractive
          
              # Ép apt dùng IPv4 để tránh lỗi IPv6 (101: Network is unreachable)
              echo 'Acquire::ForceIPv4 "true";' >/etc/apt/apt.conf.d/99force-ipv4
          
              # Thay mirror về global để tránh cụm ap-southeast-1 chập chờn
              sed -i 's|http://.*\\.ec2\\.archive\\.ubuntu\\.com/ubuntu|http://archive.ubuntu.com/ubuntu|g' /etc/apt/sources.list
          
              # Chờ network ổn định
              sleep 10
          
              # Retry apt update vài lần
              for i in {1..5}; do
                apt-get update && break || sleep 5
              done
          
              # Nếu vẫn lỗi index, thử fix-missing
              apt-get -o Acquire::Retries=5 --fix-missing update || true
          
              # Cài MySQL Server
              apt-get install -y mysql-server
          
              # Enable & start
              systemctl enable mysql
              systemctl start mysql
          
              # In version để xác nhận
              mysql --version || true
            EOF
  tags = { Name = "${var.project}-mysql-dr" }
}

# MQ DR
#resource "aws_instance" "mq_dr" {
#  ami           = data.aws_ami.ubuntu.id
#  instance_type = var.instance_type_private
#  subnet_id     = aws_subnet.private["ap-southeast-1b"].id  # Private subnet in AZ 1b
#  key_name      = var.key_name
#  vpc_security_group_ids = [aws_security_group.mq_sg.id]
#  user_data = <<-EOF
#              #!/bin/bash
#              apt update -y
#              apt install rabbitmq-server -y
#              systemctl enable rabbitmq-server
#              systemctl start rabbitmq-server
#              rabbitmq-plugins enable rabbitmq_management
#              EOF
#  tags = { Name = "${var.project}-mq-dr" }
#}

# Cache DR
#resource "aws_instance" "cache_dr" {
#  ami           = data.aws_ami.ubuntu.id
#  instance_type = var.instance_type_private
#  subnet_id     = aws_subnet.private["ap-southeast-1b"].id  # Private subnet in AZ 1b
#  key_name      = var.key_name
#  vpc_security_group_ids = [aws_security_group.cache_sg.id]
#  user_data = <<-EOF
#              #!/bin/bash
#              apt update -y
#              apt install memcached -y
#              systemctl enable memcached
#              systemctl start memcached
#              EOF
#  tags = { Name = "${var.project}-cache-dr" }
#}