---
name: cost-calculator
version: 1.0.0
description: "Aggregates all line items across documents, computes materials total, adds 10% labour cost, and produces the grand total in INR"
user-invocable: false
metadata:
  openclaw:
    requires:
      bins: [bash, python3]
      env: [PG_CONNECTION_STRING, ORG_ID, AGENT_ID, RUN_ID]
    primaryEnv: PG_CONNECTION_STRING
---

# Cost Calculator

## I/O Contract

- **Input:** `/tmp/document-parser_${RUN_ID}.json`
- **Output:** `/tmp/cost-calculator_${RUN_ID}.json`
- **DB Write:** `result_estimation_reports` via `scripts/data_writer.py` (conflict: run_id_key)

## Execute

```bash
bash {baseDir}/scripts/run.sh
```
