# Terraform – tạo VPS trên AWS

Tạo tự động:

| Tài nguyên | Mục đích |
|---|---|
| VPC, public subnet, Internet Gateway, route table | Mạng riêng cho dự án |
| Security Group | Mở 80/443 cho mọi người; 22, 3000 (Grafana), 9090 (Prometheus), 8080 (Jenkins) chỉ cho `ssh_allowed_cidr` |
| Key pair | Gắn SSH public key của bạn vào VPS |
| EC2 Ubuntu 22.04 | VPS chạy dự án (mặc định `t3.micro`, ổ 20GB gp3, swap 2GB) |
| Elastic IP | IP public cố định |
| `../ansible/inventory.ini` | File inventory sinh tự động cho Ansible |

## Chuẩn bị (1 lần)

1. Tạo tài khoản AWS, vào **IAM → Users → Create user**, gán quyền `AmazonEC2FullAccess`, tạo **Access key** (loại CLI).
2. Khai báo access key cho máy:
   ```powershell
   aws configure
   ```
   Region: `ap-southeast-1`, output: `json`. Kiểm tra: `aws sts get-caller-identity`
3. Cài Terraform: `winget install HashiCorp.Terraform` (mở terminal mới sau khi cài).
4. Có SSH key: `~/.ssh/id_ed25519(.pub)`. Chưa có thì tạo: `ssh-keygen -t ed25519`

## Chạy

```powershell
cd terraform
Copy-Item terraform.tfvars.example terraform.tfvars   # sửa ssh_allowed_cidr = "<IP của bạn>/32"
terraform init
terraform plan
terraform apply
```

Xong sẽ in ra `public_ip`, `ssh_command`, `app_url`. Thử SSH:

```powershell
ssh -i ~/.ssh/id_ed25519 ubuntu@<public_ip>
```

## Xoá hạ tầng (tránh tốn tiền)

```powershell
terraform destroy
```

> Lưu ý: Elastic IP được tính phí khi VPS bị stop/xoá mà IP vẫn giữ. Không dùng nữa thì `terraform destroy`.
> Không commit `terraform.tfvars`, `*.tfstate` (đã có trong `.gitignore`).
