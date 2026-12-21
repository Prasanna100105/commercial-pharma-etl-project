-- D-1 Expected HCP counts: 13 total (including UNKNOWN), 10 active real HCPs, 2 expired, 1 UNKNOWN.
SELECT COUNT(*) AS total_rows,
       SUM(CASE WHEN is_current=1 AND hcp_id<>'UNKNOWN' THEN 1 ELSE 0 END) AS active_hcp_rows,
       SUM(CASE WHEN is_current=0 THEN 1 ELSE 0 END) AS expired_hcp_rows,
       SUM(CASE WHEN hcp_sk=-1 THEN 1 ELSE 0 END) AS unknown_rows
FROM Dim_HCP;

-- D-2 SCD2 changes: HCP-001 -> SOUTH-T3/Platinum; HCP-003 -> WEST-T2/Silver.
SELECT hcp_id, territory_code, tier, is_current, COUNT(*) AS row_count
FROM Dim_HCP WHERE hcp_id IN ('HCP-001','HCP-003')
GROUP BY hcp_id, territory_code, tier, is_current ORDER BY hcp_id, is_current;

-- D-3 No duplicate active natural keys; expected zero rows.
SELECT hcp_id, COUNT(*) AS active_versions FROM Dim_HCP
WHERE is_current=1 AND hcp_id<>'UNKNOWN' GROUP BY hcp_id HAVING COUNT(*)>1;

-- D-4 Original-source cleansing defaults.
SELECT hcp_id, tier, territory_code, email
FROM Dim_HCP
WHERE is_current=1 AND hcp_id IN ('HCP-002','HCP-004','HCP-010')
ORDER BY hcp_id;
-- Expected: HCP-002 tier=Standard/email=not_provided@unknown.com;
-- HCP-004 territory=UNASSIGNED; HCP-010 email=not_provided@unknown.com.

-- D-5 Mandatory values and basic email format violations; expected zero rows.
SELECT hcp_id,hcp_sk FROM Dim_HCP WHERE
 hcp_id IS NULL OR npi IS NULL OR full_name IS NULL OR specialty IS NULL OR clinic_city IS NULL
 OR territory_code IS NULL OR tier IS NULL OR email IS NULL OR eff_start_date IS NULL OR eff_end_date IS NULL
 OR email NOT LIKE '%_@_%._%' OR length(trim(hcp_id))=0;

-- F-1 Sales stratification; all 11 original transactions must be represented in the bands.
SELECT CASE WHEN net_sales_amt < 1000 THEN '< 1K'
            WHEN net_sales_amt <= 3000 THEN '1K - 3K'
            ELSE '> 3K' END AS net_sales_band,
       COUNT(*) AS rx_count, SUM(trx_qty) AS trx_total,
       ROUND(SUM(gross_sales_amt),2) AS gross_sales,
       ROUND(SUM(discount_amt),2) AS discounts,
       ROUND(SUM(net_sales_amt),2) AS net_sales
FROM Fact_Rx_Sales GROUP BY net_sales_band ORDER BY MIN(net_sales_amt);

-- F-2 Foreign-key integrity and point-in-time/orphan mappings.
SELECT f.rx_id,f.hcp_sk,h.hcp_id,h.territory_code,h.tier,f.product_sk,p.product_id
FROM Fact_Rx_Sales f LEFT JOIN Dim_HCP h ON f.hcp_sk=h.hcp_sk
LEFT JOIN Dim_Product p ON f.product_sk=p.product_sk
WHERE h.hcp_sk IS NULL OR p.product_sk IS NULL;

SELECT f.rx_id,f.hcp_sk,h.hcp_id,h.territory_code,h.tier
FROM Fact_Rx_Sales f LEFT JOIN Dim_HCP h ON f.hcp_sk=h.hcp_sk
WHERE (f.rx_id='RX-1011' AND f.hcp_sk<>-1)
   OR (f.rx_id='RX-1009' AND (h.hcp_id<>'HCP-001' OR h.territory_code<>'SOUTH-T3' OR h.tier<>'Platinum'));
