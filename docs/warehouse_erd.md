# Warehouse Data Model (Star Schema)

## Fact Table Grain

* **`fact_order_items` Grain:** One row per valid line item (`order_item_id`) within a customer order, enriched with order-level status and timestamp attributes.

## Key Design Decisions

1. **Historical Transaction Pricing vs. Current Catalog Pricing:** `unit_price` and `discount_pct` at the time of purchase are stored directly on `fact_order_items` to preserve accurate historical revenue, whereas `dim_product` holds current catalog pricing (`current_unit_price`, `cost_price`).
2. **Airbyte Metadata Handling:** Airbyte Cloud injects `_airbyte_raw_id`, `_airbyte_extracted_at`, and `_airbyte_meta` into all `staging` tables. In the dbt `stg_*` layer, `_airbyte_extracted_at` is retained as `_loaded_at` for auditability while internal Airbyte JSON/ID metadata columns are dropped before building marts.

## Warehouse ERD

```mermaid
erDiagram
	DIM_CUSTOMER ||--o{ FACT_ORDER_ITEMS : "places"
	DIM_PRODUCT ||--o{ FACT_ORDER_ITEMS : "sold in"
	DIM_DATE ||--o{ FACT_ORDER_ITEMS : "ordered on"

	DIM_CUSTOMER {
		text customer_sk PK
		bigint customer_id UK
		text full_name
		text email
		text phone
		text city
		text state
		text geopolitical_zone
		date signup_date
		boolean is_active
	}

	DIM_PRODUCT {
		text product_sk PK
		bigint product_id UK
		text sku UK
		text product_name
		text category_name
		numeric current_unit_price
		numeric cost_price
		boolean is_active
	}

	DIM_DATE {
		int date_sk PK
		date full_date UK
		int year
		int month
		text month_name
		int quarter
		int day_of_week
	}

	FACT_ORDER_ITEMS {
		text order_item_sk PK
		bigint order_item_id UK
		bigint order_id
		text customer_sk FK
		text product_sk FK
		int date_sk FK
		text order_status
		int quantity
		numeric unit_price
		numeric discount_pct
		numeric net_revenue
		timestamp updated_at
	}
```
