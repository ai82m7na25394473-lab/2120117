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

# 定時排程（每天 10:00）
PLIST_SOURCE="$PROJECT_DIR/config/com.user.mailtranslation.plist"
PLIST_DEST="$HOME/Library/LaunchAgents/com.user.mailtranslation.plist"
LABEL="com.user.mailtranslation"

# 開機補執行排程
PLIST_ONLOGIN_SOURCE="$PROJECT_DIR/config/com.user.mailtranslation.onlogin.plist"
PLIST_ONLOGIN_DEST="$HOME/Library/LaunchAgents/com.user.mailtranslation.onlogin.plist"
LABEL_ONLOGIN="com.user.mailtranslation.onlogin"

echo "========================================="
echo "  Phase G - 自動化排程安裝程式"
echo "========================================="
echo ""

# 步驟 1: 檢查必要檔案
echo "步驟 1/6: 檢查必要檔案..."
if [ ! -f "$PLIST_SOURCE" ]; then
    echo -e "${RED}✗ 錯誤：找不到定時排程 plist 配置檔${NC}"
    echo "  路徑: $PLIST_SOURCE"
    exit 1
fi

if [ ! -f "$PLIST_ONLOGIN_SOURCE" ]; then
    echo -e "${RED}✗ 錯誤：找不到開機補執行 plist 配置檔${NC}"
    echo "  路徑: $PLIST_ONLOGIN_SOURCE"
    exit 1
fi

if [ ! -f "$PROJECT_DIR/scripts/run_phase_d.sh" ]; then
    echo -e "${RED}✗ 錯誤：找不到執行腳本${NC}"
    echo "  路徑: $PROJECT_DIR/scripts/run_phase_d.sh"
    exit 1
fi

if [ ! -f "$PROJECT_DIR/scripts/check_and_run.sh" ]; then
    echo -e "${RED}✗ 錯誤：找不到開機檢查腳本${NC}"
    echo "  路徑: $PROJECT_DIR/scripts/check_and_run.sh"
    exit 1
fi
echo -e "${GREEN}✓ 所有必要檔案存在${NC}"
echo ""

# 步驟 2: 確保 LaunchAgents 目錄存在
echo "步驟 2/6: 準備目標目錄..."
mkdir -p "$HOME/Library/LaunchAgents"
echo -e "${GREEN}✓ LaunchAgents 目錄已就緒${NC}"
echo ""

# 步驟 3: 如果已存在排程，先卸載
echo "步驟 3/6: 檢查現有排程..."
if launchctl list | grep -q "$LABEL"; then
    echo -e "${YELLOW}發現現有定時排程，正在卸載...${NC}"
    launchctl unload "$PLIST_DEST" 2>/dev/null || true
    echo -e "${GREEN}✓ 已卸載舊定時排程${NC}"
else
    echo -e "${GREEN}✓ 無現有定時排程${NC}"
fi

if launchctl list | grep -q "$LABEL_ONLOGIN"; then
    echo -e "${YELLOW}發現現有開機排程，正在卸載...${NC}"
    launchctl unload "$PLIST_ONLOGIN_DEST" 2>/dev/null || true
    echo -e "${GREEN}✓ 已卸載舊開機排程${NC}"
else
    echo -e "${GREEN}✓ 無現有開機排程${NC}"
fi
echo ""

# 步驟 4: 複製 plist 並設定權限
echo "步驟 4/6: 安裝定時排程配置..."
cp "$PLIST_SOURCE" "$PLIST_DEST"
chmod 644 "$PLIST_DEST"
echo -e "${GREEN}✓ 定時排程配置檔已複製${NC}"
echo ""

# 步驟 5: 複製開機排程 plist 並設定權限
echo "步驟 5/6: 安裝開機補執行排程配置..."
cp "$PLIST_ONLOGIN_SOURCE" "$PLIST_ONLOGIN_DEST"
chmod 644 "$PLIST_ONLOGIN_DEST"
echo -e "${GREEN}✓ 開機排程配置檔已複製${NC}"
echo ""

# 步驟 6: 載入排程
echo "步驟 6/6: 啟用排程..."
launchctl load "$PLIST_DEST"
launchctl load "$PLIST_ONLOGIN_DEST"

# 驗證載入成功
sleep 1
LOAD_SUCCESS=true

if launchctl list | grep -q "$LABEL"; then
    echo -e "${GREEN}✓ 定時排程已成功載入！${NC}"
else
    echo -e "${RED}✗ 定時排程載入失敗${NC}"
    LOAD_SUCCESS=false
fi

if launchctl list | grep -q "$LABEL_ONLOGIN"; then
    echo -e "${GREEN}✓ 開機補執行排程已成功載入！${NC}"
else
    echo -e "${RED}✗ 開機補執行排程載入失敗${NC}"
    LOAD_SUCCESS=false
fi

if [ "$LOAD_SUCCESS" = false ]; then
    exit 1
fi
echo ""

# 顯示排程資訊
echo "========================================="
echo "  安裝完成"
echo "========================================="
echo ""
echo "【定時排程】"
echo "  • 標籤：$LABEL"
echo "  • 執行時間：每天早上 10:00"
echo "  • 執行腳本：$PROJECT_DIR/scripts/run_phase_d.sh"
echo "  • 日誌：$PROJECT_DIR/logs/schedule_stdout.log"
echo ""
echo "【開機補執行排程】"
echo "  • 標籤：$LABEL_ONLOGIN"
echo "  • 執行時機：電腦開機/登入時"
echo "  • 補執行時間窗口：10:00 - 18:00"
echo "  • 執行腳本：$PROJECT_DIR/scripts/check_and_run.sh"
echo "  • 日誌：$PROJECT_DIR/logs/check_and_run.log"
echo ""
echo "管理指令："
echo "  • 檢查狀態：./scripts/check_schedule.sh"
echo "  • 停用排程：./scripts/disable_schedule.sh"
echo "  • 查看定時日誌：tail -f logs/schedule_stdout.log"
echo "  • 查看開機日誌：tail -f logs/check_and_run.log"
echo ""
echo -e "${GREEN}系統將在每天早上 10:00 自動執行郵件翻譯。${NC}"
echo -e "${GREEN}若錯過 10:00，開機時會在 10:00-18:00 之間自動補執行。${NC}"
echo ""
