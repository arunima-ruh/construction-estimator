# Workflow — End-to-End Process Flow

## Complete Workflow

```
┌──────────────────────────────────────────────────────────────────────────┐
│                                                                          │
│   PHASE 1: TRIGGER & SETUP                                              │
│                                                                          │
│   Developer sets FOLDER_ID env var and runs the agent          [T2]     │
│           ↓                                                              │
│   Agent generates RUN_ID = folder_id + ISO timestamp           ← [Auto] │
│           ↓                                                              │
│   Provisions DB schema via scripts/data_writer.py provision    ← [Auto] │
│           ↓                                                              │
│   If FOLDER_ID missing → exit with error                                 │
│   If DB unavailable   → continue (DB writes skipped, not fatal)         │
│                                                                          │
├──────────────────────────────────────────────────────────────────────────┤
│                                                                          │
│   PHASE 2: DOCUMENT INGESTION (drive-document-fetcher)                  │
│                                                                          │
│   Mint Google service account access token (Drive + Docs scopes)← [Auto]│
│           ↓                                                              │
│   Call Drive API: list files in FOLDER_ID                      ← [Auto] │
│     Filter: application/pdf + application/vnd.google-apps.document      │
│           ↓                                                              │
│   For each PDF → download binary to /tmp/                      ← [Auto] │
│   For each Google Doc → fetch via Docs API, extract paragraphs ← [Auto] │
│           ↓                                                              │
│   Write /tmp/drive_files_${RUN_ID}.json                        ← [Auto] │
│           ↓                                                              │
│   If 0 files found → write empty output, log warning, exit 0            │
│   If token mint fails → exit 1 with error message                       │
│   If Drive API returns non-200 → exit 1 with HTTP status                │
│                                                                          │
├──────────────────────────────────────────────────────────────────────────┤
│                                                                          │
│   PHASE 3: LINE ITEM EXTRACTION (document-parser)                       │
│                                                                          │
│   Read /tmp/drive_files_${RUN_ID}.json                         ← [Auto] │
│           ↓                                                              │
│   For each PDF: run pdfplumber table extraction                ← [Auto] │
│     If tables found → extract rows (name, qty, unit, price)             │
│     If no tables → fall back to text-layer regex extraction             │
│     If image-only page → skip with warning log                          │
│           ↓                                                              │
│   For each Google Doc: run regex extraction on paragraph text  ← [Auto] │
│           ↓                                                              │
│   Compute line_total_inr = area_or_quantity × unit_price_inr   ← [Auto] │
│           ↓                                                              │
│   Write /tmp/line_items_${RUN_ID}.json                         ← [Auto] │
│           ↓                                                              │
│   Persist to result_estimation_line_items via data_writer.py   ← [Auto] │
│           ↓                                                              │
│   If 0 items extracted total → log warning, continue (not fatal)        │
│                                                                          │
├──────────────────────────────────────────────────────────────────────────┤
│                                                                          │
│   PHASE 4: COST CALCULATION (cost-calculator)                           │
│                                                                          │
│   Read /tmp/line_items_${RUN_ID}.json                          ← [Auto] │
│           ↓                                                              │
│   Sum all line_total_inr → materials_total_inr                 ← [Auto] │
│           ↓                                                              │
│   Apply 10% labour surcharge: labour_cost_inr = materials × 0.10← [Auto]│
│           ↓                                                              │
│   grand_total_inr = materials_total + labour_cost              ← [Auto] │
│           ↓                                                              │
│   Write /tmp/cost_summary_${RUN_ID}.json (status = "partial")  ← [Auto] │
│           ↓                                                              │
│   Persist partial row to result_estimation_reports             ← [Auto] │
│                                                                          │
├──────────────────────────────────────────────────────────────────────────┤
│                                                                          │
│   PHASE 5: REPORT GENERATION (report-sheet-writer)                      │
│                                                                          │
│   Mint access token (Sheets + Drive write scopes)              ← [Auto] │
│           ↓                                                              │
│   Create new Google Sheet: "Estimation Report — YYYY-MM-DD"    ← [Auto] │
│     Tab 1: Line Items — columns: Item Name, Source Document,            │
│             Qty/Area, Unit, Unit Price (INR), Line Total (INR)          │
│     Tab 2: Cost Summary — Materials Total, Labour (10%), Grand Total    │
│           ↓                                                              │
│   Write all line item rows to "Line Items" tab                 ← [Auto] │
│           ↓                                                              │
│   Write cost summary rows to "Cost Summary" tab                ← [Auto] │
│           ↓                                                              │
│   Bold header rows on both tabs                                ← [Auto] │
│           ↓                                                              │
│   Move spreadsheet into source Drive folder (FOLDER_ID)        ← [Auto] │
│           ↓                                                              │
│   Write /tmp/report_result_${RUN_ID}.json (sheet URL, status)  ← [Auto] │
│           ↓                                                              │
│   Upsert result_estimation_reports with sheet URL + status=success← [Auto]│
│           ↓                                                              │
│   Output sheet URL to stdout                                   ← [Auto] │
│           ↓                                                              │
│   If Sheets API error → log error, mark status=failed, exit 1           │
│                                                                          │
└──────────────────────────────────────────────────────────────────────────┘
```

## Exception Handling

| Exception                        | Agent Action                          | Escalation           |
|----------------------------------|---------------------------------------|----------------------|
| `FOLDER_ID` env var missing      | Exit immediately with clear error: "ERROR: FOLDER_ID env var is required" | Developer to set env var |
| `GOOGLE_SERVICE_ACCOUNT_JSON` invalid or missing | Exit with error: "Failed to mint service account token" | Developer to check SA key path |
| Drive API returns non-200 (rate limit, auth error) | Exit 1 with HTTP status logged; retry up to 3× with backoff on 429 | Developer to check Drive quota |
| PDF has no extractable text (image-only) | Log warning with file name, skip page, continue | No escalation — partial result |
| PDF file download fails (network error) | Log warning with file name, skip file, continue | No escalation — partial result |
| Zero line items extracted from all documents | Log warning, write empty line_items.json, continue to cost-calculator | Developer reviews source documents |
| Sheets API fails to create spreadsheet | Exit 1 with error; cost_summary already on disk — run can be re-attempted | Developer to check Sheets quota |
| PostgreSQL connection fails (`PG_CONNECTION_STRING`) | Skip all DB writes silently; pipeline still produces the Google Sheet | Developer to fix DB connection |
| Google Sheet move to folder fails | Log warning; sheet was created but may be in root Drive — URL still returned | Developer to move sheet manually |
