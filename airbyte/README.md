# Ingestion Pipeline — Airbyte Cloud (Part C)

## 1. Ingestion Approach & Tool Choice

We selected **Airbyte Cloud (Managed ELT)** to extract all seven tables from the read-only Supabase PostgreSQL source (`shop` schema) into our Supabase Data Warehouse (`staging` schema).

**Why Airbyte Cloud:**
- Provides native PostgreSQL source and destination connectors with built-in SSL support and cursor-based incremental extraction.
- Tracks `updated_at` state checkpoints per stream and deduplicates records by primary key on every run, avoiding custom watermark state management and retry boilerplate.
- Exposes per-stream row counts, sync timelines, and worker logs for auditability.

## 2. Source, Destination & Stream Sync Configuration

- **Source:** Supabase PostgreSQL (Read-Only Session Pooler: `aws-1-eu-central-1.pooler.supabase.com`, schema: `shop`, update method: **Scan Changes with User Defined Cursor**).
- **Destination:** Warehouse Supabase PostgreSQL (Shared Pooler: `aws-0-eu-central-1.pooler.supabase.com`, database: `postgres`, default schema: `staging`).
- **Schedule:** Manual (**Sync now**).

### Stream Sync Modes & Deduplication Strategy

| Source Table (`shop`) | Sync Mode | Cursor Field | Primary Key | Reason |
| :--- | :--- | :--- | :--- | :--- |
| `categories` | Full refresh / Overwrite | — | — | Small reference table (8 rows); full overwrite keeps the catalog clean without duplicates. |
| `products` | Full refresh / Overwrite | — | — | Small catalog table (48 rows); full overwrite ensures price and active-status updates are reflected cleanly. |
| `customers` | Incremental / Append + Deduped | `updated_at` | `customer_id` | Captures new signups and profile updates incrementally and deduplicates by primary key. |
| `addresses` | Incremental / Append + Deduped | `updated_at` | `address_id` | Captures new or updated shipping and billing addresses incrementally without duplicates. |
| `orders` | Incremental / Append + Deduped | `updated_at` | `order_id` | Tracks new orders and status changes (for example, `pending` to `completed`) incrementally. |
| `order_items` | Incremental / Append + Deduped | `updated_at` | `order_item_id` | Largest transactional table (3,651 initial rows); cursor sync avoids full-table reloads. |
| `payments` | Incremental / Append + Deduped | `updated_at` | `payment_id` | Tracks new payment attempts and status updates incrementally without duplicates. |

## 3. Sync Execution Proof (Initial vs. Incremental Re-Run)

- **Run 1 (Initial Sync):** Loaded all historical records across the seven streams: `addresses` 465, `categories` 8, `customers` 310, `order_items` 3,651, `orders` 1,500, `payments` 1,583, and `products` 48.
- **Run 2 (Incremental Re-Run):** Re-running **Sync now** pulled newly created or modified rows since Run 1: `addresses` 1, `customers` 1, `order_items` 15, `orders` 10, and `payments` 10. The full-overwrite lookup tables were refreshed: `categories` 8 and `products` 48. No duplicate primary keys were present in `staging`.
- Screenshots of the connection setup, sync statuses, and timeline history are stored in this `airbyte/` folder.

## 4. Failure Monitoring, Logs & Retries

- **Where to check logs on failure:** In Airbyte Cloud, open **Connections → `Supabase Retail Source → Retail Warehouse Supabase` → Timeline** (or open the failed job entry), then select **View logs** or **Download logs** to inspect connector stack traces. For example, during initial destination setup, a case-sensitive database-name mismatch (`FATAL: database "Postgres" does not exist`) was diagnosed in the logs and resolved by changing the database name to lowercase `postgres`.
- **How Airbyte retries:** Airbyte Cloud retries transient connection or worker failures across multiple attempts with exponential backoff before marking a sync job as **Failed**. The last successful cursor state is preserved so the next run can continue without losing records.

## 5. Handling Airbyte Metadata Columns in dbt

Airbyte Cloud injects three metadata columns into every destination table in `staging`:
- `_airbyte_raw_id`
- `_airbyte_extracted_at`
- `_airbyte_meta`

**dbt staging decision:**
- **Kept in staging (`stg_*`):** `_airbyte_extracted_at` is retained and renamed to `_loaded_at` for ingestion auditability and incremental freshness checks.
- **Dropped in staging (`stg_*`):** `_airbyte_raw_id` and `_airbyte_meta` are excluded from `stg_*` models so downstream dimension and fact tables in `analytics` remain clean and warehouse-portable.
