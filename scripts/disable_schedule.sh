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

echo "========================================="
echo "  Phase G - 自動化排程停用程式"
echo "========================================="
echo ""

# 檢查排程是否存在
if ! launchctl list | grep -q "$LABEL"; then
    echo -e "${YELLOW}⚠ 排程未載入或已停用${NC}"

    # 檢查 plist 檔案是否存在
    if [ -f "$PLIST_DEST" ]; then
        echo -e "${YELLOW}發現配置檔，正在移除...${NC}"
        rm "$PLIST_DEST"
        echo -e "${GREEN}✓ 配置檔已移除${NC}"
    else
        echo -e "${GREEN}✓ 無需停用（排程不存在）${NC}"
    fi
    echo ""
    exit 0
fi

# 卸載排程
echo "正在卸載排程..."
launchctl unload "$PLIST_DEST" 2>/dev/null || true

# 驗證卸載成功
sleep 1
if launchctl list | grep -q "$LABEL"; then
    echo -e "${RED}✗ 排程卸載失敗${NC}"
    exit 1
else
    echo -e "${GREEN}✓ 排程已成功卸載${NC}"
fi

# 詢問是否刪除配置檔
echo ""
echo -e "${YELLOW}是否要刪除配置檔？${NC}"
echo "  配置檔位置: $PLIST_DEST"
echo ""
read -p "刪除配置檔？ (y/n): " -n 1 -r
echo ""

if [[ $REPLY =~ ^[Yy]$ ]]; then
    rm "$PLIST_DEST"
    echo -e "${GREEN}✓ 配置檔已刪除${NC}"
else
    echo -e "${YELLOW}✓ 配置檔已保留（可使用 setup_schedule.sh 重新啟用）${NC}"
fi

echo ""
echo "========================================="
echo "  停用完成"
echo "========================================="
echo ""
echo "排程已停用。若要重新啟用，請執行："
echo "  ./scripts/setup_schedule.sh"
echo ""
