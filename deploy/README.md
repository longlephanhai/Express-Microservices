# Deployment & Infrastructure (`deploy/`)

Thư mục này chứa toàn bộ hạ tầng, containerization và script triển khai (tách hoàn toàn khỏi source code `backend/`, `frontend/`, `admin/`) để dễ bảo trì và tái sử dụng cho các dự án khác.

## Cấu trúc

```text
deploy/
├── docker/
│   ├── Dockerfile.service       # Multi-stage Dockerfile chuẩn (non-root, tham số hóa qua ARG)
│   ├── docker-compose.yml       # Local/staging compose (hỗ trợ cả RDS lẫn --profile local-db)
│   └── .env.example             # Mẫu biến môi trường cho Docker Compose
├── terraform/
│   ├── modules/                 # Các Terraform modules tái sử dụng cho nhiều dự án
│   │   ├── rds/                 # VPC, Subnets 2 AZ, RDS MySQL 8.0 Multi-AZ, SSL enforced
│   │   ├── render/              # Private Services (for_each) + Gateway Web Service + Autoscaling
│   │   ├── route53/             # DNS (Vercel + Render), CAA/SPF/DMARC, HTTPS Health Check
│   │   └── monitoring/          # CloudWatch Alarms (RDS + Route 53) & SNS Email Alerts
│   ├── environments/            # Tách state & cấu hình độc lập theo từng môi trường
│   │   ├── staging/
│   │   └── prod/
│   └── README.md                # Hướng dẫn chạy Terraform chi tiết
└── scripts/
    ├── init-databases.sql       # Tạo 6 logical databases + 6 MySQL users phân quyền riêng
    └── wakeup-services.sh       # Helper ping kiểm tra các service
```

## Tái sử dụng cho dự án Node.js Microservices mới

1. Copy `deploy/` và `.github/workflows/ci-cd.yml`.
2. Giữ nguyên `deploy/terraform/modules/*` — chỉ chỉnh `core_services` / `composite_services` và biến trong `deploy/terraform/environments/{staging,prod}/`.
3. Chỉnh danh sách services ở job `detect-changes` trong `.github/workflows/ci-cd.yml`.
