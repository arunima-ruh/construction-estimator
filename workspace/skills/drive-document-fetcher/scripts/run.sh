#!/usr/bin/env bash
# Auto-generated script for drive-document-fetcher
# DO NOT MODIFY — this script is executed verbatim by the OpenClaw agent
set -euo pipefail

SKILL_ID="drive-document-fetcher"
export SKILL_ID
PROJECT_ROOT="${PROJECT_ROOT:-$(cd "$(dirname "$0")/../../.." && pwd)}"
export PROJECT_ROOT

# ── Environment validation ────────────────────────────────────────────────────
: "${RUN_ID:?ERROR: RUN_ID not set}"
: "${PG_CONNECTION_STRING:?ERROR: PG_CONNECTION_STRING not set}"
: "${ORG_ID:?ERROR: ORG_ID not set}"
: "${AGENT_ID:?ERROR: AGENT_ID not set}"
: "${GOOGLE_SERVICE_ACCOUNT_JSON:?ERROR: GOOGLE_SERVICE_ACCOUNT_JSON not set}"

# ── File paths ────────────────────────────────────────────────────────────────
OUTPUT_FILE="/tmp/drive-document-fetcher_${RUN_ID}.json"
export OUTPUT_FILE

# ── Input validation ──────────────────────────────────────────────────────────
# no input required

# ── Main logic ────────────────────────────────────────────────────────────────
# Body pre-authored by the Scripter agent. See .pipeline/skill-logic.json.
# Pattern 2b: Google service account JWT — Drive readonly + Docs readonly
# Requires: GOOGLE_SERVICE_ACCOUNT_JSON (path to SA key file)
#           FOLDER_ID (env var set at runtime)
#           OUTPUT_FILE, RUN_ID, SKILL_ID (set by skill runner)

if [ -z "${FOLDER_ID:-}" ]; then
  echo "ERROR: FOLDER_ID env var is required"
  exit 1
fi

# ── Step 1: Mint access token via service account ──
ACCESS_TOKEN=$(python3 - <<'PYEOF'
import os
from google.oauth2 import service_account
from google.auth.transport.requests import Request

key_path = os.environ["GOOGLE_SERVICE_ACCOUNT_JSON"]
scopes = [
    "https://www.googleapis.com/auth/drive.readonly",
    "https://www.googleapis.com/auth/documents.readonly"
]
creds = service_account.Credentials.from_service_account_file(key_path, scopes=scopes)
creds.refresh(Request())
print(creds.token)
PYEOF
)

if [ -z "$ACCESS_TOKEN" ] || [ "$ACCESS_TOKEN" = "null" ]; then
  echo "ERROR: Failed to mint service account token — check GOOGLE_SERVICE_ACCOUNT_JSON"
  exit 1
fi
echo "INFO: Access token minted"

# ── Step 2: List PDF + Google Docs files in the folder ──
HTTP_STATUS=$(curl -sS \
  -o "/tmp/${SKILL_ID}_filelist_${RUN_ID}.json" \
  -w "%{http_code}" \
  -X GET \
  "https://www.googleapis.com/drive/v3/files?q='${FOLDER_ID}'+in+parents&fields=files(id,name,mimeType)&pageSize=100" \
  -H "Authorization: Bearer ${ACCESS_TOKEN}")

if [ "$HTTP_STATUS" != "200" ]; then
  echo "ERROR: Drive files.list returned HTTP $HTTP_STATUS"
  cat "/tmp/${SKILL_ID}_filelist_${RUN_ID}.json"
  exit 1
fi

FILE_COUNT=$(jq '.files | length' "/tmp/${SKILL_ID}_filelist_${RUN_ID}.json")
echo "INFO: Found $FILE_COUNT matching files in folder ${FOLDER_ID}"

if [ "$FILE_COUNT" = "0" ]; then
  echo '[]' > "$OUTPUT_FILE"
  echo "INFO: No PDF or Google Docs files found — writing empty output"
  exit 0
fi

# ── Step 3: Download each file (PDF bytes + Google Docs API text) ──
export ACCESS_TOKEN
python3 - <<'PYEOF'
import json, os, urllib.request

run_id    = os.environ["RUN_ID"]
skill_id  = os.environ.get("SKILL_ID", "drive-document-fetcher")
token     = os.environ["ACCESS_TOKEN"].strip()
out_file  = os.environ["OUTPUT_FILE"]

filelist_path = f"/tmp/{skill_id}_filelist_{run_id}.json"
with open(filelist_path) as f:
    data = json.load(f)

files   = data.get("files", [])
results = []

for file_obj in files:
    file_id   = file_obj["id"]
    file_name = file_obj["name"]
    mime_type = file_obj["mimeType"]
    local_path = f"/tmp/{skill_id}_{run_id}_{file_id[:8]}"
    raw_text   = ""
    headers    = {"Authorization": f"Bearer {token}"}

    if mime_type == "application/pdf":
        local_path += ".pdf"
        url = f"https://www.googleapis.com/drive/v3/files/{file_id}?alt=media"
        req = urllib.request.Request(url, headers=headers)
        try:
            with urllib.request.urlopen(req) as resp:
                with open(local_path, "wb") as out:
                    out.write(resp.read())
            print(f"INFO: Downloaded PDF: {file_name} -> {local_path}")
        except Exception as e:
            print(f"WARNING: Failed to download PDF {file_name}: {e}")
            local_path = ""

    elif mime_type == "application/vnd.google-apps.document":
        local_path += ".gdoc.json"
        url = f"https://docs.googleapis.com/v1/documents/{file_id}"
        req = urllib.request.Request(url, headers=headers)
        try:
            with urllib.request.urlopen(req) as resp:
                doc_json = json.loads(resp.read().decode())
            with open(local_path, "w") as out:
                json.dump(doc_json, out)
            # Extract plain text from document body paragraphs
            paragraphs = []
            for elem in doc_json.get("body", {}).get("content", []):
                para = elem.get("paragraph")
                if para:
                    text_parts = []
                    for pe in para.get("elements", []):
                        tr = pe.get("textRun")
                        if tr:
                            text_parts.append(tr.get("content", ""))
                    paragraphs.append("".join(text_parts))
            raw_text = "\n".join(paragraphs)
            print(f"INFO: Fetched Google Doc: {file_name} ({len(paragraphs)} paragraphs)")
        except Exception as e:
            print(f"WARNING: Failed to fetch Google Doc {file_name}: {e}")
            local_path = ""

    results.append({
        "file_name":  file_name,
        "mime_type":  mime_type,
        "local_path": local_path,
        "raw_text":   raw_text
    })

with open(out_file, "w") as f:
    json.dump(results, f, indent=2)

print(f"INFO: drive-document-fetcher complete — {len(results)} files written to {out_file}")
PYEOF

RECORD_COUNT=$(jq 'length' "$OUTPUT_FILE")
echo "INFO: ${RECORD_COUNT} files ready for document-parser"


# ── Output validation ─────────────────────────────────────────────────────────
[ -s "${OUTPUT_FILE}" ] || { echo "ERROR: output empty: ${OUTPUT_FILE}" >&2; exit 1; }

echo "OK: drive-document-fetcher complete"
