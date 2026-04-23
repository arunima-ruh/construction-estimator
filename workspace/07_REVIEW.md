# Review — Final Summary Before Deployment

## Agent Card

| Field              | Value                          |
|--------------------|--------------------------------|
| **Name**           | 🏗️ Construction Estimator     |
| **ID**             | `construction-estimator`       |
| **Version**        | 1.0.0                          |
| **Scope**          | Read PDFs and Google Docs from a Google Drive folder, extract construction material line items, calculate total cost + 10% labour in INR, and write a formatted Google Sheet report back to the same Drive folder |
| **Tone**           | Precise and professional       |
| **Model**          | claude-sonnet-4.6 (via OpenRouter) |
| **Token Budget**   | 500,000 tokens/month           |

---

## Rules Summary

| Type               | Count                    |
|--------------------|--------------------------|
| Custom Rules       | 10                       |
| Inherited Org Rules| 5                        |
| **Total**          | **15**                   |

---

## Skills Summary

| Skill                     | Mode         |
|---------------------------|--------------|
| Data Writer               | 🟢 Auto      |
| Drive Document Fetcher    | 🟢 Auto      |
| Document Parser           | 🟢 Auto      |
| Cost Calculator           | 🟢 Auto      |
| Report Sheet Writer       | 🟢 Auto      |

| Mode     | Count |
|----------|-------|
| 🔴 HiTL | 0     |
| 🟢 Auto | 5     |
| **Total**| **5** |

---

## Triggers Summary

| Trigger                    | Type       | Schedule              |
|----------------------------|------------|-----------------------|
| On User Message            | Conversational | Always on         |
| Manual: Run Estimation Pipeline | Manual | On demand (FOLDER_ID) |

---

## Access Summary

| Field                  | Value                          |
|------------------------|--------------------------------|
| **Teams**              | Construction Estimators, Project Managers, DevOps/Admin |
| **Approver (default)** | N/A — no HiTL skills           |
| **Approver (elevated)**| N/A — no HiTL skills           |
| **Approval SLA**       | N/A — fully automated pipeline |

---

## ⚠️ Deployment Warnings

```
┌─────────────────────────────────────────────────────────────┐
│                                                             │
│  ✅  0 skills require Human-in-the-Loop                     │
│      Pipeline is fully automated                            │
│                                                             │
│  ⚠️  2 required environment variables must be set           │
│                                                             │
│     • GOOGLE_SERVICE_ACCOUNT_JSON — path to SA key file     │
│     • PG_CONNECTION_STRING — PostgreSQL (optional but        │
│       recommended for audit trails)                         │
│                                                             │
│  ⚠️  FOLDER_ID must be provided at every run                │
│                                                             │
│     • Pass as env var: export FOLDER_ID=<id>                │
│     • Or as CLI arg at runtime                              │
│                                                             │
│  ℹ️   Google Drive service account must be                  │
│      granted "Viewer" access to source folder               │
│      and "Editor" access to create new Sheets               │
│                                                             │
└─────────────────────────────────────────────────────────────┘
```

---

## Deployment Actions

| Action                                  | Status    |
|-----------------------------------------|-----------|
| [← Edit] Go back and modify any step   | Available |
| [🚀 Create Agent] Deploy and activate   | Ready     |

---

## Post-Deployment Checklist

- [ ] Set `GOOGLE_SERVICE_ACCOUNT_JSON` to the absolute path of the service account key file on the deployment host
- [ ] Grant the service account **Viewer** permission on the source Google Drive folder containing the PDFs/Docs
- [ ] Grant the service account **Editor** permission on the Google Drive folder so it can create the report Sheet
- [ ] Set `PG_CONNECTION_STRING` if you want estimation results persisted to PostgreSQL for historical querying
- [ ] Run `python3 scripts/data_writer.py provision` on first deploy to create database tables
- [ ] Run `bash install-dependencies.sh` to install Python packages: `pdfplumber`, `google-auth`, `google-auth-httplib2`, `google-api-python-client`, `requests`
- [ ] Run `bash check-environment.sh` to validate all required env vars and binaries are present
- [ ] Test with a sample folder: `export FOLDER_ID=<test_folder_id> && bash workflows/main.yaml` — verify a Google Sheet is created in the folder
- [ ] Verify the generated Sheet has both "Line Items" and "Cost Summary" tabs with correct data and bold headers
- [ ] Confirm PostgreSQL tables `result_estimation_line_items` and `result_estimation_reports` were populated (if DB configured)
