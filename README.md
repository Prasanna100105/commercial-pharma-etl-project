# Commercial Pharma HCP Territory Realignment ETL (MySQL)

## Project objective

Load the supplied commercial-pharma source CSV files into a MySQL data warehouse. The pipeline maintains HCP history using SCD Type 2, loads the product dimension using SCD Type 1, and loads prescription transactions into the sales fact table.

## Source files

The four CSV files in `data/` are the original source files supplied separately for this project (not the earlier sample data):

- `src_hcp_master_day1.csv` — initial HCP master extract; includes a duplicate HCP-001 row so the ETL keeps the latest `modified_date`.
- `src_hcp_master_day2.csv` — subsequent HCP extract; includes two changed HCPs (HCP-001 and HCP-003) and two new HCPs (HCP-009 and HCP-010).
- `src_product_master.csv` — product catalog with unit price and rebate percentage.
- `src_rx_sales.csv` — prescription transactions. This original file includes transaction-level `unit_price`, `discount_amt`, and `created_date`. The fact load uses the transaction-level unit price and discount amount for financial calculations, while `product_id` resolves `product_sk` from `Dim_Product`.

## Warehouse design

- `Dim_HCP`: SCD Type 2 history for territory, tier, specialty, and clinic city.
- `Dim_Product`: SCD Type 1 product catalog.
- `Fact_Rx_Sales`: prescription transaction facts, with point-in-time HCP surrogate-key lookup.
- `control_table`: created/modified date watermarks for the HCP incremental load.

HCP records that cannot be matched to a valid effective-dated HCP version are assigned to the seeded UNKNOWN member (`hcp_sk = -1`).

## Setup

1. Start MySQL.
2. Review `config.ini` and set your own MySQL host, port, username, password, and database. The configured database is `commercial_pharma_scd2`.
3. Open PowerShell in the `commercial_pharma_project` directory.
4. Install dependencies and run the phases in this order:

```powershell
python -m pip install -r requirements.txt
python .\src\etl_dim_hcp.py --phase init --reset
python .\src\etl_dim_hcp.py --phase day1
python .\src\etl_dim_hcp.py --phase day2
python .\src\etl_dim_hcp.py --phase product
python .\src\etl_dim_hcp.py --phase facts
python .\src\etl_dim_hcp.py --phase validate
python .\src\etl_dim_hcp.py --phase evidence
```

**Important:** `--reset` drops the project's target tables. Use it only when you intend to start a fresh load. The database connection settings in `config.ini` must be correct before running.

## Expected source-driven outcomes

- Day 1 contains 9 rows but 8 unique HCP IDs after latest-modified deduplication.
- Day 2 contains 10 rows: HCP-001 and HCP-003 are SCD2 changes; HCP-009 and HCP-010 are new HCPs.
- HCP-002 receives the default tier and email because those source values are blank.
- HCP-004 receives the default territory because its source territory is blank.
- HCP-010 receives the default email because its source email is blank.
- The prescription source has 11 transactions. HCP-999 is intentionally unmatched and maps to `hcp_sk = -1`.

## Python modules

- `src/db_connector.py`: reads configuration, connects to MySQL, and configures timestamped logs.
- `src/cleansing.py`: reusable HCP/product cleansing and default rules.
- `src/etl_dim_hcp.py`: database initialization, Day 1/Day 2 HCP processing, and phase orchestration.
- `src/etl_fact_sales.py`: product and fact loading, validation, and evidence exports.

SQL scripts are under `ddl/`; mapping and model documentation are under `docs/`; validation SQL is under `tests/`; generated evidence and logs are written to `evidence/` and `logs/`.

## Financial calculations

- `gross_sales_amt = trx_qty * transaction unit_price`
- `discount_amt = source transaction discount_amt`
- `net_sales_amt = gross_sales_amt - discount_amt`
- `nrx_pct = nrx_qty * 100 / trx_qty`

The original prescription file supplies transaction-level price and discount values. The product dimension remains the product lookup and product catalog; its rebate percentage is not used to overwrite the transaction discount.
