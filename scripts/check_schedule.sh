#!/bin/bash

# Phase G - 排程狀態檢查腳本
# 功能：檢查 launchd 排程狀態、日誌、下次執行時間

# 顏色定義
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# 配置
PROJECT_DIR="/Users/ivan/claude-code-lab"

# 定時排程
PLIST_PATH="$HOME/Library/LaunchAgents/com.user.mailtranslation.plist"
LABEL="com.user.mailtranslation"
STDOUT_LOG="$PROJECT_DIR/logs/schedule_stdout.log"
STDERR_LOG="$PROJECT_DIR/logs/schedule_stderr.log"

# 開機補執行排程
PLIST_ONLOGIN_PATH="$HOME/Library/LaunchAgents/com.user.mailtranslation.onlogin.plist"
LABEL_ONLOGIN="com.user.mailtranslation.onlogin"
ONLOGIN_LOG="$PROJECT_DIR/logs/check_and_run.log"

# 執行紀錄檔
EXECUTION_LOG="$PROJECT_DIR/data/last_execution_date.txt"

echo "========================================="
echo "  Phase G - 排程狀態檢查"
echo "========================================="
echo ""

# ==========================================
# 1. 檢查排程載入狀態
# ==========================================
echo -e "${BLUE}【排程載入狀態】${NC}"

# 定時排程
if launchctl list | grep -q "$LABEL"; then
    echo -e "${GREEN}✓ 定時排程已載入${NC} (每天 10:00)"
    SCHEDULE_LOADED=true
else
    echo -e "${RED}✗ 定時排程未載入${NC}"
    SCHEDULE_LOADED=false
fi

# 開機補執行排程
if launchctl list | grep -q "$LABEL_ONLOGIN"; then
    echo -e "${GREEN}✓ 開機補執行排程已載入${NC}"
    ONLOGIN_LOADED=true
else
    echo -e "${RED}✗ 開機補執行排程未載入${NC}"
    ONLOGIN_LOADED=false
fi
echo ""

# ==========================================
# 1.5 檢查今日執行狀態
# ==========================================
echo -e "${BLUE}【今日執行狀態】${NC}"
CURRENT_DATE=$(date +%Y-%m-%d)
if [ -f "$EXECUTION_LOG" ]; then
    LAST_EXECUTION=$(cat "$EXECUTION_LOG" | tr -d '[:space:]')
    if [ "$LAST_EXECUTION" = "$CURRENT_DATE" ]; then
        echo -e "${GREEN}✓ 今天已執行${NC} ($LAST_EXECUTION)"
    else
        echo -e "${YELLOW}⚠ 今天尚未執行${NC}"
        echo "  上次執行: $LAST_EXECUTION"
    fi
else
    echo -e "${YELLOW}⚠ 無執行紀錄${NC}"
fi
echo ""

# ==========================================
# 2. 檢查配置檔
# ==========================================
echo -e "${BLUE}【配置檔狀態】${NC}"

# 定時排程配置
if [ -f "$PLIST_PATH" ]; then
    echo -e "${GREEN}✓ 定時排程配置檔存在${NC}"

    # 讀取執行時間
    HOUR=$(/usr/libexec/PlistBuddy -c "Print :StartCalendarInterval:Hour" "$PLIST_PATH" 2>/dev/null)
    MINUTE=$(/usr/libexec/PlistBuddy -c "Print :StartCalendarInterval:Minute" "$PLIST_PATH" 2>/dev/null)

    if [ -n "$HOUR" ] && [ -n "$MINUTE" ]; then
        echo -e "  執行時間: 每天 ${GREEN}$(printf "%02d:%02d" $HOUR $MINUTE)${NC}"
    fi
else
    echo -e "${RED}✗ 定時排程配置檔不存在${NC}"
fi

# 開機補執行配置
if [ -f "$PLIST_ONLOGIN_PATH" ]; then
    echo -e "${GREEN}✓ 開機補執行配置檔存在${NC}"
    echo "  補執行時間窗口: 10:00 - 18:00"
else
    echo -e "${RED}✗ 開機補執行配置檔不存在${NC}"
fi
echo ""

# ==========================================
# 3. 計算下次執行時間
# ==========================================
if [ "$SCHEDULE_LOADED" = true ] && [ -n "$HOUR" ] && [ -n "$MINUTE" ]; then
    echo -e "${BLUE}【下次執行時間】${NC}"

    # 取得當前時間
    CURRENT_DATE=$(date +"%Y-%m-%d")
    CURRENT_TIME=$(date +"%H:%M")
    CURRENT_TIMESTAMP=$(date +%s)

    # 計算今天的排程時間
    SCHEDULED_TIME=$(printf "%02d:%02d" $HOUR $MINUTE)
    TODAY_SCHEDULED_TIMESTAMP=$(date -j -f "%Y-%m-%d %H:%M" "$CURRENT_DATE $SCHEDULED_TIME" +%s 2>/dev/null)

    if [ $CURRENT_TIMESTAMP -lt $TODAY_SCHEDULED_TIMESTAMP ]; then
        # 今天還沒執行
        NEXT_RUN="$CURRENT_DATE $SCHEDULED_TIME"
        DIFF_SECONDS=$((TODAY_SCHEDULED_TIMESTAMP - CURRENT_TIMESTAMP))
    else
        # 今天已執行，下次是明天
        TOMORROW_DATE=$(date -v+1d +"%Y-%m-%d")
        NEXT_RUN="$TOMORROW_DATE $SCHEDULED_TIME"
        TOMORROW_SCHEDULED_TIMESTAMP=$(date -j -f "%Y-%m-%d %H:%M" "$TOMORROW_DATE $SCHEDULED_TIME" +%s 2>/dev/null)
        DIFF_SECONDS=$((TOMORROW_SCHEDULED_TIMESTAMP - CURRENT_TIMESTAMP))
    fi

    # 計算時間差
    HOURS=$((DIFF_SECONDS / 3600))
    MINUTES=$(((DIFF_SECONDS % 3600) / 60))

    echo -e "  下次執行: ${GREEN}$NEXT_RUN${NC}"
    echo -e "  距離現在: ${YELLOW}${HOURS} 小時 ${MINUTES} 分鐘${NC}"
    echo ""
