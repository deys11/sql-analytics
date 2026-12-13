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