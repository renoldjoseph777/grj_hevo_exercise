# Hevo ELT Assignment  
**Postgres → Hevo (CDC) → Snowflake → dbt Transformation**

---

## 1. Objective

This project implements an end-to-end ELT pipeline:

- Ingest raw data from PostgreSQL
- Use Hevo CDC (Logical Replication) to stream into Snowflake
- Transform data using dbt
- Build a production-style aggregated `customers` model
- Apply data quality tests

The solution demonstrates data engineering best practices including CDC ingestion, role-based access control, layered modeling, and data validation.

---

## 2. Architecture

```
Postgres (Docker)
        │
        │  Logical Replication (WAL)
        ▼
Hevo Pipeline (CDC)
        │
        ▼
Snowflake (RAW_PUBLIC schema)
        │
        ▼
dbt Cloud Transformation
        │
        ▼
Snowflake (ANALYTICS schema)
        └── CUSTOMERS (Final Aggregated Model)
```

---

## 3. Source Setup (PostgreSQL)

PostgreSQL was deployed via Docker with logical replication enabled.

### Key Configuration
- `wal_level = logical`
- `max_wal_senders = 10`
- `max_replication_slots = 10`
- Replication slot created for Hevo
- Publication created for all tables

### Source Tables
- `raw_customers`
- `raw_orders`
- `raw_payments`

CSV data was loaded into Postgres and validated before enabling CDC.

---

## 4. Ingestion Layer (Hevo → Snowflake)

### Pipeline Configuration
- Load Mode: **Merge**
- Schema Evolution: Enabled
- Failure Handling: Moderate

Hevo streams data into:

```
HEVO_DB.RAW_PUBLIC
```

### Raw Tables in Snowflake
- `RAW_CUSTOMERS`
- `RAW_ORDERS`
- `RAW_PAYMENTS`

No transformations are applied in this layer.

---

## 5. Snowflake Configuration

### Warehouse
- `HEVO_WH`
- Auto suspend enabled

### Database
- `HEVO_DB`

### Schemas
- `RAW_PUBLIC` → Ingestion layer
- `ANALYTICS` → Transformation layer

### Role-Based Access Control
- Created `HEVO_ROLE`
- Granted least privilege access
- Dedicated integration user `HEVO_USER`
- Avoided using `ACCOUNTADMIN` for runtime operations

---

## 6. Transformation Layer (dbt Cloud)

dbt Cloud was used to implement transformation logic.

### Source Definition (`models/sources.yml`)

```yaml
version: 2

sources:
  - name: hevo_raw
    database: HEVO_DB
    schema: RAW_PUBLIC
    tables:
      - name: RAW_CUSTOMERS
      - name: RAW_ORDERS
      - name: RAW_PAYMENTS
```

---

## 7. Final Model: `customers`

### Business Requirement

Build an aggregated customer-level dataset with:

- `customer_id`
- `first_name`
- `last_name`
- `first_order`
- `most_recent_order`
- `number_of_orders`
- `customer_lifetime_value`

---

### Model Logic (`models/customers.sql`)

- MIN(order_date) → first_order
- MAX(order_date) → most_recent_order
- COUNT(DISTINCT order_id) → number_of_orders
- SUM(amount) → customer_lifetime_value
- LEFT JOIN used to retain customers with no orders

The model is materialized as a **table**:

```yaml
models:
  grj_hevo_exercise:
    +materialized: table
```

---

## 8. Data Quality Tests

Tests implemented in `models/customers.yml`:

```yaml
version: 2

models:
  - name: customers
    columns:
      - name: customer_id
        tests:
          - not_null
          - unique
```

### Purpose of Tests
- Ensures no duplicate customers
- Ensures no missing primary keys
- Validates integrity of final dataset

Tests were executed successfully using:

```
dbt build
```

---

## 9. Validation

### Row Validation

```sql
USE DATABASE HEVO_DB;
USE SCHEMA ANALYTICS;

SELECT COUNT(*) FROM CUSTOMERS;
SELECT * FROM CUSTOMERS LIMIT 10;
```

### Sanity Checks

```sql
SELECT
  MIN(first_order),
  MAX(most_recent_order),
  SUM(customer_lifetime_value)
FROM CUSTOMERS;
```

---

## 10. Security & Sensitive Data Consideration

The dataset contains:
- First name
- Last name
- Order and payment metrics

It does NOT contain:
- Emails
- Phone numbers
- Addresses
- Financial identifiers
- Sensitive PII

No masking policies were required.

However, the following governance controls were implemented:

- Least privilege role design
- Separate RAW and ANALYTICS schemas
- Dedicated integration user
- Avoided excessive privileges

In a production environment, column masking and row-level security would be applied if sensitive data were present.

---

## 11. Design Decisions

| Decision | Reason |
|----------|--------|
| CDC over full reload | Scalable and production-ready |
| Separate RAW & ANALYTICS schemas | Clear data layering |
| Materialize as table | Performance and stability |
| Add dbt tests | Data integrity assurance |
| Use LEFT JOIN | Preserve customers without orders |

---

## 12. Project Structure

```
grj_hevo_exercise/
│
├── models/
│   ├── customers.sql
│   ├── customers.yml
│   └── sources.yml
│
├── dbt_project.yml
└── README.md
```

---

## 13. Summary

This implementation demonstrates:

- End-to-end ELT pipeline design
- Logical replication configuration
- CDC ingestion via Hevo
- Snowflake role-based security
- Layered data modeling
- dbt transformations
- Data quality testing

The solution reflects production-oriented data engineering practices and clean separation between ingestion and analytics layers.

---

**Author:** Renold George  
**Assignment:** Hevo Data ELT Exercise