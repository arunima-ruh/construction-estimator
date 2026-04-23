---
name: drive-document-fetcher
version: 1.0.0
description: "Authenticates with Google Drive via service account, lists all PDF and Google Docs files in the given folder ID, and downloads/exports them to local temp files for processing"
user-invocable: false
metadata:
  openclaw:
    requires:
      bins: [bash, python3, curl, jq]
      env: [GOOGLE_SERVICE_ACCOUNT_JSON, PG_CONNECTION_STRING, ORG_ID, AGENT_ID, RUN_ID]
    primaryEnv: GOOGLE_SERVICE_ACCOUNT_JSON
---

# Drive Document Fetcher

## I/O Contract

- **Input:** none
- **Output:** `/tmp/drive-document-fetcher_${RUN_ID}.json`

## Execute

```bash
bash {baseDir}/scripts/run.sh
```
