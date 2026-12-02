import os
from sqlalchemy import create_engine, text
from dotenv import load_dotenv

load_dotenv()

source_url = (
    f"postgresql+psycopg2://{os.getenv('SOURCE_DB_USER')}:{os.getenv('SOURCE_DB_PASSWORD')}"
    f"@{os.getenv('SOURCE_DB_HOST')}:{os.getenv('SOURCE_DB_PORT')}/{os.getenv('SOURCE_DB_NAME')}"
    f"?sslmode=require"
)

engine = create_engine(source_url)

tables = [
    "categories", "customers", "addresses",
    "products", "orders", "order_items", "payments"
]

with engine.connect() as conn:
    print("Connection successful!\n--- Table Row Counts ---")
    for table in tables:
        count = conn.execute(text(f"SELECT COUNT(*) FROM shop.{table};")).scalar()
        print(f"{table}: {count} rows")