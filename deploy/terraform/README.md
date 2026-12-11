# Terraform Modules & Environments

Hạ tầng được tách thành 2 lớp:
- `modules/`: Các module tái sử dụng (`rds`, `render`, `route53`, `monitoring`).
- `environments/{staging,prod}/`: Root modules tách state hoàn toàn độc lập cho từng môi trường.

## 1. Chuẩn bị

- Terraform `>= 1.5.0`
- AWS CLI / credentials (`AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`)
- Render API Key & Workspace Owner ID (`RENDER_API_KEY`, `RENDER_OWNER_ID`)
- *(Khuyên dùng)* Tạo sẵn 1 S3 bucket để bật `backend "s3"` trong `environments/<env>/main.tf` trước khi chạy nhóm hoặc CI/CD.

## 2. Triển khai theo môi trường (`staging` hoặc `prod`)

```bash
cd deploy/terraform/environments/prod   # hoặc environments/staging
cp terraform.tfvars.example terraform.tfvars
```

Chỉnh các giá trị trong `terraform.tfvars`:
- `allowed_cidr_blocks`: Điền **Render Static Outbound IPs** (lấy tại Render Dashboard) thay vì `0.0.0.0/0`.
- `container_registry_base`: Ví dụ `ghcr.io/<github-user>/<repo-name>`.
- `domain_name`: Domain đã trỏ Nameservers về AWS Route 53 (`prod`).

Export secrets qua biến môi trường (không lưu vào Git):
```bash
export TF_VAR_db_password="your-strong-rds-password"
export TF_VAR_jwt_secret="your-64-char-jwt-secret"
export TF_VAR_internal_service_secret="your-64-char-internal-secret"
export RENDER_API_KEY="rnd_..."
export RENDER_OWNER_ID="tea-..."
```

Chạy Terraform:
```bash
terraform init
terraform plan
terraform apply
```

## 3. Tạo 6 Logical Databases & 6 Users riêng trên RDS

Sau khi RDS tạo xong (`rds_endpoint` trong output), chạy script SQL qua TLS:
```bash
# Sửa mật khẩu trong deploy/scripts/init-databases.sql trước khi chạy
mysql -h <rds_host> -u dbadmin -p --ssl-mode=REQUIRED < ../../../scripts/init-databases.sql
```
