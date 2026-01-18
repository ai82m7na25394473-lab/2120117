#!/bin/bash
# Phase E Testing Script
# Tests the complete workflow including email delivery

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"

echo "=== Phase E Email Delivery System Test ==="
echo ""

# Check prerequisites
echo "Checking prerequisites..."

# Check Python 3
if ! command -v python3 &> /dev/null; then
    echo "✗ Python 3 not found. Please install Python 3.8+"
    exit 1
fi
echo "✓ Python 3: $(python3 --version)"

# Check required Python packages
echo ""
echo "Checking Python packages..."
python3 -c "from google import genai" 2>/dev/null
if [ $? -ne 0 ]; then
    echo "✗ google-genai not installed"
    echo "  Run: pip3 install -r requirements.txt"
    exit 1
fi
echo "✓ google-genai installed"

python3 -c "from bs4 import BeautifulSoup" 2>/dev/null
if [ $? -ne 0 ]; then
    echo "✗ beautifulsoup4 not installed"
    echo "  Run: pip3 install -r requirements.txt"
    exit 1
fi
echo "✓ beautifulsoup4 installed"

python3 -c "import html2text" 2>/dev/null
if [ $? -ne 0 ]; then
    echo "✗ html2text not installed"
    echo "  Run: pip3 install -r requirements.txt"
    exit 1
fi
echo "✓ html2text installed"

# Check API key configuration
echo ""
echo "Checking configuration..."
if [ ! -f "$PROJECT_ROOT/config/api_keys.txt" ]; then
    echo "✗ config/api_keys.txt not found"
    echo "  Run: cp config/api_keys.txt.template config/api_keys.txt"
    echo "  Then edit the file to add your configuration"
    exit 1
fi

if grep -q "your_gemini_api_key_here" "$PROJECT_ROOT/config/api_keys.txt"; then
    echo "✗ API key not configured (still has placeholder value)"
    echo "  Edit config/api_keys.txt and add your real Gemini API key"
    exit 1
fi

if grep -q "your_email@example.com" "$PROJECT_ROOT/config/api_keys.txt"; then
    echo "✗ Recipient email not configured (still has placeholder value)"
    echo "  Edit config/api_keys.txt and add your recipient email"
    exit 1
fi
echo "✓ Configuration complete"

# Check Mail.app is available
echo ""
echo "Checking Mail.app availability..."
if ! osascript -e 'tell application "Mail" to name' &> /dev/null; then
    echo "⚠ Mail.app is not running or not accessible"
    echo "  Note: Email sending requires Mail.app to be configured"
    echo "  You can continue the test, but email sending may fail"
else
    echo "✓ Mail.app is accessible"
fi

# Check send_email.applescript exists
echo ""
echo "Checking email script..."
if [ ! -f "$SCRIPT_DIR/send_email.applescript" ]; then
    echo "✗ send_email.applescript not found"
    exit 1
fi
echo "✓ send_email.applescript exists"

# Check directory structure
echo ""
echo "Checking directory structure..."
for dir in output/translations output/attachments logs data; do
    if [ ! -d "$PROJECT_ROOT/$dir" ]; then
        echo "✗ Missing directory: $dir"
        exit 1
    fi
done
echo "✓ All directories exist"

echo ""
echo "=== All prerequisites met ==="
echo ""

# Clear previous test data
echo "Clearing previous test data..."
rm -f "$PROJECT_ROOT/data/processed_message_ids.txt"
touch "$PROJECT_ROOT/data/processed_message_ids.txt"
echo "✓ Test data cleared"
echo ""

# Show what will happen
echo "=== Test Workflow ==="
echo "This test will:"
echo "1. Run Phase C: Filter client emails"
echo "2. Run Phase D: Translate emails"
echo "3. Run Phase E: Send email notifications"
echo "   - Individual emails for each translation"
echo "   - Summary email with statistics"
echo ""
read -p "Press Enter to continue, or Ctrl+C to cancel..."
echo ""

