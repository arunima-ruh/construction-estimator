---
name: document-parser
version: 1.0.0
description: "Parses downloaded PDFs (using pdfplumber) and Google Docs exported text to extract structured line items: material name, area/quantity, unit, and unit price. Skips image-only pages."
user-invocable: false
metadata:
  openclaw:
    requires:
      bins: [bash, python3]
      env: [PG_CONNECTION_STRING, ORG_ID, AGENT_ID, RUN_ID]
    primaryEnv: PG_CONNECTION_STRING
---

# Document Parser

## I/O Contract

- **Input:** `/tmp/drive-document-fetcher_${RUN_ID}.json`
- **Output:** `/tmp/document-parser_${RUN_ID}.json`
- **DB Write:** `result_estimation_line_items` via `scripts/data_writer.py` (conflict: run_id_key,item_name)

## Execute

```bash
bash {baseDir}/scripts/run.sh
```
