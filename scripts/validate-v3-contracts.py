#!/usr/bin/env python3
"""Static consistency checks for the Raysis V3 migration/verification contract.

This does not execute SQL or replace Supabase staging tests. It catches missing
migration files and verification references that do not exist in the checked-in
migration source before a staging operator runs the SQL.
"""
from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parents[1]
MIGRATIONS = ROOT / "supabase" / "migrations"
VERIFICATION = ROOT / "docs" / "V3-POST-MIGRATION-VERIFICATION.sql"

EXPECTED_MIGRATIONS = [
    "202612190001_raysis_v3_retail_electronics.sql",
    "202612190002_raysis_v3_purchasing_transfers.sql",
    "202612190003_raysis_v3_costing_profit_reports.sql",
    "202612190004_raysis_v3_handset_transfers.sql",
    "202612190005_raysis_v3_handset_after_sales.sql",
    "202612190006_raysis_v3_retail_payment_ledger.sql",
    "202612190007_raysis_v3_idempotent_sales.sql",
    "202612200001_raysis_v3_phone_supplier_intake.sql",
    "202612200002_raysis_v3_unified_cashbook.sql",
]

def fail(message: str) -> None:
    print(f"FAIL: {message}", file=sys.stderr)
    raise SystemExit(1)

migration_text = {}
for filename in EXPECTED_MIGRATIONS:
    path = MIGRATIONS / filename
    if not path.is_file():
        fail(f"Missing expected migration: {path.relative_to(ROOT)}")
    migration_text[filename] = path.read_text(encoding="utf-8")

if not VERIFICATION.is_file():
    fail("Missing docs/V3-POST-MIGRATION-VERIFICATION.sql")
verification = VERIFICATION.read_text(encoding="utf-8")
all_sql = "\n".join(migration_text.values())

# Every explicit to_regprocedure() check must resolve to a function
# with the same name and argument count in the checked-in migration set.
for signature in re.findall(r"to_regprocedure\('public\.([^']+)'\)", verification, re.I):
    name, raw_args = signature.split("(", 1)
    expected_count = 0 if raw_args.rstrip(")").strip() == "" else len(raw_args.rstrip(")").split(","))
    definitions = re.findall(
        rf"create\s+or\s+replace\s+function\s+public\.{re.escape(name)}\s*\((.*?)\)",
        all_sql, re.I | re.S
    )
    counts = [0 if not args.strip() else len(args.split(",")) for args in definitions]
    if expected_count not in counts:
        fail(f"Verification references undefined RPC signature: public.{signature}")

# Only assertions explicitly labelled as index checks are treated as indexes;
# to_regclass is also used for tables and views elsewhere in this file.
for index_name in re.findall(
    r"to_regclass\('public\.([a-z0-9_]+)'\)\s+is\s+not\s+null\s+as\s+\w*index_exists",
    verification, re.I
):
    if not re.search(
        rf"create\s+unique\s+index\s+if\s+not\s+exists\s+{re.escape(index_name)}\b",
        all_sql, re.I
    ) and not re.search(
        rf"create\s+index\s+if\s+not\s+exists\s+{re.escape(index_name)}\b",
        all_sql, re.I
    ):
        fail(f"Verification references index not created by migrations: {index_name}")

required_rpcs = [
    "record_retail_sale_idempotent",
    "record_phone_sale_idempotent",
    "v3_record_additional_retail_payment",
    "create_phone_transfer",
    "open_phone_service_case",
    "receive_phone_purchase",
]
for rpc in required_rpcs:
    if not re.search(rf"create\s+or\s+replace\s+function\s+public\.{rpc}\s*\(", all_sql, re.I):
        fail(f"Required V3 RPC is missing from migration source: {rpc}")

# Payment retries must compare the complete client payload, not only amount/method.
payment_sql = migration_text["202612190006_raysis_v3_retail_payment_ledger.sql"]
for field, argument in [("reference_number", "p_reference_number"), ("notes", "p_notes")]:
    check = rf"v_existing\.{field}\s+is\s+distinct\s+from\s+nullif\(trim\({argument}\)"
    if len(re.findall(check, payment_sql, re.I)) < 3:
        fail(f"Payment retry validation does not compare {field} in every retry path")

# Idempotent retries must not return another branch's sale/payment identifiers.
for filename, table in [
    ("202612190006_raysis_v3_retail_payment_ledger.sql", "v3_retail_payments"),
    ("202612190007_raysis_v3_idempotent_sales.sql", "retail_sales"),
    ("202612190007_raysis_v3_idempotent_sales.sql", "phone_sales"),
]:
    sql = migration_text[filename]
    guard = r"v_role\s*<>\s*'ceo'\s+and\s+v_branch\s+is\s+distinct\s+from\s+v_existing\.branch_name"
    if len(re.findall(guard, sql, re.I)) < 3:
        fail(f"Idempotent retry paths for {table} do not all enforce branch scope")

# Client-side retry queues must retain account and branch boundaries.
app_path = ROOT / "index.html"
if not app_path.is_file():
    fail("Missing index.html")
app = app_path.read_text(encoding="utf-8")
branch_guard = "op.userId!==syncUserId||(syncBranch!=='All'&&op.branch!==syncBranch)"
if app.count(branch_guard) < 2:
    fail("V3 sale and payment queue sync must both enforce the captured account and branch scope")
if "function updateV3SaleQueueOperation(id,patch,expectedStatus)" not in app:
    fail("V3 sale status updates must re-read the latest queue before patching one operation")
