# Monitoring – Prometheus + Grafana

| Thành phần | Theo dõi | Cổng |
|---|---|---|
| Prometheus | Thu thập metrics, cảnh báo (`prometheus/alert.rules.yml`) | 9090 |
| Grafana | Dashboard **Todo App - Overview** (tự nạp sẵn) | 3000 |
| node-exporter | Phần cứng VPS: CPU, RAM, disk, network, uptime | nội bộ 9100 |
| cAdvisor | CPU/RAM từng container | nội bộ 8080 |
| mongodb-exporter | Trạng thái MongoDB: up/down, kết nối, ops/s, dung lượng, RAM | nội bộ 9216 |

## Chạy

App phải chạy trước (tạo network `todo-net`):

```bash
docker compose up -d                  # ở thư mục gốc
cd monitoring
GRAFANA_ADMIN_PASSWORD=matkhau docker compose up -d
```

- Grafana: `http://<IP>:3000` → đăng nhập `admin` → Dashboards → Todo App → **Todo App - Overview**
- Prometheus: `http://<IP>:9090` → Status → Targets (tất cả phải **UP**)

Muốn thêm dashboard cộng đồng: Grafana → Dashboards → New → Import, nhập ID
`1860` (Node Exporter Full), `14282` (cAdvisor), `2583` (MongoDB).

> Đã chạy thử trên Docker Desktop (Windows). Khi đó số liệu "phần cứng" là của máy ảo Linux bên trong Docker Desktop,
> không phải của Windows. Trên VPS Linux thì là số liệu thật của VPS.
