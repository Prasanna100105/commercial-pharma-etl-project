# Validation plan for original commercial pharma source files

The expected checks are configured for the separately supplied original CSV files.

- HCP Day 1: 9 source rows; 8 unique HCP IDs after latest-modified deduplication.
- HCP Day 2: 2 SCD Type 2 changes (HCP-001 and HCP-003) and 2 new HCPs (HCP-009 and HCP-010).
- HCP dimension expected after both loads: 13 rows including UNKNOWN, 10 active real HCP rows, and 2 expired rows.
- Prescription fact: 11 transactions; HCP-999 is intentionally unmatched and maps to the UNKNOWN surrogate key (-1).
- Fact sales use transaction-level `unit_price` and `discount_amt` from the original prescription source file.

Run `python .\src\etl_dim_hcp.py --phase validate` after completing the load phases. The project has not been executed against your local MySQL server in this editing session; run the steps in README.md to generate fresh MySQL logs and actual evidence extracts.
