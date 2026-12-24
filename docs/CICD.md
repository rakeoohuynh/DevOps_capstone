# CI/CD – GitHub Actions và Jenkins

Cả hai pipeline làm cùng một luồng:

```
push code ─► build image backend + frontend ─► push Docker Hub (tag = commit SHA + latest)
          ─► SSH vào VPS: git pull + scripts/deploy.sh (docker compose pull && up -d)
          ─► health check http://<VPS>/api/health
```

Điều kiện: VPS đã được **Terraform** tạo và **Ansible** cài đặt lần đầu (có Docker, `/opt/todo-app`, file `.env`).

## Chuẩn bị chung

1. **Docker Hub**: tạo tài khoản → Account settings → Personal access tokens → tạo token quyền *Read & Write*.
2. **SSH key cho CI**: dùng chính private key đã gắn vào VPS (`~/.ssh/id_ed25519`), hoặc tạo key riêng rồi thêm public key vào `~/.ssh/authorized_keys` của user `ubuntu` trên VPS.

## GitHub Actions – `.github/workflows/ci-cd.yml`

GitHub repo → **Settings → Secrets and variables → Actions → New repository secret**:

| Secret | Giá trị |
|---|---|
| `DOCKERHUB_USERNAME` | username Docker Hub |
| `DOCKERHUB_TOKEN` | access token Docker Hub |
| `VPS_HOST` | IP (Elastic IP) hoặc domain VPS |
| `VPS_SSH_KEY` | **toàn bộ** nội dung private key (cả dòng BEGIN/END) |
| `VPS_USER` | (tuỳ chọn) mặc định `ubuntu` |

Chưa có VPS thì không cần khai báo các secret `VPS_*`: workflow vẫn build và push image, job deploy tự bỏ qua (skipped).
Khi có VPS, thêm đủ `VPS_HOST` và `VPS_SSH_KEY` là deploy tự bật lại.

Khi nào chạy:

| Sự kiện | Build | Push | Deploy |
|---|---|---|---|
| Pull request vào `main` | ✔ | | |
| Push vào `main` | ✔ | ✔ | ✔ |
| Chạy tay: Actions → CI/CD → **Run workflow** (chọn nhánh) | ✔ | ✔ | ✔ (deploy nhánh đó) |

## Jenkins – `Jenkinsfile`

### 1. Chạy Jenkins bằng Docker (trên máy bạn)

```powershell
cd jenkins
docker compose up -d --build
docker exec jenkins cat /var/jenkins_home/secrets/initialAdminPassword
```

Cổng 8080 đang bận thì tạo file `jenkins/.env` với `JENKINS_PORT=8081` rồi mở cổng 8081.

Mở http://localhost:8080 → nhập mật khẩu → *Install suggested plugins* → tạo user admin.
(Plugin cần cho pipeline đã được cài sẵn qua `plugins.txt`.)

### 2. Tạo credentials

Manage Jenkins → Credentials → System → Global → **Add Credentials**:

| ID | Kind | Nội dung |
|---|---|---|
| `dockerhub` | Username with password | username Docker Hub + access token |
| `vps-ssh` | SSH Username with private key | username `ubuntu`, private key VPS |
| `vps-host` | Secret text | IP hoặc domain VPS |

Chưa có VPS thì chỉ cần `dockerhub`: pipeline vẫn build và push image, tự bỏ qua deploy.

### 3. Tạo job

New Item → **Pipeline** (hoặc *Multibranch Pipeline*) →
Pipeline script from SCM → Git → `https://github.com/rakeoohuynh/DevOps_capstone.git` →
Branch `*/main` → Script path `Jenkinsfile` → Save → **Build Now**.

Tự động chạy khi push: bật *GitHub hook trigger for GITScm polling* và thêm webhook trong GitHub
(`http://<jenkins>/github-webhook/`). Jenkins chạy ở máy cá nhân thì GitHub không gọi vào được:
dùng *Poll SCM* với lịch `H/5 * * * *` thay thế.

## Deploy tay (không qua CI)

```bash
ssh ubuntu@<VPS> 'cd /opt/todo-app && git pull && bash scripts/deploy.sh <dockerhub_user> latest'
```
