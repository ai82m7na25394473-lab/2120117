# Phase C — 防重處理（Deduplication）

## 已完成內容

### 1. 檔案結構
```
data/
  └── processed_message_ids.txt   # 記錄已處理郵件的 Message-ID
```

### 2. 核心機制

**識別方式：Message-ID**
- 每封郵件都有唯一的 Message-ID（RFC 5322 標準）
- 回覆郵件會產生新的 Message-ID，因此不會被誤判為重複

**防重邏輯：**
1. 從 Mail app 讀取郵件的 `message id` 屬性
2. 檢查此 ID 是否已存在於 `data/processed_message_ids.txt`
3. 若已存在 → 跳過此郵件
4. 若不存在 → 處理郵件並將 ID 寫入檔案

**備用方案：**
- 若 Message-ID 讀取失敗（極罕見），使用 `hash(subject + sender + date)` 作為識別

### 3. 修改的檔案

#### `scripts/filter_client_mail.applescript`
**主要變更：**
- 新增第二個參數：`processedIdsPath`（已處理 ID 檔案路徑）
- 在處理客戶郵件前，檢查 Message-ID 是否已處理
- 處理後將 Message-ID 寫入檔案
- 在輸出中包含 `Message-ID:` 欄位（供後續 Phase 使用）

**新的呼叫方式：**
```bash
osascript filter_client_mail.applescript \
  "/path/to/config/clients.md" \
  "/path/to/data/processed_message_ids.txt"
```

**輸出格式（含 Message-ID）：**
```
[DEFAULT_TRANSLATION]
Message-ID: <abc123@client.com>
Subject: Shipping Update
From: aloha@samnsue.com
----
```

### 4. 測試腳本

**測試檔案：** `scripts/test_phase_c.sh`

**測試內容：**
1. 第一次執行 → 處理所有今天的客戶郵件
2. 第二次執行 → 跳過所有已處理郵件（無輸出）
3. 驗證 `processed_message_ids.txt` 記錄是否正確

**執行測試：**
```bash
./scripts/test_phase_c.sh
```

## 支援的情境

### ✓ 情境 1：防止重複處理
- 客戶寄來新信 → 第一次執行處理 → 第二次執行跳過 ✓

### ✓ 情境 2：處理回覆郵件
- 客戶回覆已處理的信 → 產生新的 Message-ID → 正常處理 ✓

### ✓ 情境 3：同一客戶同一天多封信
- 每封信都有不同的 Message-ID → 全部正常處理 ✓

### ✓ 情境 4：Message-ID 不存在
- 使用備用方案（hash）→ 正常處理並記錄 ✓

## 驗證清單

- [x] `data/` 目錄已建立
- [x] `data/processed_message_ids.txt` 檔案已建立
- [x] `filter_client_mail.applescript` 已加入防重邏輯
- [x] 輸出格式包含 `Message-ID:` 欄位
- [x] 測試腳本已建立並可執行
- [ ] 手動測試：第一次執行應有輸出
- [ ] 手動測試：第二次執行應無輸出
- [ ] 手動測試：回覆郵件應被正常處理

## 未來改進（Phase C 之後）

1. **清理機制**
   - 自動刪除 30 天前的記錄
   - 或限制檔案最多保留 1000 條記錄

2. **日誌記錄**
   - 記錄跳過的郵件數量
   - 記錄備用方案的使用次數

3. **錯誤處理**
   - 處理 `processed_message_ids.txt` 檔案損壞的情況
   - 處理檔案讀寫權限問題

## 下一個 Phase

**Phase D：翻譯功能（呼叫 Claude API）**
- 讀取郵件內容
- 根據 route tag 決定翻譯格式
- 呼叫 Claude API 進行翻譯
- 輸出翻譯結果
