#Kiến trúc (1 VPC, 2 AZ)
#AZ 1a (DC)
- Public subnet-1a: nginx-DC (reverse proxy) + app-DC (tomcat)
- Private subnet-1a: mysql-DC (RDS primary), mq-DC (RabbitMQ EC2), cache-DC (Memcached EC2)

#AZ 1b (DR)
- Public subnet-1b: nginx-DR + app-DR (tomcat)
- Private subnet-1b: mysql-DR (RDS read-replica), mq-DR, cache-DR

#DNS
- Public: app.example.com (A/ALIAS) → Failover routing
- PRIMARY → EIP/PubIP nginx-DC; SECONDARY → nginx-DR (+ health check HTTP /health)

#Private (Route53 private zone): tên ổn định dùng trong nội bộ
- mysql.app.internal → Weighted DC=100, DR=0 (trỏ CNAME đến endpoint RDS)
- mq.app.internal → Weighted DC=100, DR=0 (trỏ A đến IP/ENI RabbitMQ)
- cache.app.internal → Weighted DC=100, DR=0 (trỏ A đến IP Memcached)

#Khi switch DC→DR, bạn chỉ đổi weight (DR=100, DC=0) hoặc dùng failover routing.
Lý do: App/Tomcat, MQ, Cache, DB luôn gọi bằng DNS → switch rất gọn, không sờ vào code hay IP.


#Security Group
- bastion-sg: SSH từ my_ip → vào private khi cần.
- nginx-sg: allow 80/443 từ Internet; allow 22 từ bastion-sg.
- app-sg: allow 22/8080 từ nginx-sg (cả DC & DR), egress all.
- mq-sg: allow 5672(+15672 nếu quản trị) từ app-sg.
- cache-sg: allow 11211 từ app-sg.
- db-sg: allow 3306 từ app-sg.

#Cả DC và DR dùng cùng SG (vì trong 1 VPC), chỉ khác subnet.


### Giải thích
1. **VPC Outputs**:
   - `vpc_id`: ID của VPC để sử dụng trong các cấu hình khác.
   - `vpc_cidr_block`: CIDR block của VPC để xác nhận phạm vi IP.

2. **Subnet Outputs**:
   - `public_subnet_ids` và `private_subnet_ids`: Xuất ID của các subnet theo Availability Zone (AZ), định dạng map (ví dụ: `{"ap-southeast-1a" = "subnet-xxx", "ap-southeast-1b" = "subnet-yyy"}`).

3. **EC2 Instance Outputs**:
   - Public IP của `bastion`, `nginx_dc`, `nginx_dr` (dùng cho SSH hoặc truy cập ứng dụng).
   - Private IP của `app_combined_dc`, `app_combined_dr`, `mysql_dc`, `mysql_dr` (dùng cho kết nối nội bộ).

4. **Route 53 Outputs**:
   - `public_zone_dns`: Tên DNS của public zone (`example.com`).
   - `app_public_dns`: Tên DNS công khai của ứng dụng (`app.example.com`).
   - `private_zone_dns`: Tên DNS của private zone (`app.internal`).
   - DNS riêng cho `app_combined_dc/dr` và `mysql_dc/dr` để sử dụng trong VPC.

5. **Elastic IP Outputs**:
   - `nat_eip`: Public IP của NAT Gateway để kiểm tra kết nối Internet cho private subnets.

6. **Security Group Outputs**:
   - ID của các security groups để dễ dàng tham chiếu hoặc debug.

### Các bước thực hiện
1. **Lưu file `output.tf`**:
   - Tạo file `output.tf` trong cùng thư mục với các file Terraform khác (`vpc.tf`, `ec2.tf`, `security_groups.tf`, `route53.tf`, `terraform.tfvars`, `variables.tf`).
   - Sao chép nội dung từ đoạn code trên vào `output.tf`.

2. **Kiểm tra các file khác**:
   - Đảm bảo các file `ec2.tf`, `security_groups.tf`, `route53.tf`, `terraform.tfvars`, `variables.tf`, và `vpc.tf` khớp với các phiên bản được cung cấp trong các phản hồi trước:
     - `ec2.tf`: Sử dụng `app_combined_dc/dr` với `app_combined_sg`.
     - `security_groups.tf`: Có `app_combined_sg` thay vì `app_sg`.
     - `terraform.tfvars`:
       ```hcl
       region               = "ap-southeast-1"
       project              = "non-prod-vpc"
       my_ip                = "YOUR_IP/32"  # Thay bằng IP thực của bạn
       azs                  = ["ap-southeast-1a", "ap-southeast-1b"]
       vpc_cidr             = "10.0.0.0/16"
       public_subnet_cidrs  = ["10.0.1.0/24", "10.0.2.0/24"]
       private_subnet_cidrs = ["10.0.3.0/24", "10.0.4.0/24"]
       instance_type_bastion = "t3.micro"
       instance_type_private = "t2.small"
       instance_type_nginx   = "t3.micro"
       instance_type_db      = "t3.micro"
       ami_ubuntu           = "ami-0c55b159cbfafe1f0"  # Cập nhật AMI mới nhất
       key_name             = "devops-key"
       db_name              = "appdb"
       domain               = "example.com"  # Thay bằng domain của bạn