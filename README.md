# DevOps Capstone – MERN Todo App

Dự án cuối khóa DevOps (Cybersoft): đóng gói và triển khai tự động ứng dụng **Todo List** gồm
**ReactJS** (frontend), **ExpressJS** (backend) và **MongoDB** (database) lên VPS **AWS EC2**.

| Yêu cầu đề bài | Thực hiện | Thư mục / file |
|---|---|---|
| Cài đặt ứng dụng bằng Docker | Mọi thành phần (app, DB, monitoring, Jenkins) chạy trong container | — |
| Dockerfile + docker-compose | Dockerfile backend, Dockerfile frontend (multi-stage + Nginx), compose 3 service | [`backend/Dockerfile`](backend/Dockerfile), [`frontend/Dockerfile`](frontend/Dockerfile), [`docker-compose.yml`](docker-compose.yml) |
| CI/CD GitHub Actions | Build → push Docker Hub → deploy VPS → health check | [`.github/workflows/ci-cd.yml`](.github/workflows/ci-cd.yml) |
| CI/CD Jenkins | Pipeline cùng luồng, Jenkins chạy bằng Docker | [`Jenkinsfile`](Jenkinsfile), [`jenkins/`](jenkins/) |
| Monitoring Grafana + Prometheus | Phần cứng VPS (node-exporter), container (cAdvisor), MongoDB (mongodb-exporter), dashboard + alert | [`monitoring/`](monitoring/) |
| Terraform tạo VPS | VPC, subnet, security group, EC2 Ubuntu, Elastic IP, sinh inventory Ansible | [`terraform/`](terraform/) |
| Ansible cài đặt + deploy | Cài Docker, clone source, tạo `.env`, chạy app + monitoring | [`ansible/`](ansible/) |

---

## Kiến trúc

```mermaid
flowchart LR
    dev[Developer] -- git push --> gh[GitHub repo]
    gh --> gha[GitHub Actions]
    gh --> jk[Jenkins]
    gha -- build & push --> hub[(Docker Hub)]
    jk -- build & push --> hub
    gha -- SSH: deploy.sh --> vps
    jk -- SSH: deploy.sh --> vps

    tf[Terraform] -- tạo EC2, EIP, SG --> vps
    an[Ansible] -- cài Docker, deploy --> vps

    subgraph vps[VPS AWS EC2 - Ubuntu 22.04]
        direction LR
        user((Người dùng)) -- :80 --> fe[frontend<br/>Nginx + React]
        fe -- /api --> be[backend<br/>Express :8000]
        be --> db[(MongoDB<br/>volume)]
        prom[Prometheus :9090] --> ne[node-exporter]
        prom --> ca[cAdvisor]
        prom --> me[mongodb-exporter] --> db
        graf[Grafana :3000] --> prom
    end
```

- Nginx trong container frontend phục vụ file React đã build và **proxy `/api`** sang backend, nên frontend
  gọi API bằng đường dẫn tương đối (`/api`) và chạy được ở mọi môi trường mà không cần build lại.
- MongoDB không mở cổng ra internet; dữ liệu nằm trong Docker volume `mongo_data`.
- Cổng quản trị (22, 3000, 9090, 8080) chỉ mở cho IP khai báo trong Terraform (`ssh_allowed_cidr`).

## Cấu trúc thư mục

```
.
├── backend/                 # ExpressJS API + Dockerfile
├── frontend/                # ReactJS + Dockerfile + nginx.conf
├── docker-compose.yml       # mongo + backend + frontend
├── .env.example             # biến môi trường cho docker-compose
├── monitoring/              # Prometheus, Grafana, exporters (compose riêng)
├── terraform/               # Tạo hạ tầng AWS
├── ansible/                 # Cài đặt VPS + deploy
├── .github/workflows/       # GitHub Actions
├── Jenkinsfile              # Jenkins pipeline
├── jenkins/                 # Chạy Jenkins bằng Docker
├── scripts/deploy.sh        # Script deploy trên VPS (CI/CD dùng chung)
└── docs/CICD.md             # Hướng dẫn cấu hình secrets/credentials CI/CD
```

## Công nghệ

