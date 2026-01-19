#!/bin/bash

# 開機檢查腳本
# 功能：檢查今天是否已執行過郵件翻譯，若未執行且在時間窗口內則立即執行
# 觸發時機：電腦開機/登入時自動執行

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"

EXECUTION_LOG_PATH="$PROJECT_ROOT/data/last_execution_date.txt"
LOG_FILE="$PROJECT_ROOT/logs/check_and_run.log"

# 確保 logs 目錄存在
mkdir -p "$PROJECT_ROOT/logs"

# 記錄函數
log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" >> "$LOG_FILE"
}

log "========== 開機檢查啟動 =========="

# 取得當前時間資訊
CURRENT_DATE=$(date +%Y-%m-%d)
CURRENT_HOUR=$(date +%H)
CURRENT_HOUR_INT=$((10#$CURRENT_HOUR))  # 轉換為十進制整數

log "當前日期: $CURRENT_DATE"
log "當前時間: $(date +%H:%M)"

# 檢查時間窗口：10:00 - 18:00
if [ $CURRENT_HOUR_INT -lt 10 ]; then
    log "目前時間早於 10:00，不需要補執行（等待正常排程）"
    log "========== 檢查結束 =========="
    exit 0
fi

if [ $CURRENT_HOUR_INT -ge 18 ]; then
    log "目前時間晚於 18:00，不進行補執行"
    log "========== 檢查結束 =========="
    exit 0
fi

log "目前在補執行時間窗口內 (10:00-18:00)"

# 檢查執行紀錄檔
if [ -f "$EXECUTION_LOG_PATH" ]; then
    LAST_EXECUTION_DATE=$(cat "$EXECUTION_LOG_PATH" | tr -d '[:space:]')
    log "上次執行日期: $LAST_EXECUTION_DATE"

    if [ "$LAST_EXECUTION_DATE" = "$CURRENT_DATE" ]; then
        log "今天已經執行過，跳過"
        log "========== 檢查結束 =========="
        exit 0
    else
        log "今天尚未執行"
    fi
else
    log "執行紀錄檔不存在，視為今天尚未執行"
fi

# 執行翻譯流程
log "開始補執行郵件翻譯流程..."
log "執行腳本: $SCRIPT_DIR/run_phase_d.sh"

"$SCRIPT_DIR/run_phase_d.sh" >> "$LOG_FILE" 2>&1
EXIT_CODE=$?

if [ $EXIT_CODE -eq 0 ]; then
    log "補執行完成 (成功)"
else
    log "補執行完成 (失敗，exit code: $EXIT_CODE)"
fi

log "========== 檢查結束 =========="
exit $EXIT_CODE
