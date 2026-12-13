CREATE DATABASE IF NOT EXISTS ar_working_capital_db;
USE ar_working_capital_db;

-- 1. Customer Master
CREATE TABLE customers (
    customer_id VARCHAR(10) PRIMARY KEY,
    customer_name VARCHAR(60) NOT NULL,
    segment ENUM('Enterprise', 'Mid-Market', 'SMB') NOT NULL,
    payment_terms_days INT NOT NULL, -- e.g., Net 30, Net 45, Net 60
    credit_limit DECIMAL(12, 2) NOT NULL
);

-- 2. Customer Invoices (Billing Subledger)
CREATE TABLE ar_invoices (
    invoice_id VARCHAR(12) PRIMARY KEY,
    customer_id VARCHAR(10) NOT NULL,
    invoice_date DATE NOT NULL,
    due_date DATE NOT NULL,
    invoice_amount DECIMAL(12, 2) NOT NULL,
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id)
);

-- 3. Cash Receipts (Bank Lockbox / Clearing Postings)
CREATE TABLE cash_receipts (
    receipt_id INT AUTO_INCREMENT PRIMARY KEY,
    invoice_id VARCHAR(12) NOT NULL,
    payment_date DATE NOT NULL,
    paid_amount DECIMAL(12, 2) NOT NULL,
    FOREIGN KEY (invoice_id) REFERENCES ar_invoices(invoice_id)
);

-- Seed Customers
INSERT INTO customers VALUES
('CUST-01', 'Apex Global Manufacturing', 'Enterprise', 60, 500000.00),
('CUST-02', 'BlueLine Logistics', 'Enterprise', 45, 350000.00),
('CUST-03', 'Crestview Retail Group', 'Mid-Market', 30, 150000.00),
('CUST-04', 'Delta Health Systems', 'Mid-Market', 30, 180000.00),
('CUST-05', 'Echo SaaS Solutions', 'SMB', 15, 60000.00),
('CUST-06', 'Frontier Energy Corp', 'Enterprise', 60, 600000.00);

-- Seed Invoices (Q4 2025 - Q1 2026)
INSERT INTO ar_invoices VALUES
-- Apex Global: Slowing down payment velocity across consecutive invoices
('INV-1001', 'CUST-01', '2025-10-05', '2025-12-04', 180000.00),
('INV-1002', 'CUST-01', '2025-12-10', '2026-02-08', 210000.00),
('INV-1003', 'CUST-01', '2026-01-20', '2026-03-21', 240000.00),
('INV-1004', 'CUST-01', '2026-03-05', '2026-05-04', 195000.00),

-- BlueLine Logistics: Severely delinquent 90+ days + partial payment
('INV-1005', 'CUST-02', '2025-11-01', '2025-12-16', 140000.00),
('INV-1006', 'CUST-02', '2026-02-10', '2026-03-27', 110000.00),

-- Crestview Retail: Clean payer, mostly current
('INV-1007', 'CUST-03', '2026-01-15', '2026-02-14', 65000.00),
('INV-1008', 'CUST-03', '2026-03-12', '2026-04-11', 72000.00),

-- Delta Health: 31-60 days overdue dispute
('INV-1009', 'CUST-04', '2026-01-05', '2026-02-04', 95000.00),
('INV-1010', 'CUST-04', '2026-03-18', '2026-04-17', 80000.00),

-- Echo SaaS: Chronic small-balance 61-90 days overdue
('INV-1011', 'CUST-05', '2025-12-20', '2026-01-04', 28000.00),
('INV-1012', 'CUST-05', '2026-02-25', '2026-03-12', 22000.00),

-- Frontier Energy: Large current invoice + fast prior settlement
('INV-1013', 'CUST-06', '2025-12-01', '2026-01-30', 300000.00),
('INV-1014', 'CUST-06', '2026-02-15', '2026-04-16', 320000.00);

-- Seed Cash Receipts (As of Close Date: '2026-03-31')
INSERT INTO cash_receipts (invoice_id, payment_date, paid_amount) VALUES
('INV-1001', '2025-12-02', 180000.00), -- Paid 2 days early (58 days from invoice)
('INV-1002', '2026-02-22', 210000.00), -- Paid 14 days late (74 days from invoice)
('INV-1003', '2026-03-28', 100000.00), -- Partial payment on INV-1003 ($140k still open)
('INV-1005', '2026-01-10', 40000.00),  -- Partial payment on delinquent INV-1005 ($100k still open, 105 days past due)
('INV-1007', '2026-02-12', 65000.00),  -- Paid on time
('INV-1009', '2026-02-20', 25000.00),  -- Partial payment ($70k still open, 55 days past due)
('INV-1013', '2026-01-25', 300000.00); -- Paid 5 days early