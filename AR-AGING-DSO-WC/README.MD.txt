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

### 1. Portfolio Snapshot & Q1 2026 DSO
* **Total Open AR (Ending AR):** `$1,137,000.00` across `10` open invoices
* **Q1 2026 Credit Sales (90-Day Period):** `$1,199,000.00`
* **Current (Not Yet Due):** `$667,000.00` (`4` invoices — **58.66%**)
* **Total Past Due:** `$470,000.00` (`6` invoices — **41.34%** of open receivables)
* **Q1 2026 DSO (90-Day Period):** **`85.3 days`** (`$1,137,000 / $1,199,000 × 90`)

### 2. Aging Bucket Distribution (Query 2A)
| Aging Bucket | Open Invoices | Bucket Balance | % of Total AR |
| :--- | :---: | :---: | :---: |
| Current | 4 | $667,000.00 | 58.66% |
| 1-30 Days | 3 | $272,000.00 | 23.92% |
| 31-60 Days | 1 | $70,000.00 | 6.16% |
| 61-90 Days | 1 | $28,000.00 | 2.46% |
| 90+ Days | 1 | $100,000.00 | 8.80% |
| **Total** | **10** | **$1,137,000.00** | **100.00%** |

### 3. Actionable Credit & Collections Insights
* **Working Capital Distortion (DSO Drivers):** An **85.3-day DSO** signals slow cash conversion relative to standard B2B terms, driven by two distinct factors:
  * **Prior-Period Carryover (`$128,000.00`):** Two unpaid 2025 invoices (`INV-1005` for `$100,000` and `INV-1011` for `$28,000`) inflate Ending AR while sitting outside the Q1 `credit_sales` denominator.
  * **Late-Quarter Billing Concentration (`$515,000.00`):** `Frontier Energy Corp` (`INV-1014`, `$320,000`, due `2026-04-16`) and `Apex Global Manufacturing` (`INV-1004`, `$195,000`, due `2026-05-04`) account for **45.3%** of Ending AR and remain `Current`.
* **Credit Hold Escalation (`CUST-02` — BlueLine Logistics):** Carries `$100,000.00` in `90+ Days` (`INV-1005`, 105 days past due), while a subsequent `$110,000.00` invoice (`INV-1006`) is also past due (`4` days). Recommend immediate credit-block review prior to further shipments.
* **Repeat Delinquency (`CUST-05` — Echo SaaS Solutions):** Both open invoices (`INV-1011` at 86 days past due and `INV-1012` at 19 days past due, totaling `$50,000.00`) have `$0.00` cash applied, signaling elevated bad-debt reserve risk in the SMB segment.
