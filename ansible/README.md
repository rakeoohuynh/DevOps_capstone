# Ansible – cài đặt VPS và deploy

| Role | Làm gì |
|---|---|
| `common` | Cập nhật apt, cài git/curl…, timezone, swap 2GB |
| `docker` | Cài Docker Engine + Compose plugin (repo chính thức), giới hạn log |
| `deploy` | Clone repo vào `/opt/todo-app`, tạo `.env`, `docker compose up` (build hoặc pull image) |
| `monitoring` | Chạy Prometheus, Grafana, node-exporter, cAdvisor, mongodb-exporter |

Cuối playbook tự kiểm tra `http://localhost/` và `/api/health` trên VPS.

Đã chạy thử vào một container Ubuntu 22.04 (systemd, SSH) đóng vai VPS: cả hai chế độ `build` và `pull` đều deploy thành công
app và monitoring. Chưa chạy trên VPS thật.

## Chuẩn bị

Ansible **không chạy trực tiếp trên Windows**: dùng **WSL (Ubuntu)**.

```bash
# Trong WSL
sudo apt update && sudo apt install -y ansible
cd /mnt/c/.../mern-todo-app/ansible
# Thư mục trên /mnt/c cho mọi user ghi nên Ansible bỏ qua ansible.cfg; phải chỉ rõ (mỗi lần mở terminal mới)
export ANSIBLE_CONFIG="$PWD/ansible.cfg"
ansible-galaxy collection install -r requirements.yml

# SSH key: copy sang WSL vì key trên ổ /mnt/c không chmod 600 được
mkdir -p ~/.ssh && cp /mnt/c/Users/<user>/.ssh/id_ed25519* ~/.ssh/ && chmod 600 ~/.ssh/id_ed25519
```

1. `inventory.ini`: Terraform tự sinh sau `terraform apply` (hoặc copy từ `inventory.ini.example`).
2. Secrets:
   ```bash
   cp group_vars/all/vault.yml.example group_vars/all/vault.yml   # điền giá trị
   ansible-vault encrypt group_vars/all/vault.yml
   ```
3. Kiểm tra kết nối: `ansible app -m ping`

## Chạy

```bash
ansible-playbook playbook.yml --ask-vault-pass
# Deploy nhánh khác (khi main chưa có code):
ansible-playbook playbook.yml --ask-vault-pass -e app_repo_branch=feature/ansible
# Chỉ deploy lại app / chỉ monitoring:
ansible-playbook playbook.yml --ask-vault-pass --tags deploy
ansible-playbook playbook.yml --ask-vault-pass --tags monitoring
# Dùng image từ Docker Hub (sau khi có CI/CD):
ansible-playbook playbook.yml --ask-vault-pass -e deploy_mode=pull -e docker_username=<user>
```

> Chế độ `build` build React ngay trên VPS: với t3.micro lần đầu mất 5–10 phút.
