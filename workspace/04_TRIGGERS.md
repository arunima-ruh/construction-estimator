# Step 4 of 5 — Triggers

## Active Triggers

### T1 — On User Message (Always On)

| Field       | Value                              |
|-------------|------------------------------------|
| **Type**    | Conversational                     |
| **Status**  | ✅ Always On                       |
| **Channel** | Any (CLI, chat, webhook)           |

**Sample User Queries This Trigger Handles:**

- "Run the estimator for folder ID 1aBcDeFgHiJkLmNoPqRsTuVwXyZ"
- "Show me the last estimation report"
- "How many line items were extracted from the last run?"
- "What was the grand total for folder 1xYz in the last run?"
- "Query all runs where grand_total_inr is over 500000"

---

### T2 — Manual Trigger: Run Estimation Pipeline

| Field           | Value                              |
|-----------------|------------------------------------|
| **Type**        | Manual (CLI / env var)             |
| **Status**      | ✅ Active                          |
| **Frequency**   | On demand — no schedule            |
| **Time**        | Whenever FOLDER_ID is provided     |
| **Cron**        | `(none — manual trigger only)`     |

**What It Does:**

- Reads the `FOLDER_ID` environment variable (or CLI argument)
- Generates a unique `RUN_ID` from `FOLDER_ID` + current ISO timestamp
- Executes the full pipeline: fetch → parse → calculate → write sheet → persist to DB
- Outputs the Google Sheet URL upon completion

---

## Trigger Summary

| Trigger ID | Type       | Frequency             | Status |
|------------|------------|-----------------------|--------|
| T1         | User Msg   | Always on             | ✅     |
| T2         | Manual     | On demand             | ✅     |
