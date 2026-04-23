# Step 5 of 5 — Access

## User Access

| Field              | Value                          |
|--------------------|--------------------------------|
| **Access Type**    | Role-based — configured at deployment |

### Authorized Teams

| Team               | Access Level | Members (approx) |
|--------------------|-------------|-------------------|
| Construction Estimators | Full access (run pipeline, view reports) | 5–20 |
| Project Managers   | Read access (view reports, query results) | 5–15 |
| DevOps / Admin     | Full access (configure env vars, deploy) | 2–5 |

### Restricted From

| Team / Role          | Reason                          |
|----------------------|---------------------------------|
| External contractors | No access to internal Drive folders or DB results |
| Unauthenticated users | Agent requires GOOGLE_SERVICE_ACCOUNT_JSON — no public access |

---

## HiTL Approvers

| Skill                | Action                         | Approver             | Fallback Approver    |
|----------------------|--------------------------------|----------------------|----------------------|
| None                 | All skills are fully automated | N/A                  | N/A                  |

### Approval Thresholds

This agent has no HiTL approval gates. All computation is deterministic and safe (read + create, no destructive operations).

### Approval SLA

| Priority   | Max Response Time     |
|------------|-----------------------|
| Normal     | N/A — no HiTL         |
| High       | N/A — no HiTL         |
| Critical   | N/A — no HiTL         |

---

## Model Configuration

| Field                | Value                          |
|----------------------|--------------------------------|
| **Primary Model**    | claude-sonnet-4.6 (via OpenRouter) |
| **Fallback Model**   | claude-3-5-haiku               |
| **Reason**           | This agent is primarily a data pipeline (bash + Python scripts). The model is used only for conversational queries against stored results. Sonnet 4.6 provides sufficient accuracy at reasonable cost. |

### Model Routing (if Auto mode were selected)

| Task Type                        | Recommended Model  |
|----------------------------------|--------------------|
| Conversational queries / reporting | claude-sonnet-4.6 |
| Simple data lookups               | claude-3-5-haiku   |

---

## Token Budget

| Field                  | Value                  |
|------------------------|------------------------|
| **Monthly Budget**     | 500,000 tokens         |
| **Alert Threshold**    | 80% (400,000 tokens)   |
| **Auto-Pause on Limit**| Yes                    |

---

## Security & Permissions

| Permission                         | Allowed    |
|------------------------------------|------------|
| Read files from Google Drive       | ✅         |
| Create new Google Sheets in Drive  | ✅         |
| Modify or delete existing Drive files | ❌      |
| Write to PostgreSQL (upsert only)  | ✅         |
| Drop or alter database tables      | ❌         |
| Access other agent schemas in DB   | ❌         |
| Push to GitHub main branch directly | ❌        |
| Read or log service account credentials | ❌     |
