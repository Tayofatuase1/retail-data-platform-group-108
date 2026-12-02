import os
import pandas as pd
from sqlalchemy import create_engine
from sqlalchemy.engine import URL
from dotenv import load_dotenv

load_dotenv()

source_url = URL.create(
    drivername="postgresql+psycopg2",
    username=os.getenv("SOURCE_DB_USER"),
    password=os.getenv("SOURCE_DB_PASSWORD"),
    host=os.getenv("SOURCE_DB_HOST"),
    port=int(os.getenv("SOURCE_DB_PORT")),
    database=os.getenv("SOURCE_DB_NAME"),
    query={"sslmode": "require"},
)

engine = create_engine(source_url)

with engine.connect() as conn:
    print("=== 1. CUSTOMERS CHECKS ===")
    print(pd.read_sql("""
        SELECT 
            COUNT(*) AS total_rows,
            COUNT(DISTINCT email) AS unique_emails,
            COUNT(DISTINCT LOWER(TRIM(email))) AS clean_unique_emails,
            SUM(CASE WHEN email IS NULL OR TRIM(email) = '' THEN 1 ELSE 0 END) AS null_emails,
            SUM(CASE WHEN phone IS NULL OR TRIM(phone) = '' THEN 1 ELSE 0 END) AS null_phones
        FROM shop.customers;
    """, conn))

    print("\n=== 2. ADDRESSES CHECKS ===")
    print(pd.read_sql("""
        SELECT 
            COUNT(*) AS total_rows,
            SUM(CASE WHEN city IS NULL OR TRIM(city) = '' THEN 1 ELSE 0 END) AS null_cities,
            SUM(CASE WHEN state IS NULL OR TRIM(state) = '' THEN 1 ELSE 0 END) AS null_states,
            COUNT(DISTINCT country) AS distinct_countries
        FROM shop.addresses;
    """, conn))
    print(pd.read_sql("SELECT DISTINCT country FROM shop.addresses;", conn))

    print("\n=== 3. PRODUCTS CHECKS ===")
    print(pd.read_sql("""
        SELECT product_id, sku, product_name, unit_price, cost_price, category_id
        FROM shop.products 
        WHERE unit_price <= 0 OR cost_price < 0 OR cost_price > unit_price OR category_id IS NULL;
    """, conn))

    print("\n=== 4. ORDERS CHECKS ===")
    print(pd.read_sql("""
        SELECT status, COUNT(*) AS cnt, MIN(total_amount) AS min_amt, MAX(total_amount) AS max_amt
        FROM shop.orders
        GROUP BY status
        ORDER BY cnt DESC;
    """, conn))

    print("\n=== 5. ORDER ITEMS CHECKS ===")
    print(pd.read_sql("""
        SELECT 
            COUNT(*) AS total_rows,
            SUM(CASE WHEN quantity <= 0 THEN 1 ELSE 0 END) AS bad_qty,
            SUM(CASE WHEN unit_price <= 0 THEN 1 ELSE 0 END) AS bad_price,
            SUM(CASE WHEN discount_pct < 0 OR discount_pct > 100 OR discount_pct IS NULL THEN 1 ELSE 0 END) AS weird_discount
        FROM shop.order_items;
    """, conn))

    print("\n=== 6. PAYMENTS CHECKS ===")
    print(pd.read_sql("""
        SELECT payment_method, payment_status, COUNT(*) AS cnt, MIN(amount) AS min_amt
        FROM shop.payments
        GROUP BY payment_method, payment_status
        ORDER BY payment_method, payment_status;
    """, conn))