# Run full workflow
echo "=== Running Full Workflow Test ==="
echo ""

"$SCRIPT_DIR/run_phase_d.sh"

# Check results
echo ""
echo "=== Test Results ==="
echo ""

# Check if translation files were created
TODAY=$(date +%Y-%m-%d)
TRANSLATION_DIR="$PROJECT_ROOT/output/translations/$TODAY"

if [ -d "$TRANSLATION_DIR" ]; then
    TXT_COUNT=$(find "$TRANSLATION_DIR" -name "*.txt" -type f 2>/dev/null | wc -l | tr -d ' ')
    CSV_COUNT=$(find "$TRANSLATION_DIR" -name "*.csv" -type f 2>/dev/null | wc -l | tr -d ' ')
    TOTAL_COUNT=$((TXT_COUNT + CSV_COUNT))

    if [ "$TOTAL_COUNT" -gt 0 ]; then
        echo "✓ Translation files created: $TOTAL_COUNT file(s)"
        if [ "$TXT_COUNT" -gt 0 ]; then
            echo "  - Text files: $TXT_COUNT"
        fi
        if [ "$CSV_COUNT" -gt 0 ]; then
            echo "  - CSV files: $CSV_COUNT"
        fi
        echo ""
        echo "Translation files:"
        find "$TRANSLATION_DIR" -type f \( -name "*.txt" -o -name "*.csv" \) | while read file; do
            echo "  - $(basename "$file")"
        done
    else
        echo "⚠ No translation files found (may be no client emails today)"
    fi
else
    echo "⚠ No translation directory created (may be no client emails today)"
fi

# Check if attachments were saved
echo ""
ATTACHMENT_DIR="$PROJECT_ROOT/output/attachments/$TODAY"
if [ -d "$ATTACHMENT_DIR" ]; then
    ATTACH_COUNT=$(find "$ATTACHMENT_DIR" -type f 2>/dev/null | wc -l | tr -d ' ')
    if [ "$ATTACH_COUNT" -gt 0 ]; then
        echo "✓ Attachments saved: $ATTACH_COUNT file(s)"
    fi
fi

# Check error log
echo ""
if [ -f "$PROJECT_ROOT/logs/translation_errors.log" ]; then
    if [ -s "$PROJECT_ROOT/logs/translation_errors.log" ]; then
        echo "⚠ Error log has content (some translations may have failed)"
        echo "  Check: logs/translation_errors.log"
        echo ""
        echo "Recent errors:"
        tail -n 5 "$PROJECT_ROOT/logs/translation_errors.log" | while IFS= read -r line; do
            echo "  $line"
        done
    else
        echo "✓ No errors logged"
    fi
fi

# Email delivery verification
echo ""
echo "=== Email Delivery Verification ==="
echo ""
echo "Phase E sends emails via Mail.app to the configured recipient."
echo ""
echo "To verify email delivery:"
echo "1. Check your Mail.app Sent folder"
echo "2. Look for emails with subjects:"
echo "   - 【郵件翻譯】... (individual translation notifications)"
echo "   - 【每日郵件處理摘要】... (summary email)"
echo ""
echo "Expected emails:"
if [ "$TOTAL_COUNT" -gt 0 ]; then
    echo "  - $TOTAL_COUNT individual notification(s)"
    echo "  - 1 summary email"
else
    echo "  - None (no client emails to process)"
fi

echo ""
echo "=== Test Complete ==="
echo ""
echo "Next steps:"
echo "1. Check translation files in: output/translations/$TODAY/"
echo "2. Verify translation quality"
echo "3. Check attachments in: output/attachments/$TODAY/"
echo "4. Review error log (if any): logs/translation_errors.log"
echo "5. Check Mail.app Sent folder for notification emails"
echo ""
echo "Recipient email (configured in config/api_keys.txt):"
grep "RECIPIENT_EMAIL=" "$PROJECT_ROOT/config/api_keys.txt" | sed 's/RECIPIENT_EMAIL=/  → /'
echo ""