| Lớp | Công nghệ |
|---|---|
| Frontend | React 18, React Router, MUI, Tailwind, Axios → Nginx 1.27 |
| Backend | Node 18, Express 4, Mongoose 6, JWT, bcrypt, Nodemailer |
| Database | MongoDB 6 |
| Container | Docker, Docker Compose |
| CI/CD | GitHub Actions, Jenkins, Docker Hub |
| Hạ tầng | Terraform (AWS provider 5.x), AWS EC2 + Elastic IP |
| Cấu hình | Ansible (+ ansible-vault) |
| Giám sát | Prometheus, Grafana, node-exporter, cAdvisor, mongodb-exporter |

---

## Chạy dự án theo từng môi trường

Thứ tự khuyến nghị: **Localhost → Docker Desktop → VPS**.

### 1. Localhost (không Docker)

Cần Node 18+ và MongoDB chạy ở `localhost:27017`.

```bash
# Backend
cd backend
cp .env.example .env        # sửa JWT_SECRET, Gmail...
npm install
npm start                   # http://localhost:8000

# Frontend (terminal khác)
cd frontend
npm install
npm start                   # http://localhost:3000, tự proxy /api sang :8000
```

### 2. Docker Desktop

```bash
cp .env.example .env        # sửa JWT_SECRET (bắt buộc), Gmail (tuỳ chọn)
docker compose up -d --build
```

- Web: http://localhost (đổi `APP_PORT` trong `.env` nếu cổng 80 bận)
- Health check: http://localhost/api/health → `{"status":"ok","db":"up"}`
- Lần build đầu mất khoảng 5 phút (tải image, `npm ci`, build React).

Thêm monitoring:

```bash
cd monitoring
cp .env.example .env        # đặt GRAFANA_ADMIN_PASSWORD
docker compose up -d
```

### 3. VPS AWS (tự động hoàn toàn)

```
Terraform (tạo VPS) ─► Ansible (cài đặt + deploy lần đầu) ─► CI/CD (deploy mỗi lần push)
```

**Bước 1 – Terraform tạo VPS** (chi tiết: [`terraform/README.md`](terraform/README.md))

```bash
aws configure                                  # access key IAM
cd terraform
cp terraform.tfvars.example terraform.tfvars   # đặt ssh_allowed_cidr = "<IP của bạn>/32"
terraform init
terraform apply                                # in ra public_ip, sinh ../ansible/inventory.ini
```

**Bước 2 – Ansible cài đặt và deploy** (chi tiết: [`ansible/README.md`](ansible/README.md), chạy trong WSL/Linux)

```bash
cd ansible
ansible-galaxy collection install -r requirements.yml
cp group_vars/all/vault.yml.example group_vars/all/vault.yml   # điền secrets
ansible-vault encrypt group_vars/all/vault.yml
ansible app -m ping
ansible-playbook playbook.yml --ask-vault-pass
```

Kết quả: app tại `http://<public_ip>`, Grafana `:3000`, Prometheus `:9090`.

**Bước 3 – CI/CD** (chi tiết: [`docs/CICD.md`](docs/CICD.md))

- GitHub Actions: thêm secrets `DOCKERHUB_USERNAME`, `DOCKERHUB_TOKEN`, `VPS_HOST`, `VPS_SSH_KEY`.
  Mỗi lần push vào `main`: build → push Docker Hub → deploy → health check.
- Jenkins: `cd jenkins && docker compose up -d --build`, tạo credentials `dockerhub`, `vps-ssh`, `vps-host`,
  tạo job Pipeline trỏ tới `Jenkinsfile`.

---

## Biến môi trường

File `.env` ở thư mục gốc (xem [`.env.example`](.env.example)):

| Biến | Ý nghĩa | Mặc định |
|---|---|---|
| `DOCKER_USERNAME` | Tên Docker Hub, dùng đặt tên image | `local` |
| `IMAGE_TAG` | Tag image khi deploy | `latest` |
| `APP_PORT` | Cổng public của web | `80` |
| `MONGO_DB` | Tên database | `todoapp` |
| `JWT_SECRET` | Khoá ký JWT (**bắt buộc**) | — |
| `GMAIL_USERNAME` / `GMAIL_PASSWORD` | Gửi email quên mật khẩu (Gmail **App Password**) | trống |
| `CLIENT_URL` | URL web, dùng trong link reset mật khẩu | `http://localhost` |

Frontend có thể ghi đè địa chỉ API lúc build bằng `REACT_APP_API_URL` (mặc định `/api`).

## Cổng sử dụng

