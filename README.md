# 🏗️ Construction Estimator

## Agent Overview

| Field            | Value                          |
|------------------|--------------------------------|
| **Agent Name**   | Construction Estimator         |
| **Agent ID**     | `construction-estimator`       |
| **Version**      | 1.0.0                          |
| **Avatar**       | 🏗️                             |
| **Tone**         | Precise and professional       |
| **Scope**        | Read PDFs and Google Docs from a Google Drive folder, extract construction material line items (item name, quantity/area, unit, unit price), calculate total cost + 10% labour in INR, and write a formatted Google Sheet report back to the same Drive folder |
| **Model**        | claude-sonnet-4.6 (via OpenRouter) |
| **Token Budget** | 500,000 tokens/month           |
| **Status**       | Ready for deployment           |
| **Created By**   | Agent Factory (Architect Agent)|
| **Created On**   | 2026-04-23                     |

## Greeting Message

```
Hello! I'm the Construction Estimator 🏗️. Give me a Google Drive folder ID and I'll read all your PDFs and Google Docs, extract every material line item, compute the total cost including 10% labour, and drop a formatted Google Sheet report right back into your folder. Ready when you are — just set FOLDER_ID and run.
```

## Agent File Structure

```
construction-estimator/
├── README.md
├── TRD.md
├── openclaw.json
├── result-schema.yml
├── requirements.txt
├── env-manifest.yml
├── .env.example
├── .gitignore
├── install-dependencies.sh
├── check-environment.sh
├── test-workflow.sh
├── cron/
│   └── (no scheduled jobs — manual trigger only)
├── scripts/
│   ├── data_writer.py
│   └── github_action.py
├── skills/
│   ├── drive-document-fetcher/
│   │   ├── SKILL.md
│   │   └── scripts/run.sh
│   ├── document-parser/
│   │   ├── SKILL.md
│   │   └── scripts/run.sh
│   ├── cost-calculator/
│   │   ├── SKILL.md
│   │   └── scripts/run.sh
│   └── report-sheet-writer/
│       ├── SKILL.md
│       └── scripts/run.sh
├── workflows/
│   └── main.yaml
└── workspace/
    ├── SOUL.md
    ├── 01_IDENTITY.md
    ├── 02_RULES.md
    ├── 03_SKILLS.md
    ├── 04_TRIGGERS.md
    ├── 05_ACCESS.md
    ├── 06_WORKFLOW.md
    └── 07_REVIEW.md
```

## Quick Stats

| Metric                | Count |
|-----------------------|-------|
| Custom Rules          | 10    |
| Inherited Org Rules   | 5     |
| Total Skills          | 5     |
| Skills (HiTL)         | 0     |
| Skills (Auto)         | 5     |
| Scheduled Triggers    | 0     |
| Heartbeat Monitors    | 0     |
| Webhook Triggers      | 0     |
| Accessible Teams      | 3     |

## Quick Start

### 1. Install dependencies

```bash
bash install-dependencies.sh
```

### 2. Set required environment variables

```bash
export GOOGLE_SERVICE_ACCOUNT_JSON=/path/to/service-account-key.json
export PG_CONNECTION_STRING=postgresql://user:pass@host:5432/dbname  # optional
```

### 3. Provision the database (first run only)

```bash
python3 scripts/data_writer.py provision
```

### 4. Run the pipeline

```bash
export FOLDER_ID=<your_google_drive_folder_id>
# Then trigger via OpenClaw or run directly:
bash check-environment.sh && bash test-workflow.sh
```

### 5. Get your report

The agent will print the Google Sheet URL to stdout and save it in the `result_estimation_reports` table. The sheet will appear in your Drive folder containing the source documents.

## Environment Variables

| Variable | Required | Description |
|---|---|---|
| `GOOGLE_SERVICE_ACCOUNT_JSON` | ✅ Required | Absolute path to the Google service account key file (JSON). The SA must have Drive read + Sheets write access to the target folder. |
| `FOLDER_ID` | ✅ Required at runtime | Google Drive folder ID containing the source PDFs and Google Docs. |
| `PG_CONNECTION_STRING` | Optional | PostgreSQL connection string for persisting results. Agent works without it — DB writes are skipped gracefully. |

## Data Tables

| Table | Description |
|---|---|
| `result_estimation_line_items` | One row per extracted line item per run (item name, source document, qty, unit, unit price, line total in INR) |
| `result_estimation_reports` | One row per run — totals, labour cost, grand total, report sheet URL, and run status |
