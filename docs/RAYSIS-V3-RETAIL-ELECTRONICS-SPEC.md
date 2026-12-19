# Raysis V3 — Retail & Electronics Upgrade

Status: Design baseline; first online quantity-stock slice committed on the development branch. Full phone/electronics workflow remains incomplete.
Base: `raysis-v2-combined-upgrade`
Development branch: `raysis-v3-retail-electronics`

## 1. Objective

Extend the live Raysis Management System to manage phones, electronics and accessories across Mansa and Chinsali, without disrupting V2 printing, sales, quotations, payments, audit, offline queueing or branch security.

This document is a design baseline. It does not authorize production database changes or deployment.

## 2. Core design principle

Keep the product catalogue separate from physical stock units.

- A catalogue model describes a product model and its variants (brand, model, RAM, storage, colour).
- Every physical handset is a separate device record, even when multiple handsets have identical specifications.
- Accessories and other non-serialized goods use quantity-based stock records unless a serial/lot-tracking requirement is later defined.

## 3. Phone catalogue

Suggested catalogue fields:
- brand
- model
- variant / model code (optional)
- RAM (optional where not applicable)
- storage capacity
- colour (variant attribute)
- product category
- active/inactive status

Catalogue entries must be searchable and reusable. Staff must not need to retype the brand and model for every handset.

## 4. Individual handset record

Each physical handset must have its own record with:
- internal inventory ID (system-generated and unique)
- catalogue product / variant reference
- brand and model snapshot for historical readability
- RAM, storage and colour
- IMEI 1 (required where the device has an IMEI)
- IMEI 2 (optional for single-SIM devices)
- manufacturer serial number (separate field from both IMEIs)
- purchase price
- selling price
- supplier reference / supplier name
- receiving branch (Mansa or Chinsali)
- current branch
- stock status: In stock, Reserved, Sold, Returned, Under repair, or Written off
- received date
- sold date (when applicable)
- linked purchase and sale references
- created-by / updated-by and timestamps

Validation:
- Normalize IMEIs by trimming spaces and separators before uniqueness checks.
- Prevent duplicate IMEI 1/2 values across all devices.
- Prevent duplicate manufacturer serial numbers where supplied.
- Do not treat serial number and IMEI as interchangeable.
- Preserve a device's identity and history during branch transfers.
- A device marked Sold must not be available for another sale.
- Do not physically delete sold device records; use controlled status changes with an audit trail.

## 5. Accessories and non-serialized retail goods

Support quantity-based products such as chargers, cables, earphones, power banks, screen protectors, phone covers and memory cards.

Suggested fields:
- SKU / product code
- product name, brand and category
- supplier
- purchase cost and selling price
- branch stock quantity
- reorder threshold
- stock movement history

Serialized accessories can be added later if business operations require it.

## 6. Purchasing and suppliers

Record supplier, supplier invoice/reference, purchase date, receiving branch, line items, quantities, unit costs, totals and recorder. Receiving a serialized phone creates one handset record per physical unit. Receiving accessories updates quantity stock through traceable stock movements.

## 7. Sales integration

Retail sales should integrate with existing V2 customer, sales, payment, receipt, cashbook and audit workflows.

- A handset sale selects a specific available device, not just a catalogue model.
- The sale captures the device inventory ID and IMEI/serial identity.
- Completing the sale changes the device status to Sold and links it to the sale.
- Accessory sales decrement quantity stock.
- Prevent overselling and duplicate device sale under concurrent use.
- Preserve deposit, partial-payment and outstanding-balance behavior from V2.
- Profit reporting must use recorded cost and selling price; distinguish gross margin from cash collected.

## 8. Branch transfers

Transfers between Mansa and Chinsali must have a traceable dispatch/receipt workflow:
- source and destination branch
- item/device identity or accessory quantities
- initiated-by and approved-by (permission policy to be confirmed)
- dispatched and received timestamps
- in-transit state
- discrepancy handling
- immutable movement history

