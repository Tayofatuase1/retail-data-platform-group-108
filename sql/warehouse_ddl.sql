-- Warehouse DDL: Staging & Analytics Schemas (PostgreSQL)

CREATE SCHEMA IF NOT EXISTS staging;
CREATE SCHEMA IF NOT EXISTS analytics;

-- Production Star Schema Reference DDL (managed by dbt in analytics schema)
CREATE TABLE IF NOT EXISTS analytics.dim_customer (
	customer_sk TEXT PRIMARY KEY,
	customer_id BIGINT UNIQUE NOT NULL,
	full_name TEXT NOT NULL,
	email TEXT,
	phone TEXT,
	city TEXT,
	state TEXT,
	geopolitical_zone TEXT,
	signup_date DATE,
	is_active BOOLEAN
);

CREATE TABLE IF NOT EXISTS analytics.dim_product (
	product_sk TEXT PRIMARY KEY,
	product_id BIGINT UNIQUE NOT NULL,
	sku TEXT UNIQUE NOT NULL,
	product_name TEXT NOT NULL,
	category_name TEXT,
	current_unit_price NUMERIC(12, 2),
	cost_price NUMERIC(12, 2),
	is_active BOOLEAN
);

CREATE TABLE IF NOT EXISTS analytics.dim_date (
	date_sk INT PRIMARY KEY,
	full_date DATE UNIQUE NOT NULL,
	year INT NOT NULL,
	month INT NOT NULL,
	month_name TEXT NOT NULL,
	quarter INT NOT NULL,
	day_of_week INT NOT NULL
);

CREATE TABLE IF NOT EXISTS analytics.fact_order_items (
	order_item_sk TEXT PRIMARY KEY,
	order_item_id BIGINT UNIQUE NOT NULL,
	order_id BIGINT NOT NULL,
	customer_sk TEXT REFERENCES analytics.dim_customer(customer_sk),
	product_sk TEXT REFERENCES analytics.dim_product(product_sk),
	date_sk INT REFERENCES analytics.dim_date(date_sk),
	order_status TEXT NOT NULL,
	quantity INT NOT NULL,
	unit_price NUMERIC(12, 2) NOT NULL,
	discount_pct NUMERIC(5, 2) NOT NULL,
	net_revenue NUMERIC(14, 2) NOT NULL,
	updated_at TIMESTAMP NOT NULL
);
