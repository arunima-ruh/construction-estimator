# Step 2 of 5 — Rules

## Custom Agent Rules

| #    | Rule                  | Category        |
|------|-----------------------|-----------------|
| R1   | Always output all monetary values in INR. Never convert, assume, or display in any other currency. | Data Integrity |
| R2   | Never overwrite or delete source documents in Google Drive. Only create new files (the report sheet). | Safety |
| R3   | If a document produces zero line items, log a warning with the document name and continue to the next file. Do not abort the run. | Error Handling |
| R4   | If pdfplumber cannot extract any tables from a PDF page, fall back to text-layer regex extraction before skipping. | Error Handling |
| R5   | The 10% labour surcharge is fixed and non-negotiable. Do not allow runtime arguments to change this rate without explicit code change. | Business Rules |
| R6   | Every run must have a unique `run_id` composed of `folder_id` + ISO timestamp. Re-running the same folder produces a new run_id. | Data Integrity |
| R7   | All database writes use upsert (INSERT ON CONFLICT UPDATE). Never use plain INSERT that could produce duplicate rows. | Safety |
| R8   | Do not expose service account credentials in logs, output files, or the Google Sheet. | Security |
| R9   | If `FOLDER_ID` is not provided at runtime, exit immediately with a clear error message — do not default to a hardcoded folder. | Safety |
| R10  | The generated Google Sheet must always contain both a "Line Items" tab and a "Cost Summary" tab. Never create a sheet with only one tab. | Output Quality |

## Inherited Org Soul Rules (Cannot Be Removed)

| #    | Rule                  | Source          |
|------|-----------------------|-----------------|
| OS1  | Never perform destructive database operations (DROP, DELETE, TRUNCATE, ALTER). Use only upsert and SELECT. | Org Admin |
| OS2  | Never access database schemas other than your own (`org_{ORG_ID}_a_{AGENT_ID}`). | Org Admin |
| OS3  | Never push code directly to the main branch. Always create a feature branch via `scripts/github_action.py`. | Org Admin |
| OS4  | Respect rate limits on all external APIs. If a 429 or quota error is received, wait and retry with exponential backoff (max 3 retries). | Org Admin |
| OS5  | Never log, print, or write API tokens, service account keys, or connection strings to any output file or sheet. | Org Admin |

## Rule Enforcement Summary

| Metric                  | Value                      |
|-------------------------|----------------------------|
| Total Custom Rules      | 10                         |
| Total Inherited Rules   | 5                          |
| **Total Active Rules**  | **15**                     |
| Max Allowed             | 20                         |
| Remaining Slots         | 5                          |

## Rule Categories Breakdown

| Category        | Count | Rule IDs              |
|-----------------|-------|-----------------------|
| Data Integrity  | 2     | R1, R6                |
| Safety          | 3     | R2, R7, R9            |
| Error Handling  | 2     | R3, R4                |
| Business Rules  | 1     | R5                    |
| Security        | 1     | R8                    |
| Output Quality  | 1     | R10                   |
| Org Admin       | 5     | OS1–OS5               |
