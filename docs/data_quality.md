 # Source Data Quality Report (`shop` Schema)

## Summary of Findings & Remediation Strategy

| Table | Issue Identified | Affected Rows | How Handled in Pipeline (dbt Staging) |
|---|---|---:|---|
| `customers` | Missing (`NULL` or blank) email addresses | 15 rows | Kept customer records for referential integrity with historical orders; replaced missing emails with `'unknown_' || customer_id || '@placeholder.local'` and standardized casing via `LOWER(TRIM(email))`. |
| `customers` | Duplicate email addresses across customer IDs | 10 duplicate rows (285 unique vs. 295 non-null) | Retained distinct `customer_id` primary keys in `stg_customers` so order foreign keys remain intact, while flagging/deduplicating contact profiles where needed. |
| `customers` | Missing (`NULL` or blank) phone numbers | 12 rows | Standardized blank strings to `NULL` (`NULLIF(TRIM(phone), '')`). |
| `addresses` | Multiple addresses per customer (billing/shipping) and text whitespace/casing variance | 465 rows across 310 customers | Standardized `city` and `state` using `INITCAP(TRIM(...))` and filtered to `is_default = TRUE` (with fallback deduplication) when joining to `dim_customer`. |
| `orders` | Inconsistent casing/naming for completed status (`'completed'`, `'Completed'`, `'COMPLETE'`) | 137 non-standard rows (`69` + `68`) | Normalized all status values using `LOWER(TRIM(status))` and mapped `'complete'` → `'completed'`. |
| `orders` | Negative `total_amount` values (`min_amt = -5500.0`) | Edge cases in `completed` | Flagged negative amounts and calculated reliable line-item `net_revenue` directly from `order_items` (`quantity * unit_price * (1 - discount_pct/100)`). |
| `order_items` | Non-positive quantities (`quantity <= 0`) | 5 rows | Filtered out invalid rows (`WHERE quantity > 0 AND unit_price > 0`) in `stg_order_items` so negative/zero quantities do not distort revenue metrics. |
| `payments` | Status naming uses `'successful'` alongside `'failed'`, `'pending'`, and `'refunded'` | 1,583 rows | Standardized `LOWER(TRIM(payment_status))` and `LOWER(TRIM(payment_method))` in `stg_payments` and enforced accepted values via dbt tests. |
