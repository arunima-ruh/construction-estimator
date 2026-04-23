#!/usr/bin/env bash
# Auto-generated script for document-parser
# DO NOT MODIFY — this script is executed verbatim by the OpenClaw agent
set -euo pipefail

SKILL_ID="document-parser"
export SKILL_ID
PROJECT_ROOT="${PROJECT_ROOT:-$(cd "$(dirname "$0")/../../.." && pwd)}"
export PROJECT_ROOT

# ── Environment validation ────────────────────────────────────────────────────
: "${RUN_ID:?ERROR: RUN_ID not set}"
: "${PG_CONNECTION_STRING:?ERROR: PG_CONNECTION_STRING not set}"
: "${ORG_ID:?ERROR: ORG_ID not set}"
: "${AGENT_ID:?ERROR: AGENT_ID not set}"

# ── File paths ────────────────────────────────────────────────────────────────
INPUT_FILE="/tmp/drive-document-fetcher_${RUN_ID}.json"
OUTPUT_FILE="/tmp/document-parser_${RUN_ID}.json"
export INPUT_FILE OUTPUT_FILE

# ── Input validation ──────────────────────────────────────────────────────────
[ -s "${INPUT_FILE}" ] || { echo "ERROR: input missing: ${INPUT_FILE}" >&2; exit 1; }

# ── Main logic ────────────────────────────────────────────────────────────────
# Body pre-authored by the Scripter agent. See .pipeline/skill-logic.json.
# Pattern 3: Data transform — PDF parsing (pdfplumber) + Google Docs text parsing
# Pattern 4: DB write postscript
# Requires: INPUT_FILE, OUTPUT_FILE, RUN_ID, PROJECT_ROOT

python3 - "$INPUT_FILE" "$OUTPUT_FILE" "${RUN_ID}" <<'PYEOF'
import json, sys, re, os

try:
    import pdfplumber
    HAS_PDFPLUMBER = True
except ImportError:
    HAS_PDFPLUMBER = False
    print("WARNING: pdfplumber not installed — PDF table extraction disabled, will use text-layer fallback")

inp_path, out_path, run_id = sys.argv[1], sys.argv[2], sys.argv[3]

with open(inp_path) as f:
    file_entries = json.load(f)

line_items = []

# Regex for free-text line item rows:
# Matches: <item_name>   <quantity>   <unit>   <unit_price>
LINE_ITEM_RE = re.compile(
    r'^([A-Za-z][A-Za-z0-9\s/().-]{2,60?}?)\s+'
    r'([\d,]+(?:\.\d+)?)\s+'
    r'([A-Za-z]+(?:/[A-Za-z]+)?)\s+'
    r'([\d,]+(?:\.\d+)?)\s*$'
)

def parse_num(s):
    """Strip commas, convert to float. Return None on failure."""
    try:
        return float(str(s).replace(',', '').strip())
    except (ValueError, AttributeError, TypeError):
        return None

def items_from_text(text, source_doc):
    """Extract line items from plain text via regex."""
    items = []
    for line in text.splitlines():
        line = line.strip()
        if not line:
            continue
        m = LINE_ITEM_RE.match(line)
        if m:
            name       = m.group(1).strip()
            qty        = parse_num(m.group(2))
            unit       = m.group(3).strip()
            unit_price = parse_num(m.group(4))
            if qty is not None and unit_price is not None and name:
                line_total = round(qty * unit_price, 2)
                items.append({
                    "item_name":        name,
                    "source_document":  source_doc,
                    "area_or_quantity": qty,
                    "unit":             unit,
                    "unit_price_inr":   unit_price,
                    "line_total_inr":   line_total
                })
    return items

def items_from_pdf_tables(local_path, source_doc):
    """Use pdfplumber structured table extraction; fall back to text layer."""
    items = []
    try:
        with pdfplumber.open(local_path) as pdf:
            for page in pdf.pages:
                tables = page.extract_tables()
                if tables:
                    for table in tables:
                        if not table:
                            continue
                        # Expect columns: [name, qty, unit, unit_price, ...]
                        for row in table:
                            if not row or len(row) < 4:
                                continue
                            name       = str(row[0] or '').strip()
                            qty        = parse_num(row[1])
                            unit       = str(row[2] or '').strip()
                            unit_price = parse_num(row[3])
                            if not name or qty is None or unit_price is None:
                                continue
                            if qty == 0 and unit_price == 0:
                                continue  # skip blank/header rows
                            line_total = round(qty * unit_price, 2)
                            items.append({
                                "item_name":        name,
                                "source_document":  source_doc,
                                "area_or_quantity": qty,
                                "unit":             unit or "unit",
                                "unit_price_inr":   unit_price,
                                "line_total_inr":   line_total
                            })
                else:
                    # No tables on this page — fall back to text layer
                    page_text = page.extract_text() or ""
                    items.extend(items_from_text(page_text, source_doc))
    except Exception as e:
        print(f"WARNING: pdfplumber error on {source_doc}: {e}")
    return items

# Process each file
for entry in file_entries:
    file_name  = entry.get("file_name", "unknown")
    mime_type  = entry.get("mime_type", "")
    local_path = entry.get("local_path", "")
    raw_text   = entry.get("raw_text", "")

    print(f"INFO: Parsing {file_name} ({mime_type})")

    if mime_type == "application/pdf" and local_path and os.path.isfile(local_path):
        if HAS_PDFPLUMBER:
            items = items_from_pdf_tables(local_path, file_name)
        else:
            print(f"WARNING: Skipping PDF {file_name} — pdfplumber not available")
            items = []
    elif mime_type == "application/vnd.google-apps.document" and raw_text:
        items = items_from_text(raw_text, file_name)
    else:
        print(f"WARNING: Skipping {file_name} — unsupported mime type or missing content")
        items = []

    print(f"INFO: Extracted {len(items)} line items from {file_name}")
    line_items.extend(items)

print(f"INFO: Total line items extracted: {len(line_items)}")

with open(out_path, "w") as f:
    json.dump(line_items, f, indent=2)
PYEOF

echo "INFO: document-parser complete — $(jq 'length' "$OUTPUT_FILE") line items written to $OUTPUT_FILE"

# Pattern 4: Persist to result_estimation_line_items via data_writer.py
python3 "${PROJECT_ROOT}/scripts/data_writer.py" write \
  --table result_estimation_line_items \
  --conflict "run_id_key,item_name" \
  --run-id "${RUN_ID}" \
  --records "$(cat "$OUTPUT_FILE")"


# ── Output validation ─────────────────────────────────────────────────────────
[ -s "${OUTPUT_FILE}" ] || { echo "ERROR: output empty: ${OUTPUT_FILE}" >&2; exit 1; }

echo "OK: document-parser complete"
