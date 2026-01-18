#!/bin/bash
# Phase D Testing Script
# Tests the complete translation workflow

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"

echo "=== Phase D Translation System Test ==="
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
python3 -c "import google.generativeai" 2>/dev/null
if [ $? -ne 0 ]; then
    echo "✗ google-generativeai not installed"
    echo "  Run: pip3 install -r requirements.txt"
    exit 1
fi
echo "✓ google-generativeai installed"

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
echo "Checking API key configuration..."
if [ ! -f "$PROJECT_ROOT/config/api_keys.txt" ]; then
    echo "✗ config/api_keys.txt not found"
    echo "  Run: cp config/api_keys.txt.template config/api_keys.txt"
    echo "  Then edit the file to add your Gemini API key"
    exit 1
fi

if grep -q "your_gemini_api_key_here" "$PROJECT_ROOT/config/api_keys.txt"; then
    echo "✗ API key not configured (still has placeholder value)"
    echo "  Edit config/api_keys.txt and add your real Gemini API key"
    exit 1
fi
echo "✓ API key configured"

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
    FILE_COUNT=$(find "$TRANSLATION_DIR" -name "*.txt" -type f | wc -l | tr -d ' ')
    if [ "$FILE_COUNT" -gt 0 ]; then
        echo "✓ Translation files created: $FILE_COUNT file(s)"
        echo ""
        echo "Translation files:"
        find "$TRANSLATION_DIR" -name "*.txt" -type f | while read file; do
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
    ATTACH_COUNT=$(find "$ATTACHMENT_DIR" -type f | wc -l | tr -d ' ')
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
    else
        echo "✓ No errors logged"
    fi
fi

echo ""
echo "=== Test Complete ==="
echo ""
echo "Next steps:"
echo "1. Check translation files in: output/translations/$TODAY/"
echo "2. Verify translation quality"
echo "3. Check attachments in: output/attachments/$TODAY/"
echo "4. Review any errors in: logs/translation_errors.log"
