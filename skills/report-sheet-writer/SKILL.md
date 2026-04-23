---
name: report-sheet-writer
version: 1.0.0
description: "Creates a new Google Sheet in the same Drive folder, writes the line items table and cost summary with INR values, formats headers, and returns the sheet URL"
user-invocable: false
metadata:
  openclaw:
    requires:
      bins: [bash, python3, jq]
      env: [GOOGLE_SERVICE_ACCOUNT_JSON, PG_CONNECTION_STRING, ORG_ID, AGENT_ID, RUN_ID]
    primaryEnv: GOOGLE_SERVICE_ACCOUNT_JSON
---

# Report Sheet Writer

## I/O Contract

- **Input:** `/tmp/cost-calculator_${RUN_ID}.json`
- **Output:** `/tmp/report-sheet-writer_${RUN_ID}.json`
- **DB Write:** `result_estimation_reports` via `scripts/data_writer.py` (conflict: run_id_key)

## Execute

```bash
bash {baseDir}/scripts/run.sh
```
