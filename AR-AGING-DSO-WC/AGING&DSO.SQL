USE ar_working_capital_db;

#Build and Test the CTE First - Type just the CTE and a quick SELECT * in your AGING&DSO tab and hit the lightning bolt (Ctrl+Enter) to verify that partial payments roll up cleanly per invoice:

USE ar_working_capital_db;

WITH receipt_totals AS (
    SELECT 
        invoice_id,
        SUM(paid_amount) AS total_paid
    FROM cash_receipts
    GROUP BY invoice_id
)
SELECT * FROM receipt_totals;


#Join to ar_invoices and customers + Add Aging Logic

USE ar_working_capital_db;

WITH receipt_totals AS (
    SELECT 
        invoice_id,
        SUM(paid_amount) AS total_paid
    FROM cash_receipts
    GROUP BY invoice_id
)
SELECT 
    i.invoice_id,
    c.customer_id,
    c.customer_name,
    c.segment,
    i.invoice_date,
    i.due_date,
    i.invoice_amount,
    COALESCE(r.total_paid, 0) AS total_paid,
    (i.invoice_amount - COALESCE(r.total_paid, 0)) AS open_balance,
    DATEDIFF('2026-03-31', i.due_date) AS days_past_due,
    CASE 
        WHEN DATEDIFF('2026-03-31', i.due_date) <= 0 THEN 'Current'
        WHEN DATEDIFF('2026-03-31', i.due_date) BETWEEN 1 AND 30 THEN '1-30 Days'
        WHEN DATEDIFF('2026-03-31', i.due_date) BETWEEN 31 AND 60 THEN '31-60 Days'
        WHEN DATEDIFF('2026-03-31', i.due_date) BETWEEN 61 AND 90 THEN '61-90 Days'
        ELSE '90+ Days'
    END AS aging_bucket
FROM ar_invoices AS i
INNER JOIN customers AS c 
    ON i.customer_id = c.customer_id
LEFT JOIN receipt_totals AS r 
    ON i.invoice_id = r.invoice_id
WHERE (i.invoice_amount - COALESCE(r.total_paid, 0)) > 0
ORDER BY days_past_due DESC, open_balance DESC;

-- Query 2A: Executive AR Aging Summary by Bucket (as of 2026-03-31)
WITH receipt_totals AS (
    SELECT 
        invoice_id,
        SUM(paid_amount) AS total_paid
    FROM cash_receipts
    GROUP BY invoice_id
),
open_ar AS (
    SELECT 
        i.invoice_id,
        (i.invoice_amount - COALESCE(r.total_paid, 0)) AS open_balance,
        CASE 
            WHEN DATEDIFF('2026-03-31', i.due_date) <= 0 THEN 'Current'
            WHEN DATEDIFF('2026-03-31', i.due_date) BETWEEN 1 AND 30 THEN '1-30 Days'
            WHEN DATEDIFF('2026-03-31', i.due_date) BETWEEN 31 AND 60 THEN '31-60 Days'
            WHEN DATEDIFF('2026-03-31', i.due_date) BETWEEN 61 AND 90 THEN '61-90 Days'
            ELSE '90+ Days'
        END AS aging_bucket
    FROM ar_invoices AS i
    LEFT JOIN receipt_totals AS r 
        ON i.invoice_id = r.invoice_id
    WHERE (i.invoice_amount - COALESCE(r.total_paid, 0)) > 0
)
SELECT 
    aging_bucket,
    COUNT(invoice_id) AS open_invoices,
    SUM(open_balance) AS bucket_balance,
    ROUND(SUM(open_balance) * 100.0 / SUM(SUM(open_balance)) OVER (), 2) AS pct_of_total_ar
FROM open_ar
GROUP BY aging_bucket
ORDER BY CASE aging_bucket
    WHEN 'Current' THEN 1
    WHEN '1-30 Days' THEN 2
    WHEN '31-60 Days' THEN 3
    WHEN '61-90 Days' THEN 4
    WHEN '90+ Days' THEN 5
END;

-- Query 2B: Q1 2026 DSO Calculation (90-Day Period: 2026-01-01 to 2026-03-31)
WITH receipt_totals AS (
    SELECT 
        invoice_id,
        SUM(paid_amount) AS total_paid
    FROM cash_receipts
    GROUP BY invoice_id
),
ar_metrics AS (
    SELECT 
        SUM(i.invoice_amount - COALESCE(r.total_paid, 0)) AS ending_ar,
        SUM(CASE 
            WHEN i.invoice_date BETWEEN '2026-01-01' AND '2026-03-31' 
            THEN i.invoice_amount 
            ELSE 0 
        END) AS q1_credit_sales
    FROM ar_invoices AS i
    LEFT JOIN receipt_totals AS r 
        ON i.invoice_id = r.invoice_id
)
SELECT 
    ending_ar,
    q1_credit_sales,
    90 AS period_days,
    ROUND((ending_ar / q1_credit_sales) * 90, 1) AS dso_days
FROM ar_metrics;
