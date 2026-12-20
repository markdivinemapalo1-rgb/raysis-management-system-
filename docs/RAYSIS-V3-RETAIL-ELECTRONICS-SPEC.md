# Raysis V3 — Retail & Electronics Upgrade

Status: Design baseline; online retail/handset slice and phase-2 supplier purchasing/quantity-stock transfers committed to development branch. Full phone/electronics workflow remains incomplete.
Base: raysis-v2-combined-upgrade
Development branch: raysis-v3-retail-electronics

## 1. Objective

Extend the live Raysis Management System to manage phones, electronics and accessories across Mansa and Chinsali, without disrupting V2 printing, sales, quotations, payments, audit, offline queueing or branch security.

This document is a design baseline. It does not authorize production database changes or deployment.

## 2. Core design principle

Keep the product catalogue separate from physical stock units.
- A catalogue model describes a product model and its variants (brand, model, RAM, storage, colour).
- Every physical handset is a separate device record, even when multiple handsets have identical specifications.
- Accessories and other non-serialized goods use quantity-based stock records unless a serial/lot-tracking requirement is later defined.

## 3. Handset identity and controls

Each physical handset has a generated inventory ID, catalogue snapshot, IMEI 1, optional IMEI 2, separate manufacturer serial, cost, selling price, supplier details, receiving/current branch, stock status and timestamps. IMEIs are normalized and checked across both IMEI columns; serial values are separately normalized and unique. Handset sales lock the device row and prevent a second sale.

## 4. Accessories and non-serialized retail goods

Support chargers, cables, earphones, power banks, screen protectors, phone covers and memory cards with SKU, name, category, branch quantity, selling price, reorder threshold and movement history.

## 5. Supplier purchasing

Phase-2 database workflow includes a supplier directory, branch-specific purchase receipt header, supplier invoice/reference, purchase date, line items, quantity, unit cost, line totals and receiving user. The receive_retail_purchase RPC validates the supplier, branch, product ownership, quantities and costs, then writes purchase lines, updates weighted-average stock cost, increases stock and records purchase-linked movements in one database transaction. This intake currently covers quantity-based retail products only; handset intake remains individual device registration.

## 6. Retail sales

Retail accessory sales validate stock server-side, record receipts and deduct quantities atomically. Handset sales select a specific physical device, capture its identity, record the sale and mark the device sold in one transaction. Retail and handset sales snapshot cost of goods at sale time. A branch-level profit view reports revenue, cash collected, outstanding balance, cost of goods and gross profit. The V3 retail/handset payment ledger supports initial deposits and additional payments with idempotent retries. It remains separate from the V2 print-job payment ledger and cashbook; unified cashbook posting is pending.

## 7. Branch transfers

Quantity-based transfers use a two-step dispatch/receipt process. A draft requires a matching active SKU in both branches and does not change stock. Dispatch locks and deducts source stock and records a transfer_out movement. Receipt is restricted to the destination branch (or CEO), adds stock and records transfer_in. RPCs: create_retail_transfer, dispatch_retail_transfer and receive_retail_transfer. Transfers cannot be dispatched or received twice. Serialized handset transfers are implemented in migration 004 using a draft/dispatch/receive lifecycle and an in_transit device status; identity and IMEI are preserved. Partial receipts and discrepancy handling remain pending.

## 8. Warranty, returns and repairs

Maintain warranty provider/terms, start and end dates, customer and sale references, claim/repair notes, status and resolution. Returns and exchanges must use controlled workflows and audit records; they must not silently erase the original sale.

## 9. V3 payment ledger

Migration 006 creates a separate V3 payment ledger for retail accessory and handset sales. Initial deposits are captured automatically when each sale is inserted; later payments use an authenticated, branch-checked RPC with a client operation ID, sale-row locking, outstanding-balance validation and duplicate-retry protection. The V3 ledger records payment method, reference, receiver and timestamp. It is not yet posted into the V2 print-job payment table or cashbook/finance reports.

## 10. Warranty, returns and repairs

Migration 005 adds handset service cases for customer returns, warranty claims and repairs. Each case links to the physical device and, where applicable, its original handset sale. Active cases prevent another open case on the same device. Device status changes are performed by controlled RPCs and audited. Return-case refund amounts are recorded for reference only; no payment or refund is posted to the V2 ledger. A previously sold handset cannot be restocked through a warranty/repair case.

## 11. CEO reporting

Provide consolidated and branch-filtered views for handset status, accessory quantities, low-stock alerts, stock valuation, retail revenue, gross profit, supplier purchases, transfers and warranty/return cases.

## 12. Security, offline and data integrity

Reuse existing authentication, profiles, RLS and audit patterns. Enforce stock and uniqueness constraints in the database. Use idempotent operation IDs for offline retry-safe writes. Test concurrent operations, branch isolation, backup/restore and V2 regression in staging. Never put service-role secrets in browser code. Production changes require backup, staging evidence and CEO sign-off.

## 13. Current branch implementation status (20 December 2026)

Implemented in development branch:
- Branch-specific quantity retail catalogue, stock receipts and atomic retail sales.
- Serialized handset catalogue, individual device register, normalized IMEI cross-field uniqueness, serial uniqueness and atomic sale transition. Migration 008 adds handset suppliers, purchase headers/items and a branch-checked atomic receiving RPC with payload-bound idempotency.
- RLS policies and audit triggers for retail and handset data.
- Supplier directory and transactional purchase receipts for quantity-based retail products.
- Draft/dispatch/receive transfers for quantity-based products, with branch-scoped permissions and stock movements.
- Serialized handset draft/dispatch/receive transfers with an in-transit state and identity preservation.
- Returns, warranty and repair case records with controlled case resolution and handset status transitions.
- V3 payment ledger for initial and additional retail/handset payments, with retry-safe operation IDs.
- Weighted-average cost for new retail purchases, cost snapshots on retail and handset sales, and a branch-filtered gross-profit summary view.

Not yet implemented or verified:
- Multi-line purchase entry and serialized handset supplier intake.
- Posting V3 payment ledger transactions into V2 cashbook/finance reports; service-case refund amounts are not yet posted to the ledger.
- Reconciliation of historical inventory/sales with missing acquisition-cost data.
- Offline queue/idempotent retry for V3 retail and handset sales, plus additional V3 retail/handset payments, is implemented in the browser; retries occur when the app is reopened or connectivity returns. Other workflows such as supplier purchases, transfers and service cases are not fully offline queued.
- Live Supabase migration execution, real-account branch-isolation tests (including migration 008), concurrent sale/payment/purchase tests, end-to-end offline tests on multiple devices, backup/restore evidence and production deployment.
- V3 additional payments are not yet posted into the V2 cashbook; historical inventory/sales costing needs reconciliation, and serialized handset intake now has a dedicated multi-line supplier/purchase workflow in migration 008.
- Refund amounts on service cases are informational only; actual refund/payment posting is not implemented.

Do not mark V3 release acceptance complete until every item is tested in staging and approved for production.
