# Accounts Receivable (AR) Aging & Working Capital Analysis (Q1 2026)

## Business Objective
Evaluate customer credit risk, overdue receivable exposure, and working capital efficiency as of **Q1 2026 close (`2026-03-31`)**. This project replicates an enterprise Order-to-Cash (O2C) / SAP FI receivables review in MySQL to identify delinquent accounts requiring credit blocks, quantify aged balances by bucket, and compute Days Sales Outstanding (DSO).

---

## Database Schema (`ar_working_capital_db`)
The relational model separates customer master records, billing headers, and incoming cash applications to mirror ERP sub-ledger grain:

* **`customers`**: Customer master data (`customer_id`, `customer_name`, `segment`, `payment_terms_days`, `credit_limit`).
* **`ar_invoices`**: Billing ledger at the 1-row-per-invoice grain (`invoice_id`, `customer_id`, `invoice_date`, `due_date`, `invoice_amount`).
* **`cash_receipts`**: Payment clearing table at the 1-row-per-receipt grain (`receipt_id`, `invoice_id`, `payment_date`, `paid_amount`), supporting partial payments and multi-tranche settlements.

---

## Technical Highlights & SQL Concepts Applied
* **Grain Alignment via CTEs (`WITH`):** Pre-aggregated `cash_receipts` by `invoice_id` prior to joining with `ar_invoices` to prevent row duplication and double-counting of gross invoice amounts on partially paid invoices.
* **Null-Safe Open Balance Logic:** Combined `LEFT JOIN` with `COALESCE(total_paid, 0)` to retain unpaid invoices (`$0.00` collected) in the open aging schedule without `NULL` arithmetic errors.
* **Dynamic Aging Classification:** Used `DATEDIFF('2026-03-31', due_date)` and ordered `CASE` expressions to classify net open receivables into standard FP&A aging buckets (`Current`, `1-30 Days`, `31-60 Days`, `61-90 Days`, `90+ Days`).
* **Window Functions & Executive Roll-Ups:** *(Query 2)* Uses `SUM(...) OVER ()` to compute each aging bucket's share of total AR in a single pass alongside Q1 2026 DSO.

---

## Key Findings (As of `2026-03-31`)

### 1. Portfolio Snapshot
* **Total Open AR:** `$1,137,000.00` across `10` open invoices
* **Current (Not Yet Due):** `$667,000.00` (`4` invoices)
* **Total Past Due:** `$470,000.00` (`6` invoices — **41.3%** of open receivables)
* **Q1 2026 DSO (90-Day Period):** *[Pending Query 2B execution]*

### 2. Actionable Credit & Collections Findings
* **Credit Hold Escalation (`CUST-02` — BlueLine Logistics):** Carries `$100,000.00` in the `90+ Days` bucket (`INV-1005`, 105 days past due), while a subsequent `$110,000.00` invoice (`INV-1006`) is also past due (`4` days). Recommend immediate credit-block review prior to further shipments.
* **Repeat Delinquency (`CUST-05` — Echo SaaS Solutions):** Both open invoices (`INV-1011` at 86 days past due and `INV-1012` at 19 days past due, totaling `$50,000.00`) have `$0.00` cash applied, signaling elevated write-off/bad-debt reserve risk in the SMB segment.
* **High-Value Upcoming Maturities:** `Frontier Energy Corp` (`$320,000.00`, due `2026-04-16`) and `Apex Global Manufacturing` (`$195,000.00`, due `2026-05-04`) represent 45.3% of total open AR and sit in `Current`, requiring proactive pre-due-date cash collection tracking in early Q2.

---

## Repository Structure & Execution Order
```text
AR-AGING-DSO-WC/
├── SCHEMA&SEED.sql   # Creates ar_working_capital_db, tables, constraints, and Q1 seed data
├── AGING&DSO.sql     # Open invoice aging schedule, bucket summary, and Q1 DSO queries
└── README.md         # Project documentation, methodology, and executive findings