#!/bin/bash

# Phase G - 自動化排程安裝腳本
# 功能：安裝 launchd 排程，讓系統每天早上 10:00 自動執行郵件翻譯

set -e  # 遇到錯誤立即停止

# 顏色定義
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# 專案路徑
PROJECT_DIR="/Users/ivan/claude-code-lab"
PLIST_SOURCE="$PROJECT_DIR/config/com.user.mailtranslation.plist"
PLIST_DEST="$HOME/Library/LaunchAgents/com.user.mailtranslation.plist"
LABEL="com.user.mailtranslation"

echo "========================================="
echo "  Phase G - 自動化排程安裝程式"
echo "========================================="
echo ""

# 步驟 1: 檢查必要檔案
echo "步驟 1/5: 檢查必要檔案..."
if [ ! -f "$PLIST_SOURCE" ]; then
    echo -e "${RED}✗ 錯誤：找不到 plist 配置檔${NC}"
    echo "  路徑: $PLIST_SOURCE"
    exit 1
fi

if [ ! -f "$PROJECT_DIR/scripts/run_phase_d.sh" ]; then
    echo -e "${RED}✗ 錯誤：找不到執行腳本${NC}"
    echo "  路徑: $PROJECT_DIR/scripts/run_phase_d.sh"
    exit 1
fi
echo -e "${GREEN}✓ 所有必要檔案存在${NC}"
echo ""

# 步驟 2: 確保 LaunchAgents 目錄存在
echo "步驟 2/5: 準備目標目錄..."
mkdir -p "$HOME/Library/LaunchAgents"
echo -e "${GREEN}✓ LaunchAgents 目錄已就緒${NC}"
echo ""

# 步驟 3: 如果已存在排程，先卸載
echo "步驟 3/5: 檢查現有排程..."
if launchctl list | grep -q "$LABEL"; then
    echo -e "${YELLOW}發現現有排程，正在卸載...${NC}"
    launchctl unload "$PLIST_DEST" 2>/dev/null || true
    echo -e "${GREEN}✓ 已卸載舊排程${NC}"
else
    echo -e "${GREEN}✓ 無現有排程${NC}"
fi
echo ""

# 步驟 4: 複製 plist 並設定權限
echo "步驟 4/5: 安裝排程配置..."
cp "$PLIST_SOURCE" "$PLIST_DEST"
chmod 644 "$PLIST_DEST"
echo -e "${GREEN}✓ 配置檔已複製到: $PLIST_DEST${NC}"
echo ""

# 步驟 5: 載入排程
echo "步驟 5/5: 啟用排程..."
launchctl load "$PLIST_DEST"

# 驗證載入成功
sleep 1
if launchctl list | grep -q "$LABEL"; then
    echo -e "${GREEN}✓ 排程已成功載入！${NC}"
else
    echo -e "${RED}✗ 排程載入失敗${NC}"
    exit 1
fi
echo ""

# 顯示排程資訊
echo "========================================="
echo "  安裝完成"
echo "========================================="
echo ""
echo "排程資訊："
echo "  • 標籤：$LABEL"
echo "  • 執行時間：每天早上 10:00"
echo "  • 執行腳本：$PROJECT_DIR/scripts/run_phase_d.sh"
echo "  • 標準輸出日誌：$PROJECT_DIR/logs/schedule_stdout.log"
echo "  • 錯誤輸出日誌：$PROJECT_DIR/logs/schedule_stderr.log"
echo ""
echo "管理指令："
echo "  • 檢查狀態：./scripts/check_schedule.sh"
echo "  • 停用排程：./scripts/disable_schedule.sh"
echo "  • 查看日誌：tail -f logs/schedule_stdout.log"
echo ""
echo -e "${GREEN}系統將在每天早上 10:00 自動執行郵件翻譯。${NC}"
echo ""
