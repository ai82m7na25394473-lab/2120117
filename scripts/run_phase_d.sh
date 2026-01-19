#!/bin/bash
# Phase D: Complete translation workflow
# Runs Phase C (client filtering) + Phase D (translation)

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"

CLIENTS_PATH="$PROJECT_ROOT/config/clients.md"
PROCESSED_IDS_PATH="$PROJECT_ROOT/data/processed_message_ids.txt"
EXECUTION_LOG_PATH="$PROJECT_ROOT/data/last_execution_date.txt"

echo "=== Phase D: Email Translation Workflow ==="
echo ""

# Step 1: Run Phase C (client filtering + deduplication)
echo "Step 1: Running Phase C (client filtering)..."
PHASE_C_OUTPUT=$(osascript "$SCRIPT_DIR/filter_client_mail.applescript" "$CLIENTS_PATH" "$PROCESSED_IDS_PATH")

if [ -z "$PHASE_C_OUTPUT" ]; then
    echo "✓ No new client emails found today."
    echo ""
    echo "=== Workflow completed (no emails to process) ==="
    # 記錄今天已執行
    echo "$(date +%Y-%m-%d)" > "$EXECUTION_LOG_PATH"
    exit 0
fi

echo "✓ Phase C completed. Found client emails."
echo ""

# Step 2: Run Phase D (translation)
echo "Step 2: Running Phase D (translation)..."
python3 "$SCRIPT_DIR/translate.py" "$PHASE_C_OUTPUT"

# Check exit code
if [ $? -eq 0 ]; then
    echo ""
    echo "=== Workflow completed successfully ==="
    # 記錄今天已執行
    echo "$(date +%Y-%m-%d)" > "$EXECUTION_LOG_PATH"
else
    echo ""
    echo "=== Workflow failed. Check error logs. ==="
    exit 1
fi
