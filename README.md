# Online Retail Data Platform (End-to-End ELT Pipeline)

An end-to-end data engineering pipeline that ingests transactional retail data from a Supabase PostgreSQL source (`shop` schema) into a cloud data warehouse via **Airbyte Cloud**, models it into a star schema using **dbt**, and answers business questions with analytical SQL.

---

## Architecture Overview

```text
Supabase PostgreSQL Source (shop schema, read-only)
        |
        v  [Airbyte Cloud: Full Refresh + Incremental Append & Deduped]
Warehouse Staging (staging schema)
        |
        v  [dbt Core: stg_* views -> dim_* & incremental fact_order_items]
Warehouse Analytics (analytics_staging & analytics_analytics schemas)
        |
        v  [SQL Business Analysis]
Business Queries (sql/analysis_queries.sql)
```

---

## Project Structure

```text
.
├── dbt/
│   ├── models/
│   │   ├── staging/          # Cleaned source views
│   │   └── marts/            # Star schema dimensions and fact
│   └── dbt_project.yml
├── sql/
│   └── analysis_queries.sql  # Business analysis queries
└── README.md
```

## Data Model

The dbt models transform raw transactional data into an analytics-friendly star schema.

- `dim_customers` — customer attributes
- `dim_products` — product catalog attributes
- `dim_date` — date attributes for time-based analysis
- `fact_order_items` — one row per order item, incrementally maintained
- `stg_*` models — standardized staging views from the Airbyte-loaded source tables

## Pipeline Flow

1. Supabase exposes retail tables in the read-only `shop` schema.
2. Airbyte Cloud replicates source tables into the warehouse staging area.
3. dbt builds staging views and validates/standardizes source fields.
4. dbt creates dimension tables and an incremental order-item fact table.
5. Analytical SQL uses the star schema to answer business questions.

## Setup

### 1. Configure Supabase and Airbyte

- Create a read-only PostgreSQL role for the `shop` schema.
- Create an Airbyte Cloud source using the Supabase connection details.
- Configure destinations and replication schedules.
- Choose full refresh or incremental append and deduped sync modes according to each table's replication requirements.

### 2. Configure dbt

Create a dbt profile for the warehouse connection and set the relevant database and schemas.

```bash
cd dbt
dbt deps
dbt seed
dbt run
dbt test
```

### 3. Run Analysis Queries

Execute `sql/analysis_queries.sql` in the warehouse SQL editor or through your preferred dbt or SQL client.

## dbt Commands

```bash
dbt run --select staging       # Build staging models
dbt run --select marts         # Build star schema models
dbt test                       # Run data quality tests
dbt docs generate              # Generate model documentation
dbt docs serve                 # Preview model documentation
```

## Orchestration and Refresh Strategy

- Airbyte handles source extraction and warehouse loading.
- dbt transformations can run after successful Airbyte syncs.
- Incremental models use a timestamp or sequence key to process only new or updated records.
- Full refresh is used where append and deduped incremental replication is not appropriate.

## Data Quality

Data quality checks should cover:

- Unique and non-null primary keys
- Referential integrity between fact and dimension tables
- Non-negative prices, quantities, and totals where applicable
- Valid and non-null timestamps
- Accepted values for status fields

## Notes

Keep source credentials outside version control, follow least-privilege access, and monitor both Airbyte sync status and dbt test results.