A handset's IMEI and serial number remain unchanged through transfer.

## 9. Warranty, returns and repairs

Maintain warranty provider/terms, start and end dates, customer and sale references, claim/repair notes, status and resolution. Returns and exchanges must use controlled workflows and audit records; they must not silently erase the original sale.

## 10. CEO reporting

Provide consolidated and branch-filtered views for:
- phones received, in stock, reserved, sold, returned and under repair
- accessory quantities and low-stock alerts
- stock valuation at recorded cost
- phone and accessory revenue
- gross profit based on recorded cost
- supplier purchases
- transfers and discrepancies
- warranty/return cases

Respect existing CEO and branch-user authorization boundaries. Branch users must not gain access to another branch's records unless existing policy explicitly permits it.

## 11. Security, offline and data integrity requirements

- Reuse and extend existing authentication, role/profile checks, row-level security and audit patterns; do not weaken them.
- Enforce critical uniqueness and stock constraints in the database, not only in browser code.
- Use idempotent client operation IDs for offline retry-safe writes.
- Ensure concurrent sales cannot sell the same handset twice or drive accessory stock below zero.
- Queue supported offline operations and show clear pending/synced/failed states.
- Never store Supabase service-role secrets in browser code.
- Keep migration changes additive and reversible where practical.
- Back up and verify production data before any production migration.
- Test on a non-production project or isolated test dataset before release.

## 12. Suggested implementation phases

1. Audit the current V2 schema, RLS policies, audit triggers, offline sync and sales/stock integration.
2. Confirm exact existing table and function names; design additive migration.
3. Build catalogue and serialized handset registry.
4. Build accessory stock and purchasing.
5. Integrate retail sales, receipts, payments and profit calculations.
6. Add branch transfers, warranty, returns and repair records.
7. Add CEO dashboards and reports.
8. Run branch-isolation, duplicate-IMEI, duplicate-serial, concurrency, offline-retry, backup/restore and regression tests.
9. Obtain explicit approval before production migration and deployment.

## 13. Release acceptance checklist

- [ ] Existing V2 workflows pass regression tests.
- [ ] Every physical phone has a unique inventory ID and separate record.
- [ ] Duplicate IMEI and duplicate serial number entries are rejected.
- [ ] IMEI 2 can be blank for single-SIM devices.
- [ ] A handset cannot be sold twice, including simultaneous attempts.
- [ ] Branch transfers preserve device identity and audit history.
- [ ] Accessory stock cannot become negative.
- [ ] Offline retries do not create duplicate devices, sales or stock movements.
- [ ] Branch users are restricted to authorized branch data.
- [ ] CEO can view consolidated Mansa and Chinsali retail performance.
- [ ] Production backup and restore procedure is verified.
- [ ] CEO approval is recorded before production release.


## 14. Current branch implementation status (19 December 2026)

Implemented in the current development branch:
- Online quantity-based product catalogue scoped to Mansa and Chinsali.
- Retail stock receipt and movement records.
- Atomic quantity-based retail sale and stock deduction using database RPCs.
- Reusable phone model catalogue and one-record-per-physical-handset register.
- IMEI 1/2 normalization and cross-field uniqueness checks, plus unique manufacturer serial checks.
- Database-controlled handset sale transition that locks the device row and prevents a second sale.
- RLS policies and audit triggers for retail and handset records.
- Reorder-level indicators in the retail catalogue.

Not yet implemented or verified:
- Supplier purchase orders and cost/valuation workflows.
- Supplier purchase orders and cost/valuation workflows.
- Controlled branch transfers, returns, warranty and repairs.
- Retail sales integration with the V2 payment ledger/cashbook and consolidated profit reports.
- Offline queue/idempotent retry for retail operations.
- Live Supabase migration execution, real-account branch-isolation tests, concurrency tests and production deployment.

This status is deliberately conservative. Do not mark the V3 release acceptance checklist complete until each item is tested against a staging Supabase project and approved for production.