fi

# ==========================================
# 4. 檢查日誌檔案
# ==========================================
echo -e "${BLUE}【日誌檔案狀態】${NC}"

# 標準輸出日誌
if [ -f "$STDOUT_LOG" ]; then
    STDOUT_SIZE=$(ls -lh "$STDOUT_LOG" | awk '{print $5}')
    STDOUT_MODIFIED=$(stat -f "%Sm" -t "%Y-%m-%d %H:%M:%S" "$STDOUT_LOG")
    echo -e "${GREEN}✓ 標準輸出日誌存在${NC}"
    echo "  路徑: $STDOUT_LOG"
    echo "  大小: $STDOUT_SIZE"
    echo "  最後修改: $STDOUT_MODIFIED"
else
    echo -e "${YELLOW}⚠ 標準輸出日誌不存在${NC}"
    echo "  預期路徑: $STDOUT_LOG"
    echo "  （排程首次執行後會建立）"
fi
echo ""

# 錯誤輸出日誌
if [ -f "$STDERR_LOG" ]; then
    STDERR_SIZE=$(ls -lh "$STDERR_LOG" | awk '{print $5}')
    STDERR_MODIFIED=$(stat -f "%Sm" -t "%Y-%m-%d %H:%M:%S" "$STDERR_LOG")

    # 檢查是否有錯誤內容
    if [ -s "$STDERR_LOG" ]; then
        echo -e "${YELLOW}⚠ 錯誤輸出日誌存在且有內容${NC}"
        echo "  路徑: $STDERR_LOG"
        echo "  大小: $STDERR_SIZE"
        echo "  最後修改: $STDERR_MODIFIED"
        echo -e "  ${YELLOW}建議檢查日誌內容${NC}"
    else
        echo -e "${GREEN}✓ 錯誤輸出日誌存在（無錯誤）${NC}"
        echo "  路徑: $STDERR_LOG"
    fi
else
    echo -e "${YELLOW}⚠ 錯誤輸出日誌不存在${NC}"
    echo "  預期路徑: $STDERR_LOG"
    echo "  （排程首次執行後會建立）"
fi
echo ""

# ==========================================
# 5. 顯示最近日誌內容
# ==========================================
if [ -f "$STDOUT_LOG" ] && [ -s "$STDOUT_LOG" ]; then
    echo -e "${BLUE}【最近執行日誌】（最後 20 行）${NC}"
    echo "─────────────────────────────────────────"
    tail -n 20 "$STDOUT_LOG"
    echo "─────────────────────────────────────────"
    echo ""
fi

# ==========================================
# 6. 故障診斷提示
# ==========================================
if [ "$SCHEDULE_LOADED" = false ] || [ "$ONLOGIN_LOADED" = false ]; then
    echo -e "${YELLOW}【故障診斷】${NC}"
    if [ "$SCHEDULE_LOADED" = false ]; then
        echo "定時排程未載入，可能的原因："
        echo "  1. 尚未安裝排程 → 執行: ./scripts/setup_schedule.sh"
        echo "  2. 排程已被停用 → 執行: launchctl load $PLIST_PATH"
    fi
    if [ "$ONLOGIN_LOADED" = false ]; then
        echo "開機補執行排程未載入，可能的原因："
        echo "  1. 尚未安裝排程 → 執行: ./scripts/setup_schedule.sh"
        echo "  2. 排程已被停用 → 執行: launchctl load $PLIST_ONLOGIN_PATH"
    fi
    echo ""
fi

# ==========================================
# 7. 摘要與快速指令
# ==========================================
echo "========================================="
echo "  摘要"
echo "========================================="
if [ "$SCHEDULE_LOADED" = true ] && [ "$ONLOGIN_LOADED" = true ]; then
    echo -e "${GREEN}✓ 所有排程運作正常${NC}"
elif [ "$SCHEDULE_LOADED" = true ]; then
    echo -e "${YELLOW}⚠ 定時排程正常，開機補執行未運作${NC}"
elif [ "$ONLOGIN_LOADED" = true ]; then
    echo -e "${YELLOW}⚠ 開機補執行正常，定時排程未運作${NC}"
else
    echo -e "${RED}✗ 所有排程未運作${NC}"
fi
echo ""

echo "常用指令："
echo "  • 查看定時排程日誌: tail -f $STDOUT_LOG"
echo "  • 查看開機檢查日誌: tail -f $ONLOGIN_LOG"
echo "  • 手動執行一次: $PROJECT_DIR/scripts/run_phase_d.sh"
echo "  • 停用排程: ./scripts/disable_schedule.sh"
echo "  • 重新安裝排程: ./scripts/setup_schedule.sh"
echo ""
