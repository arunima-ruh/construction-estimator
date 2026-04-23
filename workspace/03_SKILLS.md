# Step 3 of 5 — Skills

## Plain English Description (Input)

```
Read PDFs and Google Docs from a Google Drive folder (identified by folder_id), extract construction material line items (item name, quantity/area, unit, unit price), calculate total cost + 10% labour in INR, and write a formatted Google Sheet report back to the same Drive folder.
```

## Added Skills

| #    | Skill ID          | Skill Name           | Mode   | Risk Level | Description                |
|------|-------------------|----------------------|--------|------------|----------------------------|
| S1   | `data-writer`     | Data Writer          | Auto   | Low        | Handles all PostgreSQL upsert operations for line items and report summaries via data_writer.py |
| S2   | `drive-document-fetcher` | Drive Document Fetcher | Auto | Medium | Authenticates with Google Drive via service account, lists all PDF and Google Docs files in the given folder, and downloads/exports them to local temp files |
| S3   | `document-parser` | Document Parser      | Auto   | Low        | Parses downloaded PDFs (pdfplumber) and Google Docs exported text to extract structured line items: item name, area/quantity, unit, unit price |
| S4   | `cost-calculator` | Cost Calculator      | Auto   | Low        | Aggregates all line items across documents, computes materials total, adds 10% labour cost, and produces the grand total in INR |
| S5   | `report-sheet-writer` | Report Sheet Writer | Auto | Medium   | Creates a new Google Sheet in the same Drive folder, writes the line items table and cost summary with INR values, formats headers, and returns the sheet URL |

## Execution Mode Summary

| Mode  | Count | Skill IDs                  |
|-------|-------|----------------------------|
| HiTL  | 0     | None                       |
| Auto  | 5     | data-writer, drive-document-fetcher, document-parser, cost-calculator, report-sheet-writer |

## HiTL Skills — Approval Details

| Skill ID          | Action Requiring Approval        | Approver              |
|-------------------|----------------------------------|-----------------------|
| None              | All skills run fully automated   | N/A                   |

## Skill Dependencies (Execution Order)

```
data-writer (schema provision)
    ↓
drive-document-fetcher
    ↓
document-parser
    ↓
cost-calculator
    ↓
report-sheet-writer
```

## Skills Not Found in Library — Custom Built

| Skill ID              | Reason for Custom Build                |
|-----------------------|----------------------------------------|
| `drive-document-fetcher` | No ClawHub skill for Google Drive service-account file listing + PDF/Docs download |
| `document-parser`     | Domain-specific extraction logic: pdfplumber table parsing + regex fallback for construction BOQ format |
| `cost-calculator`     | Domain-specific aggregation with fixed 10% labour surcharge rule |
| `report-sheet-writer` | No ClawHub skill for creating + populating + relocating a Google Sheet via service account |

## ClawHub Skills Considered but Not Added

| Skill Name        | Relevance | Reason Not Added                    |
|-------------------|-----------|-------------------------------------|
| None — all suggestions accepted | — | No ClawHub skills matched the Google Drive + Sheets service-account workflow for construction estimation |
