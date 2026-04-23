#!/usr/bin/env bash
# Auto-generated script for cost-calculator
# DO NOT MODIFY — this script is executed verbatim by the OpenClaw agent
set -euo pipefail

SKILL_ID="cost-calculator"
export SKILL_ID
PROJECT_ROOT="${PROJECT_ROOT:-$(cd "$(dirname "$0")/../../.." && pwd)}"
export PROJECT_ROOT

# ── Environment validation ────────────────────────────────────────────────────
: "${RUN_ID:?ERROR: RUN_ID not set}"
: "${PG_CONNECTION_STRING:?ERROR: PG_CONNECTION_STRING not set}"
: "${ORG_ID:?ERROR: ORG_ID not set}"
: "${AGENT_ID:?ERROR: AGENT_ID not set}"

# ── File paths ────────────────────────────────────────────────────────────────
INPUT_FILE="/tmp/document-parser_${RUN_ID}.json"
OUTPUT_FILE="/tmp/cost-calculator_${RUN_ID}.json"
export INPUT_FILE OUTPUT_FILE

# ── Input validation ──────────────────────────────────────────────────────────
[ -s "${INPUT_FILE}" ] || { echo "ERROR: input missing: ${INPUT_FILE}" >&2; exit 1; }

# ── Main logic ────────────────────────────────────────────────────────────────
# Body pre-authored by the Scripter agent. See .pipeline/skill-logic.json.
# Pattern 3: Data transform — aggregate line items, apply 10% labour surcharge
# Pattern 4: DB write postscript
# Requires: INPUT_FILE, OUTPUT_FILE, RUN_ID, PROJECT_ROOT, FOLDER_ID

FOLDER_ID="${FOLDER_ID:-unknown}"

python3 - "$INPUT_FILE" "$OUTPUT_FILE" "${RUN_ID}" "${FOLDER_ID}" <<'PYEOF'
import json, sys

inp_path, out_path, run_id, folder_id = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4]

with open(inp_path) as f:
    line_items = json.load(f)

# Sum all line totals
materials_total = sum(
    float(item.get("line_total_inr") or 0.0)
    for item in line_items
)
labour_cost     = round(materials_total * 0.10, 2)
grand_total     = round(materials_total + labour_cost, 2)
materials_total = round(materials_total, 2)

# Count unique source documents
docs_set = {
    item.get("source_document", "")
    for item in line_items
    if item.get("source_document")
}
documents_processed = len(docs_set)

print(f"INFO: {len(line_items)} line items from {documents_processed} documents")
print(f"INFO: Materials total : INR {materials_total:,.2f}")
print(f"INFO: Labour cost 10% : INR {labour_cost:,.2f}")
print(f"INFO: Grand total     : INR {grand_total:,.2f}")

cost_summary = {
    "run_id_key":           run_id,
    "folder_id":            folder_id,
    "documents_processed":  documents_processed,
    "materials_total_inr":  materials_total,
    "labour_cost_inr":      labour_cost,
    "grand_total_inr":      grand_total,
    "report_sheet_url":     None,
    "status":               "partial",
    "line_items":           line_items
}

with open(out_path, "w") as f:
    json.dump(cost_summary, f, indent=2)
PYEOF

echo "INFO: cost-calculator complete — grand total: $(jq '.grand_total_inr' "$OUTPUT_FILE") INR"

# Pattern 4: Persist summary row (strip line_items to keep record small)
DB_PAYLOAD=$(python3 - "$OUTPUT_FILE" <<'PYEOF'
import json, sys
with open(sys.argv[1]) as f:
    d = json.load(f)
d.pop('line_items', None)
print(json.dumps([d]))
PYEOF
)

python3 "${PROJECT_ROOT}/scripts/data_writer.py" write \
  --table result_estimation_reports \
  --conflict "run_id_key" \
  --run-id "${RUN_ID}" \
  --records "${DB_PAYLOAD}"


# ── Output validation ─────────────────────────────────────────────────────────
[ -s "${OUTPUT_FILE}" ] || { echo "ERROR: output empty: ${OUTPUT_FILE}" >&2; exit 1; }

echo "OK: cost-calculator complete"
