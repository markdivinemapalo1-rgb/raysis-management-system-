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

Retail accessory sales validate stock server-side, record receipts and deduct quantities atomically. Handset sales select a specific physical device, capture its identity, record the sale and mark the device sold in one transaction. Retail and handset sales snapshot cost of goods at sale time. A branch-level profit view reports revenue, cash collected, outstanding balance, cost of goods and gross profit. Integration with V2 customer, payment ledger, cashbook, deposit and partial-payment workflows remains pending.

## 7. Branch transfers

Quantity-based transfers use a two-step dispatch/receipt process. A draft requires a matching active SKU in both branches and does not change stock. Dispatch locks and deducts source stock and records a transfer_out movement. Receipt is restricted to the destination branch (or CEO), adds stock and records transfer_in. RPCs: create_retail_transfer, dispatch_retail_transfer and receive_retail_transfer. Transfers cannot be dispatched or received twice. Handset transfers, partial receipts and discrepancy handling remain pending.

## 8. Warranty, returns and repairs

Maintain warranty provider/terms, start and end dates, customer and sale references, claim/repair notes, status and resolution. Returns and exchanges must use controlled workflows and audit records; they must not silently erase the original sale.

## 9. CEO reporting

Provide consolidated and branch-filtered views for handset status, accessory quantities, low-stock alerts, stock valuation, retail revenue, gross profit, supplier purchases, transfers and warranty/return cases.

## 10. Security, offline and data integrity

Reuse existing authentication, profiles, RLS and audit patterns. Enforce stock and uniqueness constraints in the database. Use idempotent operation IDs for offline retry-safe writes. Test concurrent operations, branch isolation, backup/restore and V2 regression in staging. Never put service-role secrets in browser code. Production changes require backup, staging evidence and CEO sign-off.

## 11. Current branch implementation status (19 December 2026)

Implemented in development branch:
- Branch-specific quantity retail catalogue, stock receipts and atomic retail sales.
- Serialized handset catalogue, individual device register, normalized IMEI cross-field uniqueness, serial uniqueness and atomic sale transition.
- RLS policies and audit triggers for retail and handset data.
- Supplier directory and transactional purchase receipts for quantity-based retail products.
- Draft/dispatch/receive transfers for quantity-based products, with branch-scoped permissions and stock movements.
- Weighted-average cost for new retail purchases, cost snapshots on retail and handset sales, and a branch-filtered gross-profit summary view.

Not yet implemented or verified:
- Multi-line purchase entry, handset purchasing and handset transfers.
- Serialized handset supplier intake and branch transfers.
- Returns, warranty and repairs.
- Retail sales integration with V2 payment ledger/cashbook.
- Reconciliation of historical inventory/sales with missing acquisition-cost data.
- Offline queue/idempotent retry for V3 retail/handset writes.
- Live Supabase migration execution, real-account branch-isolation tests, concurrency tests and production deployment.

Do not mark V3 release acceptance complete until every item is tested in staging and approved for production.
