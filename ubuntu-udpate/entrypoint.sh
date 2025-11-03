#!/usr/bin/env bash
set -e

APP_DIR=/app
cd $APP_DIR

# Build .env dynamically
touch .env
grep -v -E '^(ACCOUNT_IDS=|EKS_ROLE_NAME=|AWS_REGIONS=|APP_VISIBILITY=|AWS_TARGET_ACCOUNTS_ROLES=)' .env > .env.tmp || true
mv .env.tmp .env || true

echo "ACCOUNT_IDS=${ACCOUNT_IDS:-}" >> .env
echo "EKS_ROLE_NAME=${EKS_ROLE_NAME:-EKS-Dashboard-Access-Role}" >> .env
echo "AWS_REGIONS=${AWS_REGIONS:-us-east-1}" >> .env
echo "APP_VISIBILITY=${APP_VISIBILITY:-Public}" >> .env

python3 - <<'PY'
import os
acct = os.environ.get("ACCOUNT_IDS", "")
role = os.environ.get("EKS_ROLE_NAME", "EKS-Dashboard-Access-Role")
ids = [x.strip() for x in acct.split(",") if x.strip()]
arns = [f"arn:aws:iam::{a}:role/{role}" for a in ids]
with open(".env", "a") as f:
    f.write(f"AWS_TARGET_ACCOUNTS_ROLES={','.join(arns)}\n")
PY

# Start FastAPI app
exec uvicorn app:app --host 0.0.0.0 --port ${PORT:-8000}
