#!/bin/bash

# Phase G - 自動化排程停用腳本
# 功能：卸載並停用 launchd 排程

set -e  # 遇到錯誤立即停止

# 顏色定義
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# 配置
PLIST_DEST="$HOME/Library/LaunchAgents/com.user.mailtranslation.plist"
LABEL="com.user.mailtranslation"

# 開機補執行排程
PLIST_ONLOGIN_DEST="$HOME/Library/LaunchAgents/com.user.mailtranslation.onlogin.plist"
LABEL_ONLOGIN="com.user.mailtranslation.onlogin"

echo "========================================="
echo "  Phase G - 自動化排程停用程式"
echo "========================================="
echo ""

# 標記是否有任何排程需要處理
HAS_SCHEDULE=false

# ==========================================
# 1. 卸載定時排程
# ==========================================
echo "【定時排程】"
if launchctl list | grep -q "$LABEL"; then
    echo "正在卸載定時排程..."
    launchctl unload "$PLIST_DEST" 2>/dev/null || true
    sleep 0.5
    if launchctl list | grep -q "$LABEL"; then
        echo -e "${RED}✗ 定時排程卸載失敗${NC}"
    else
        echo -e "${GREEN}✓ 定時排程已成功卸載${NC}"
        HAS_SCHEDULE=true
    fi
else
    echo -e "${YELLOW}⚠ 定時排程未載入${NC}"
fi

# 檢查並移除配置檔
if [ -f "$PLIST_DEST" ]; then
    rm "$PLIST_DEST"
    echo -e "${GREEN}✓ 定時排程配置檔已移除${NC}"
    HAS_SCHEDULE=true
fi
echo ""

# ==========================================
# 2. 卸載開機補執行排程
# ==========================================
echo "【開機補執行排程】"
if launchctl list | grep -q "$LABEL_ONLOGIN"; then
    echo "正在卸載開機補執行排程..."
    launchctl unload "$PLIST_ONLOGIN_DEST" 2>/dev/null || true
    sleep 0.5
    if launchctl list | grep -q "$LABEL_ONLOGIN"; then
        echo -e "${RED}✗ 開機補執行排程卸載失敗${NC}"
    else
        echo -e "${GREEN}✓ 開機補執行排程已成功卸載${NC}"
        HAS_SCHEDULE=true
    fi
else
    echo -e "${YELLOW}⚠ 開機補執行排程未載入${NC}"
fi

# 檢查並移除配置檔
if [ -f "$PLIST_ONLOGIN_DEST" ]; then
    rm "$PLIST_ONLOGIN_DEST"
    echo -e "${GREEN}✓ 開機補執行配置檔已移除${NC}"
    HAS_SCHEDULE=true
fi
echo ""

# ==========================================
# 3. 結果摘要
# ==========================================
echo "========================================="
echo "  停用完成"
echo "========================================="
echo ""

if [ "$HAS_SCHEDULE" = true ]; then
    echo -e "${GREEN}✓ 所有排程已停用並移除${NC}"
else
    echo -e "${YELLOW}⚠ 無排程需要停用${NC}"
fi

echo ""
echo "若要重新啟用，請執行："
echo "  ./scripts/setup_schedule.sh"
echo ""