if "function updateV3PaymentQueueOperation(id,patch,expectedStatus)" not in app:
    fail("V3 payment status updates must re-read the latest queue before patching one operation")
if app.count("if(!merged.has(op.id))merged.set(op.id,op);") < 2:
    fail("V3 queue append operations must not overwrite newer same-ID status from another tab")
if app.count("},'sending');") < 4:
    fail("V3 sale and payment sync responses must only update operations still marked sending")
retry_guard = "op.userId!==session?.userId||(session.branch!=='All'&&op.branch!==session.branch)"
if app.count(retry_guard) < 2:
    fail("Manual sale and payment retries must enforce account and branch scope")
if "let v3PaymentSubmitting=false;" not in app:
    fail("V3 payment submit duplicate-prevention guard is missing")
if "if(v3PaymentSubmitting){alert(" not in app:
    fail("V3 payment submit must reject a second in-flight submission")
if "clientOperationId:crypto.randomUUID()" not in app:
    fail("V3 payment queue must persist a stable client operation ID before sync")
if "const latest=readV3SaleQueue(),merged=new Map(latest.map(op=>[op.id,op]))" not in app:
    fail("V3 sale queue writes must merge against the latest persisted queue")
if "const latest=readV3PaymentQueue(),merged=new Map(latest.map(op=>[op.id,op]))" not in app:
    fail("V3 payment queue writes must merge against the latest persisted queue")
if "function removeV3SaleQueueOperation(id)" not in app or "function removeV3PaymentQueueOperation(id)" not in app:
    fail("V3 queue removals must target one operation without replacing a stale queue snapshot")
if "window.addEventListener('storage',event=>" not in app:
    fail("V3 queue and cache views must refresh when another tab changes local storage")
if "changed===V3_SALE_QUEUE_KEY" not in app or "changed===V3_PAYMENT_QUEUE_KEY" not in app:
    fail("Cross-tab storage listener must refresh both V3 sale and payment queues")
if "const syncUserId=session.userId,syncBranch=session.branch" not in app:
    fail("V3 queue flushes must capture the originating account and branch")
if "const sameSyncSession=()=>!!session&&session.userId===syncUserId&&session.branch===syncBranch" not in app:
    fail("V3 queue flushes must stop applying responses after an account or branch switch")
if app.count("if(!sameSyncSession())break;") < 4:
    fail("V3 queue flushes must recheck the session after asynchronous server responses")

# Handset supplier intake must remain atomic, branch-scoped and auditable.
cashbook_sql = migration_text["202612200002_raysis_v3_unified_cashbook.sql"]
for required in [
    "create or replace view public.raysis_unified_cashbook",
    "security_invoker=true",
    "'V2_PRINT'::text as source_system",
    "'V3_RETAIL'",
    "'V3_HANDSET'",
    "union all",
    "viewer.role='ceo' or viewer.branch_name=s.branch_name",
    "viewer.role='ceo' or viewer.branch_name=p.branch_name",
    "revoke all on public.raysis_unified_cashbook from public,anon",
    "grant select on public.raysis_unified_cashbook to authenticated",
]:
    if required.lower() not in cashbook_sql.lower():
        fail(f"Unified cashbook migration is missing required contract: {required}")
if "raysis_unified_cashbook" not in app or "payment_date" not in app:
    fail("Finance report must query the unified cashbook by actual payment date")
if "id='unifiedCashbookTable'" not in app:
    fail("Unified cashbook table container is missing")
if "['Unified cashbook','unifiedCashbookTable']" not in app:
    fail("Unified cashbook must be included in the report CSV export")

phone_intake_sql = migration_text["202612200001_raysis_v3_phone_supplier_intake.sql"]
for required in [
    "create table if not exists public.phone_suppliers",
    "create table if not exists public.phone_purchases",
    "create table if not exists public.phone_purchase_items",
    "create or replace function public.receive_phone_purchase(",
    "client_operation_id uuid not null unique",
    "payload_hash text not null",
    "phone_purchases_select_branch",
    "phone_purchase_items_select_branch",
    "phone_suppliers_select_auth",
    "d.imei1_normalized",
    "d.imei2_normalized",
    "d.serial_normalized",
    "Duplicate IMEI or serial within this purchase",
    "Branch access denied",
    "capture_raysis_phone_purchase_audit",
    "grant execute on function public.receive_phone_purchase(bigint,text,text,date,text,jsonb,uuid) to authenticated",
]:
    if required.lower() not in phone_intake_sql.lower():
        fail(f"Handset supplier intake migration is missing required contract: {required}")
if "function savePhoneSupplier()" not in app or "function receivePhonePurchase()" not in app:
    fail("Handset supplier registration and purchase intake UI handlers are required")
if "supabaseClient.rpc('receive_phone_purchase'" not in app:
    fail("Handset intake must call the atomic receive_phone_purchase RPC")
if "phonePurchasesTable" not in app or "phoneSuppliersTable" not in app:
    fail("Handset supplier and purchase history views are required")
if "raysis_v3_phone_purchase_pending_" not in app or "payload:payloadText" not in app:
    fail("Handset purchase retries must persist the operation ID and exact payload before sending")
if "localStorage.removeItem(pendingKey)" not in app:
    fail("Confirmed or rejected handset purchase operations must clear the local retry marker")


print(f"PASS: all {len(EXPECTED_MIGRATIONS)} V3 migrations are present")
print("PASS: verification RPC signatures match migration definitions")
print("PASS: verification index names match migration definitions")
print(f"PASS: {len(required_rpcs)} critical V3 RPC definitions are present")
