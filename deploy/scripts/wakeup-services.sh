terraform init
terraform plan --var-file "terraform.tfvars"
terraform apply --var-file "terraform.tfvars"
terraform destroy --var-file "terraform.tfvars"


SERVICES=(
  "https://prod-api-gateway-0jqw.onrender.com"
  "https://prod-brand-service.onrender.com"
  "https://prod-category-service.onrender.com"
  "https://prod-product-service.onrender.com"
  "https://prod-user-service-3kdq.onrender.com"
  "https://prod-cart-service.onrender.com"
  "https://prod-order-service.onrender.com"
)

for url in "${SERVICES[@]}"; do
  echo "Waking up: $url ..."
  curl -s -m 60 "$url" > /dev/null &
done
wait
echo "==> Tất cả các server đã được kích hoạt!"