| Cổng | Dịch vụ | Truy cập |
|---|---|---|
| 80 | Web (Nginx → React, `/api` → backend) | Public |
| 3000 | Grafana | Chỉ IP quản trị |
| 9090 | Prometheus | Chỉ IP quản trị |
| 8080 | Jenkins (nếu chạy trên VPS) | Chỉ IP quản trị |
| 22 | SSH | Chỉ IP quản trị |
| 8000, 27017, 9100, 9216 | Backend, MongoDB, exporters | Nội bộ Docker network |

## Monitoring

Dashboard **Todo App - Overview** được nạp sẵn vào Grafana:

- **Phần cứng VPS:** CPU %, RAM %, Disk %, uptime, load, network
- **Containers:** CPU và RAM của từng container
- **MongoDB:** trạng thái UP/DOWN, số kết nối, operations/s, dung lượng dữ liệu, bộ nhớ

Cảnh báo Prometheus: target down, MongoDB down, CPU > 85%, RAM > 90%, disk > 85%.
Chi tiết: [`monitoring/README.md`](monitoring/README.md).

## Ảnh chạy thử

Chạy trên máy cá nhân bằng Docker Desktop (localhost), không phải VPS. Số liệu "Phần cứng VPS" trong ảnh Grafana là của máy ảo Linux bên trong Docker Desktop.

**Ứng dụng sau khi đăng nhập**

![Ứng dụng sau khi đăng nhập](docs/screenshots/02-todo-app.png)

**Trang đăng nhập**

![Trang đăng nhập](docs/screenshots/01-login.png)

**Các container đang chạy (kết quả `docker ps`, chỉ lọc container của dự án)**

![Các container đang chạy (kết quả docker ps, chỉ lọc container của dự án)](docs/screenshots/03-docker-ps.png)

**Prometheus: các nguồn số liệu**

![Prometheus: các nguồn số liệu](docs/screenshots/04-prometheus-targets.png)

**Prometheus: các cảnh báo**

![Prometheus: các cảnh báo](docs/screenshots/05-prometheus-alerts.png)

**Grafana: dashboard Todo App - Overview**

![Grafana: dashboard Todo App - Overview](docs/screenshots/06-grafana-dashboard.png)

**GitHub Actions: build và push thành công, bỏ qua deploy vì chưa có VPS**

![GitHub Actions: build và push thành công, bỏ qua deploy vì chưa có VPS](docs/screenshots/08-github-actions.png)

**Jenkins (chạy trên localhost): build và push thành công, bỏ qua deploy vì chưa có VPS**

![Jenkins (chạy trên localhost): build và push thành công, bỏ qua deploy vì chưa có VPS](docs/screenshots/07-jenkins-pipeline.png)

## Thay đổi so với source mẫu

| File | Thay đổi | Lý do |
|---|---|---|
| `frontend/src/Axios/axios.js` | `baseURL` từ `http://localhost:8000/api` → `/api` | Chạy được trên Docker/VPS qua Nginx proxy |
| `frontend/package.json` | Thêm `"proxy": "http://localhost:8000"` | Localhost dev vẫn gọi được backend |
| `backend/server.js` | Port mặc định 8000, thêm `GET /api/health` | Khớp frontend, dùng cho healthcheck |
| `backend/controllers/forgotPasswordController.js` | Link reset lấy từ `CLIENT_URL` | Trước đây gán cứng domain của tác giả gốc |
| `Task.jsx`, `CreateTask.jsx`, `taskReducer.js`, `taskController.js`, `taskRoute.js` | Nút xoá gọi `DELETE /api/task/removeTask/:id`, chỉ xoá task của chính mình | Trước đây chỉ xoá trên giao diện, tải lại trang là task hiện lại |
| `backend/package.json` | Thêm script `start` | Chạy chuẩn bằng `npm start` |

## Bảo mật

- Không commit file `.env`, `terraform.tfvars`, `*.tfstate`, `ansible/inventory.ini`, `ansible/group_vars/all/vault.yml` (đã có trong `.gitignore`).
- Secrets CI/CD lưu trong GitHub Secrets và Jenkins Credentials; secrets Ansible mã hoá bằng `ansible-vault`.
- Container backend chạy bằng user không phải root; MongoDB không public.

## Dọn dẹp

```bash
docker compose down                 # dừng app (giữ dữ liệu)
docker compose down -v              # dừng và xoá cả dữ liệu MongoDB
cd terraform && terraform destroy   # xoá toàn bộ hạ tầng AWS (tránh phát sinh phí)
```
