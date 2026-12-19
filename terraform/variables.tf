variable "aws_region" {
  description = "AWS region (ap-southeast-1 = Singapore, gần Việt Nam)"
  type        = string
  default     = "ap-southeast-1"
}

variable "project_name" {
  description = "Tiền tố đặt tên cho tài nguyên"
  type        = string
  default     = "todo-app"
}

variable "instance_type" {
  description = "Loại EC2. t3.micro (1GB RAM) thuộc free tier; t3.small (2GB) chạy app + monitoring thoải mái hơn"
  type        = string
  default     = "t3.micro"
}

variable "root_volume_size" {
  description = "Dung lượng ổ cứng (GB). Free tier cho tối đa 30GB"
  type        = number
  default     = 20
}

variable "public_key_path" {
  description = "Đường dẫn SSH public key gắn vào VPS"
  type        = string
  default     = "~/.ssh/id_ed25519.pub"
}

variable "private_key_path" {
  description = "Đường dẫn SSH private key (chỉ dùng để ghi vào inventory Ansible)"
  type        = string
  default     = "~/.ssh/id_ed25519"
}

variable "ssh_allowed_cidr" {
  description = "Dải IP được SSH và xem các cổng quản trị (Grafana, Prometheus, Jenkins). Nên đặt IP của bạn, vd 1.2.3.4/32"
  type        = string
  default     = "0.0.0.0/0"
}

variable "admin_ports" {
  description = "Cổng quản trị chỉ mở cho ssh_allowed_cidr: Grafana 3000, Prometheus 9090, Jenkins 8080"
  type        = list(number)
  default     = [3000, 9090, 8080]
}

variable "vpc_cidr" {
  type    = string
  default = "10.0.0.0/16"
}

variable "public_subnet_cidr" {
  type    = string
  default = "10.0.1.0/24"
}
