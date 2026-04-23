#!/usr/bin/env bash
# Auto-generated script for report-sheet-writer
# DO NOT MODIFY — this script is executed verbatim by the OpenClaw agent
set -euo pipefail

SKILL_ID="report-sheet-writer"
export SKILL_ID
PROJECT_ROOT="${PROJECT_ROOT:-$(cd "$(dirname "$0")/../../.." && pwd)}"
export PROJECT_ROOT

# ── Environment validation ────────────────────────────────────────────────────
: "${RUN_ID:?ERROR: RUN_ID not set}"
: "${PG_CONNECTION_STRING:?ERROR: PG_CONNECTION_STRING not set}"
: "${ORG_ID:?ERROR: ORG_ID not set}"
: "${AGENT_ID:?ERROR: AGENT_ID not set}"
: "${GOOGLE_SERVICE_ACCOUNT_JSON:?ERROR: GOOGLE_SERVICE_ACCOUNT_JSON not set}"

# ── File paths ────────────────────────────────────────────────────────────────
INPUT_FILE="/tmp/cost-calculator_${RUN_ID}.json"
OUTPUT_FILE="/tmp/report-sheet-writer_${RUN_ID}.json"
export INPUT_FILE OUTPUT_FILE

# ── Input validation ──────────────────────────────────────────────────────────
[ -s "${INPUT_FILE}" ] || { echo "ERROR: input missing: ${INPUT_FILE}" >&2; exit 1; }

# ── Main logic ────────────────────────────────────────────────────────────────
# Body pre-authored by the Scripter agent. See .pipeline/skill-logic.json.
# Pattern 2b: Google service account JWT — Sheets write + Drive move
# Pattern 4: DB write postscript (update report_sheet_url + status=success)
# Requires: GOOGLE_SERVICE_ACCOUNT_JSON, INPUT_FILE, OUTPUT_FILE, RUN_ID, FOLDER_ID

if [ -z "${FOLDER_ID:-}" ]; then
  echo "ERROR: FOLDER_ID env var is required"
  exit 1
fi

# ── Step 1: Mint access token (Sheets + Drive write scopes) ──
ACCESS_TOKEN=$(python3 - <<'PYEOF'
import os
from google.oauth2 import service_account
from google.auth.transport.requests import Request

key_path = os.environ["GOOGLE_SERVICE_ACCOUNT_JSON"]
scopes = [
    "https://www.googleapis.com/auth/spreadsheets",
    "https://www.googleapis.com/auth/drive"
]
creds = service_account.Credentials.from_service_account_file(key_path, scopes=scopes)
creds.refresh(Request())
print(creds.token)
PYEOF
)

if [ -z "$ACCESS_TOKEN" ] || [ "$ACCESS_TOKEN" = "null" ]; then
  echo "ERROR: Failed to mint service account token — check GOOGLE_SERVICE_ACCOUNT_JSON"
  exit 1
fi
echo "INFO: Access token minted for Sheets + Drive"

# ── Step 2: Create sheet, populate, format headers, move to folder ──
export ACCESS_TOKEN
python3 - "$INPUT_FILE" "$OUTPUT_FILE" "${FOLDER_ID}" "${RUN_ID}" <<'PYEOF'
import json, sys, os, datetime
from googleapiclient.discovery import build
from google.oauth2 import service_account
from google.auth.transport.requests import Request

inp_path, out_path, folder_id, run_id = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4]

# Load cost summary (produced by cost-calculator)
with open(inp_path) as f:
    summary = json.load(f)

line_items          = summary.get("line_items", [])
materials_total     = summary.get("materials_total_inr", 0.0)
labour_cost         = summary.get("labour_cost_inr", 0.0)
grand_total         = summary.get("grand_total_inr", 0.0)
documents_processed = summary.get("documents_processed", 0)

# Authenticate
key_path = os.environ["GOOGLE_SERVICE_ACCOUNT_JSON"]
creds = service_account.Credentials.from_service_account_file(
    key_path,
    scopes=[
        "https://www.googleapis.com/auth/spreadsheets",
        "https://www.googleapis.com/auth/drive"
    ]
)
creds.refresh(Request())

sheets_svc = build("sheets", "v4", credentials=creds)
drive_svc  = build("drive",  "v3", credentials=creds)

# 2a: Create spreadsheet with two tabs
today_str   = datetime.date.today().strftime("%Y-%m-%d")
sheet_title = f"Estimation Report — {today_str}"

spreadsheet = sheets_svc.spreadsheets().create(
    body={
        "properties": {"title": sheet_title},
        "sheets": [
            {"properties": {"title": "Line Items",   "sheetId": 0}},
            {"properties": {"title": "Cost Summary", "sheetId": 1}}
        ]
    },
    fields="spreadsheetId,spreadsheetUrl,sheets.properties"
).execute()

spreadsheet_id  = spreadsheet["spreadsheetId"]
spreadsheet_url = spreadsheet["spreadsheetUrl"]

# Resolve actual sheetIds (Drive may re-assign them)
sheet_id_map = {
    s["properties"]["title"]: s["properties"]["sheetId"]
    for s in spreadsheet.get("sheets", [])
}
line_items_sheet_id   = sheet_id_map.get("Line Items",   0)
cost_summary_sheet_id = sheet_id_map.get("Cost Summary", 1)

print(f"INFO: Created spreadsheet: {spreadsheet_url}")

