#!/bin/bash
# Phase C 測試腳本
# 用途：測試防重功能是否正常運作

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
CLIENTS_PATH="$PROJECT_ROOT/config/clients.md"
PROCESSED_IDS_PATH="$PROJECT_ROOT/data/processed_message_ids.txt"

echo "=== Phase C 防重功能測試 ==="
echo ""

# 測試 1：第一次執行
echo "測試 1：第一次執行 filter_client_mail.applescript"
echo "預期：應該處理今天收到的所有客戶郵件"
echo ""

RESULT1=$(osascript "$SCRIPT_DIR/filter_client_mail.applescript" "$CLIENTS_PATH" "$PROCESSED_IDS_PATH")

if [ -z "$RESULT1" ]; then
    echo "結果：沒有找到今天的客戶郵件（或 Mail app 沒有今天的郵件）"
else
    echo "結果："
    echo "$RESULT1"
fi

echo ""
echo "---"
echo ""

# 顯示記錄的 Message-ID
echo "已記錄的 Message-ID 數量："
wc -l < "$PROCESSED_IDS_PATH"
echo ""

# 測試 2：第二次執行（應該跳過已處理的郵件）
echo "測試 2：第二次執行 filter_client_mail.applescript"
echo "預期：應該跳過所有已處理的郵件（輸出為空，或只有新郵件）"
echo ""

RESULT2=$(osascript "$SCRIPT_DIR/filter_client_mail.applescript" "$CLIENTS_PATH" "$PROCESSED_IDS_PATH")

if [ -z "$RESULT2" ]; then
    echo "✓ 結果：沒有輸出（所有郵件已被正確跳過）"
else
    echo "⚠ 警告：仍有輸出（可能有新郵件，或防重功能有問題）"
    echo "$RESULT2"
fi

echo ""
echo "---"
echo ""

# 顯示最終記錄的 Message-ID
echo "最終記錄的 Message-ID 數量："
wc -l < "$PROCESSED_IDS_PATH"
echo ""

echo "=== 測試完成 ==="
echo ""
echo "如何驗證："
echo "1. 第一次執行應該有輸出（如果今天有客戶郵件）"
echo "2. 第二次執行應該沒有輸出（所有郵件已處理）"
echo "3. data/processed_message_ids.txt 應該包含所有已處理郵件的 Message-ID"
echo ""
echo "手動測試回覆郵件："
echo "1. 在 Mail app 中找一封已處理的客戶郵件"
echo "2. 回覆這封郵件（這會產生新的 Message-ID）"
echo "3. 再次執行此測試腳本"
echo "4. 應該看到新的回覆郵件被處理"
