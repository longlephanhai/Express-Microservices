-- Logical Database-per-Service initialization for AWS RDS MySQL 8.0 / local MySQL
-- Run once as RDS master user over TLS:
--   mysql -h <RDS_HOST> -u dbadmin -p --ssl-mode=REQUIRED < deploy/scripts/init-databases.sql
--
-- IMPORTANT: Replace 'CHANGE_ME_STRONG_PASSWORD' (or use per-service passwords) before running on RDS.

CREATE DATABASE IF NOT EXISTS brand_db CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
CREATE DATABASE IF NOT EXISTS category_db CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
CREATE DATABASE IF NOT EXISTS product_db CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
CREATE DATABASE IF NOT EXISTS user_db CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
CREATE DATABASE IF NOT EXISTS cart_db CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
CREATE DATABASE IF NOT EXISTS order_db CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

CREATE USER IF NOT EXISTS 'brand_svc'@'%' IDENTIFIED BY 'CHANGE_ME_STRONG_PASSWORD' REQUIRE SSL;
CREATE USER IF NOT EXISTS 'category_svc'@'%' IDENTIFIED BY 'CHANGE_ME_STRONG_PASSWORD' REQUIRE SSL;
CREATE USER IF NOT EXISTS 'product_svc'@'%' IDENTIFIED BY 'CHANGE_ME_STRONG_PASSWORD' REQUIRE SSL;
CREATE USER IF NOT EXISTS 'user_svc'@'%' IDENTIFIED BY 'CHANGE_ME_STRONG_PASSWORD' REQUIRE SSL;
CREATE USER IF NOT EXISTS 'cart_svc'@'%' IDENTIFIED BY 'CHANGE_ME_STRONG_PASSWORD' REQUIRE SSL;
CREATE USER IF NOT EXISTS 'order_svc'@'%' IDENTIFIED BY 'CHANGE_ME_STRONG_PASSWORD' REQUIRE SSL;

GRANT ALL PRIVILEGES ON brand_db.* TO 'brand_svc'@'%';
GRANT ALL PRIVILEGES ON category_db.* TO 'category_svc'@'%';
GRANT ALL PRIVILEGES ON product_db.* TO 'product_svc'@'%';
GRANT ALL PRIVILEGES ON user_db.* TO 'user_svc'@'%';
GRANT ALL PRIVILEGES ON cart_db.* TO 'cart_svc'@'%';
GRANT ALL PRIVILEGES ON order_db.* TO 'order_svc'@'%';

FLUSH PRIVILEGES;