# 2b: Write Line Items tab
headers   = [["Item Name", "Source Document", "Qty / Area", "Unit", "Unit Price (INR)", "Line Total (INR)"]]
data_rows = [
    [
        item.get("item_name", ""),
        item.get("source_document", ""),
        item.get("area_or_quantity", ""),
        item.get("unit", ""),
        item.get("unit_price_inr", ""),
        item.get("line_total_inr", "")
    ]
    for item in line_items
]
sheets_svc.spreadsheets().values().update(
    spreadsheetId=spreadsheet_id,
    range="Line Items!A1",
    valueInputOption="USER_ENTERED",
    body={"values": headers + data_rows}
).execute()
print(f"INFO: Wrote {len(data_rows)} line item rows to 'Line Items' tab")

# 2c: Write Cost Summary tab
summary_rows = [
    ["Metric",               "Value (INR)"],
    ["Documents Processed",  documents_processed],
    ["Materials Total",      materials_total],
    ["Labour Cost (10%)",    labour_cost],
    ["Grand Total",          grand_total]
]
sheets_svc.spreadsheets().values().update(
    spreadsheetId=spreadsheet_id,
    range="Cost Summary!A1",
    valueInputOption="USER_ENTERED",
    body={"values": summary_rows}
).execute()
print("INFO: Wrote cost summary to 'Cost Summary' tab")

# 2d: Bold header rows on both tabs
sheets_svc.spreadsheets().batchUpdate(
    spreadsheetId=spreadsheet_id,
    body={
        "requests": [
            {
                "repeatCell": {
                    "range": {
                        "sheetId":       line_items_sheet_id,
                        "startRowIndex": 0,
                        "endRowIndex":   1
                    },
                    "cell":   {"userEnteredFormat": {"textFormat": {"bold": True}}},
                    "fields": "userEnteredFormat.textFormat.bold"
                }
            },
            {
                "repeatCell": {
                    "range": {
                        "sheetId":       cost_summary_sheet_id,
                        "startRowIndex": 0,
                        "endRowIndex":   1
                    },
                    "cell":   {"userEnteredFormat": {"textFormat": {"bold": True}}},
                    "fields": "userEnteredFormat.textFormat.bold"
                }
            }
        ]
    }
).execute()
print("INFO: Applied bold formatting to header rows")

# Step 3: Move spreadsheet into source Drive folder
drive_svc.files().update(
    fileId=spreadsheet_id,
    addParents=folder_id,
    removeParents="root",
    fields="id,parents"
).execute()
print(f"INFO: Moved sheet into Drive folder {folder_id}")

# Write output file
with open(out_path, "w") as f:
    json.dump({
        "report_sheet_url": spreadsheet_url,
        "sheet_id":         spreadsheet_id,
        "status":           "success"
    }, f, indent=2)

print(f"INFO: report-sheet-writer complete — {spreadsheet_url}")
PYEOF

SHEET_URL=$(jq -r '.report_sheet_url' "$OUTPUT_FILE")
echo "INFO: Report sheet URL: ${SHEET_URL}"

# Pattern 4: Update result_estimation_reports with final sheet URL + status=success
python3 - "$INPUT_FILE" "$OUTPUT_FILE" "${RUN_ID}" "${FOLDER_ID}" "${SHEET_URL}" <<'PYEOF'
import json, sys, os

inp_path, out_path, run_id, folder_id, sheet_url = \
    sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4], sys.argv[5]

with open(inp_path) as f:
    s = json.load(f)

record = {
    "run_id_key":           run_id,
    "folder_id":            folder_id,
    "documents_processed":  s.get("documents_processed", 0),
    "materials_total_inr":  s.get("materials_total_inr", 0.0),
    "labour_cost_inr":      s.get("labour_cost_inr", 0.0),
    "grand_total_inr":      s.get("grand_total_inr", 0.0),
    "report_sheet_url":     sheet_url,
    "status":               "success"
}

# Print as JSON array for data_writer.py
print(json.dumps([record]))
PYEOF

DB_UPDATE=$(python3 - "$INPUT_FILE" "$OUTPUT_FILE" "${RUN_ID}" "${FOLDER_ID}" "${SHEET_URL}" <<'PYEOF'
import json, sys
inp_path, _out, run_id, folder_id, sheet_url = \
    sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4], sys.argv[5]
with open(inp_path) as f:
    s = json.load(f)
record = {
    "run_id_key":           run_id,
    "folder_id":            folder_id,
    "documents_processed":  s.get("documents_processed", 0),
    "materials_total_inr":  s.get("materials_total_inr", 0.0),
    "labour_cost_inr":      s.get("labour_cost_inr", 0.0),
    "grand_total_inr":      s.get("grand_total_inr", 0.0),
    "report_sheet_url":     sheet_url,
    "status":               "success"
}
print(json.dumps([record]))
PYEOF
)

python3 "${PROJECT_ROOT}/scripts/data_writer.py" write \
  --table result_estimation_reports \
  --conflict "run_id_key" \
  --run-id "${RUN_ID}" \
  --records "${DB_UPDATE}"


# ── Output validation ─────────────────────────────────────────────────────────
[ -s "${OUTPUT_FILE}" ] || { echo "ERROR: output empty: ${OUTPUT_FILE}" >&2; exit 1; }

echo "OK: report-sheet-writer complete"
