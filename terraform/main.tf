# ---------- Ubuntu 22.04 LTS AMI mới nhất (của Canonical) ----------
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

# ---------- SSH key ----------
resource "aws_key_pair" "deployer" {
  key_name   = "${var.project_name}-key"
  public_key = file(pathexpand(var.public_key_path))
}

# ---------- EC2 (VPS) ----------
resource "aws_instance" "app" {
  ami                    = data.aws_ami.ubuntu.id
  instance_type          = var.instance_type
  subnet_id              = aws_subnet.public.id
  vpc_security_group_ids = [aws_security_group.app.id]
  key_name               = aws_key_pair.deployer.key_name

  root_block_device {
    volume_size           = var.root_volume_size
    volume_type           = "gp3"
    delete_on_termination = true
  }

  # Chỉ chuẩn bị tối thiểu; cài Docker và deploy do Ansible đảm nhận
  user_data = <<-EOF
    #!/bin/bash
    hostnamectl set-hostname ${var.project_name}
    # Tạo 2GB swap để build/chạy container ổn định trên máy RAM nhỏ
    if [ ! -f /swapfile ]; then
      fallocate -l 2G /swapfile && chmod 600 /swapfile
      mkswap /swapfile && swapon /swapfile
      echo '/swapfile none swap sw 0 0' >> /etc/fstab
    fi
  EOF

  metadata_options {
    http_tokens = "required" # IMDSv2
  }

  tags = { Name = "${var.project_name}-server" }
}

# ---------- Elastic IP: IP public cố định, không đổi khi stop/start ----------
resource "aws_eip" "app" {
  instance = aws_instance.app.id
  domain   = "vpc"

  tags = { Name = "${var.project_name}-eip" }

  depends_on = [aws_internet_gateway.main]
}

# ---------- Sinh inventory cho Ansible ----------
resource "local_file" "ansible_inventory" {
  filename        = "${path.module}/../ansible/inventory.ini"
  file_permission = "0644"
  content         = <<-EOT
    [app]
    ${aws_eip.app.public_ip} ansible_user=ubuntu ansible_ssh_private_key_file=${var.private_key_path}

    [app:vars]
    ansible_python_interpreter=/usr/bin/python3
  EOT
}
