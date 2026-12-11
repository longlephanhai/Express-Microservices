# Express Microservices with Docker, AWS RDS & Render

Dự án Express Microservices được đóng gói bằng Docker và hỗ trợ triển khai hạ tầng đám mây (AWS RDS MySQL + Render) thông qua **Terraform**.

---

## 🏗️ Kiến trúc các Services

| Service | Port nội bộ | Port host | Entrypoint | Mô tả |
| :--- | :--- | :--- | :--- | :--- |
| **API Gateway** | `3000` | `3000` | `dist/gateway/index.js` | Reverse proxy & Swagger Docs |
| **Brand Service** | `3001` | `3001` | `dist/modules/brand/server.js` | Quản lý thương hiệu |
| **Category Service** | `3002` | `3002` | `dist/modules/category/server.js` | Quản lý danh mục |
| **Product Service** | `3003` | `3003` | `dist/modules/product/server.js` | Quản lý sản phẩm (gọi RPC Brand & Category) |
| **User Service** | `3004` | `3004` | `dist/modules/user/server.js` | Quản lý tài khoản & JWT Auth |
| **Cart Service** | `3005` | `3005` | `dist/modules/cart/server.js` | Quản lý giỏ hàng |
| **Order Service** | `3006` | `3006` | `dist/modules/orders/server.js` | Quản lý đơn hàng |
| **AWS RDS MySQL** | `3306` | `3306` | Managed RDS Instance | Cơ sở dữ liệu chính (Terraform, không dùng Aurora) |

---

## 📁 Cấu trúc Thư mục

```text
├── .github/workflows/       # GitHub Actions CI/CD (build, scan, deploy)
├── deploy/
│   ├── docker/              # Dockerfile.service tái sử dụng & docker-compose.yml
│   ├── terraform/           # IaC cho AWS RDS Multi-AZ, Render, Route 53 & CloudWatch
│   └── scripts/             # init-databases.sql & helper scripts
├── backend/                 # Mã nguồn API Gateway & 6 Microservices
├── frontend/                # Next.js Storefront
└── admin/                   # React Admin Portal
```

---

## ☁️ Triển khai Hạ tầng Đám mây với Terraform

MySQL không còn chạy trong Docker container cục bộ mà được triển khai trên **AWS RDS MySQL** (Standard RDS Multi-AZ, không dùng Aurora). Các microservices được triển khai lên **Render** (`api-gateway` Web Service + 6 Private Services) và quản lý DNS qua **Route 53**.

Chi tiết xem tại [deploy/terraform/README.md](file:///home/long/Express-Microservices/deploy/terraform/README.md) và [deploy/README.md](file:///home/long/Express-Microservices/deploy/README.md).

Tóm tắt các bước:
```bash
cd deploy/terraform/environments/prod
cp terraform.tfvars.example terraform.tfvars
# Điền cấu hình và export TF_VAR_* secrets
terraform init
terraform apply
```

---

## 🚀 Khởi chạy Microservices bằng Docker Compose (Local)

### 1. Cấu hình môi trường
```bash
cp deploy/docker/.env.example deploy/docker/.env
# Chỉnh sửa DB_HOST (hoặc dùng --profile local-db), DB_PASSWORD, JWT_SECRET, INTERNAL_SERVICE_SECRET
```

### 2. Khởi động các microservices
```bash
# Chạy kèm MySQL local (offline dev)
docker compose -f deploy/docker/docker-compose.yml --profile local-db up -d --build

# Hoặc kết nối AWS RDS (bỏ MySQL local)
docker compose -f deploy/docker/docker-compose.yml up -d --build
```

### 3. Kiểm tra trạng thái containers
```bash
docker compose -f deploy/docker/docker-compose.yml ps
```

### 4. Xem logs của một service cụ thể
```bash
# Xem log API Gateway
docker compose -f deploy/docker/docker-compose.yml logs -f api-gateway

# Xem log Product Service
docker compose -f deploy/docker/docker-compose.yml logs -f product-service
```

### 5. Dừng hệ thống
```bash
docker compose -f deploy/docker/docker-compose.yml down
```

---

## 🌐 Các Endpoint quan trọng

- **API Gateway**: [http://localhost:3000](http://localhost:3000)
- **API Gateway Health Check**: [http://localhost:3000/health](http://localhost:3000/health)
- **Swagger UI Documentation**: [http://localhost:3000/api-docs](http://localhost:3000/api-docs)
- **Brand Service**: [http://localhost:3001/health](http://localhost:3001/health)
- **Category Service**: [http://localhost:3002/health](http://localhost:3002/health)
- **Product Service**: [http://localhost:3003/product](http://localhost:3003/product)
- **User Service**: [http://localhost:3004/health](http://localhost:3004/health)
- **Cart Service**: [http://localhost:3005/health](http://localhost:3005/health)
- **Order Service**: [http://localhost:3006/health](http://localhost:3006/health)
