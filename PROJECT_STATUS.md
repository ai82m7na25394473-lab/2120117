# 專案狀態記錄

**最後更新：** 2026-01-18
**當前狀態：** 所有核心功能已完成，系統可完全自動化運作

---

## 專案概述

macOS Mail 客戶郵件自動翻譯系統。
自動識別並翻譯客戶英文郵件為中文，支援客戶特定格式化規則，並透過郵件通知處理結果。

---

## 已完成階段

### ✓ Phase A: 專案架構設計
- 確立技術方案：本地 macOS 自動化（AppleScript + Python）
- 設計目錄結構
- 建立配置系統

**關鍵決策：**
- 使用 AppleScript 與 Mail.app 互動
- Python 處理翻譯與商業邏輯
- 混合架構平衡可維護性與效能

---

### ✓ Phase B: 客戶分類與路由系統
**檔案：** `config/clients.md`

**功能：**
- 定義客戶郵件地址清單
- 路由標籤系統：`[DEFAULT_TRANSLATION]` vs `[SPECIAL_FORMAT]`
- C66 客戶訂單特殊處理規則（10 大規則）

**客戶清單：**
- **C66：** aloha@samnsue.com, SusannaIeng@hotmail.com, sema1223@yahoo.com
  - 主旨包含 "new order" → SPECIAL_FORMAT（CSV 輸出）
  - 其他 → DEFAULT_TRANSLATION
- **C210：** sales@efrai.com, efraico@gmail.com → DEFAULT_TRANSLATION
- **CLIENT_C：** contact@clientc.com → DEFAULT_TRANSLATION

---

### ✓ Phase C: 郵件過濾與去重
**檔案：** `scripts/filter_client_mail.applescript`

**功能：**
- 從 Mail.app 篩選今日客戶郵件
- Message-ID 去重機制（防止重複處理）
- 支援 reply 郵件（不同 Message-ID）
- 輸出 JSON 格式郵件清單

**去重邏輯：**
- 使用 RFC 5322 Message-ID 標準
- 記錄於 `data/processed_message_ids.txt`
- Reply 郵件有新的 Message-ID，不會被擋

**測試：** `scripts/test_phase_c.sh`

---

### ✓ Phase D: 翻譯系統
**檔案：** `scripts/translate.py`, `scripts/read_mail_content.applescript`

**功能：**
- Gemini 2.0 Flash Exp API 翻譯
- HTML 轉純文字（BeautifulSoup + html2text）
- 雙輸出格式：TXT（一般）/ CSV（C66 訂單）
- 附件自動儲存
- 錯誤日誌記錄

**API 配置：** `config/api_keys.txt`
```
GEMINI_API_KEY=...
RECIPIENT_EMAIL=...
```

**輸出結構：**
```
output/
├── translations/
│   └── YYYY-MM-DD/
│       ├── *.txt  (DEFAULT_TRANSLATION)
│       └── *.csv  (SPECIAL_FORMAT)
└── attachments/
    └── YYYY-MM-DD/
        └── [sender]_[subject]_[time]/
```

**測試：** `scripts/test_phase_d.sh`

---

### ✓ Phase E: 郵件通知系統
**檔案：** `scripts/send_email.applescript`

**功能：**
- 透過 Mail.app 發送通知郵件
- 每封翻譯結果發送個別通知
  - 主旨：【郵件翻譯】原始主旨
  - 附件：翻譯檔案 + 原始附件
- 批次處理完成後發送摘要郵件
  - 主旨：【每日郵件處理摘要】日期
  - 內容：統計、成功清單、失敗清單

**摘要郵件格式：**
```
處理日期：YYYY-MM-DD
總郵件數：X
成功處理：X
處理失敗：X

成功處理的郵件：
1. 寄件者：...
   主旨：...
   路由：[DEFAULT_TRANSLATION]
   輸出：filename.txt
```

**收件者：** 配置於 `config/api_keys.txt` 的 `RECIPIENT_EMAIL`

**測試：** `scripts/test_phase_e.sh`

---

### ✓ Phase D 增強: 歷史對話過濾（2026-01-18 新增）
**需求變更：** 只翻譯最新郵件對話，移除歷史對話

**實作方案：** 預處理切割法（方案 A）

**功能：** `_extract_latest_reply()` 函數
- 偵測 9 種郵件分隔符號
- 只對 `[DEFAULT_TRANSLATION]` 套用
- `[SPECIAL_FORMAT]` 保持完整內容（訂單需要完整資訊）

**支援的分隔符號：**
1. `-----Original Message-----`
2. `On [date], [name] wrote:`
3. `From: ... Sent: ... To: ...` (Outlook)
4. `_____` (HTML 轉換後)
5. `Forwarded message`
6. `---- 原始郵件 ----`
7. `寄件者：... 傳送時間：...`
8. `轉寄的郵件`
9. 連續 3+ 行 `>` 引用

**效益：**
- API token 節省約 85%（長對話串）
- 翻譯更聚焦、簡潔
- 減少混淆與錯誤

**測試：**
- `scripts/test_reply_extraction.py` - 單元測試（8 個案例）
- `scripts/test_special_format_protection.py` - SPECIAL_FORMAT 保護測試
- 實際郵件測試通過

---

### ✓ Phase G: 自動化排程（2026-01-18 完成）
**檔案：** `config/com.user.mailtranslation.plist`, `scripts/setup_schedule.sh`, `scripts/disable_schedule.sh`, `scripts/check_schedule.sh`

**功能：**
- launchd 自動排程（每天早上 10:00 執行）
- 一鍵安裝/停用排程
- 排程狀態即時檢查
- 完整日誌記錄（stdout/stderr）

**執行規則：**
- 只處理當天收到的郵件
- 系統休眠時自動延遲執行
- 失敗時發送通知郵件

**管理指令：**
```bash
# 安裝排程
./scripts/setup_schedule.sh

# 檢查排程狀態
./scripts/check_schedule.sh

# 停用排程
./scripts/disable_schedule.sh
```

**日誌位置：**
- 標準輸出：`logs/schedule_stdout.log`
- 錯誤輸出：`logs/schedule_stderr.log`

**效益：**
- 完全自動化，無需人工干預
- 每日固定時間處理郵件
- 可靠的排程管理機制

---

## 技術棧

**語言與框架：**
- Python 3.8+
- AppleScript
- Bash

**Python 套件：**
```
google-genai (Gemini API SDK)
beautifulsoup4 (HTML 解析)
html2text (HTML 轉純文字)
lxml (HTML 解析器)
```

**系統需求：**
- macOS
- Mail.app（已配置帳號）
- Python 3.8+

---

## 檔案結構

```
claude-code-lab/
├── CLAUDE.md                    # 專案治理規則（PM/Tech 模式）
├── README.md                    # 專案概述
├── PROJECT_STATUS.md            # 本檔案：詳細狀態記錄
├── requirements.txt             # Python 依賴
├── .gitignore
│
├── config/
│   ├── clients.md                        # 客戶配置與路由規則
│   ├── schedule.md                       # 排程執行規則
│   ├── com.user.mailtranslation.plist    # launchd 排程配置
│   ├── api_keys.txt                      # API 金鑰（不提交 git）
│   └── api_keys.txt.template             # API 金鑰範本
│
├── scripts/
│   ├── filter_client_mail.applescript    # Phase C: 郵件過濾
│   ├── read_mail_content.applescript     # Phase D: 讀取郵件內容
│   ├── send_email.applescript            # Phase E: 發送郵件
│   ├── translate.py                      # Phase D+E: 核心翻譯邏輯
│   ├── run_phase_d.sh                    # 完整工作流程執行腳本
│   ├── setup_schedule.sh                 # Phase G: 安裝排程
│   ├── disable_schedule.sh               # Phase G: 停用排程
│   ├── check_schedule.sh                 # Phase G: 檢查排程狀態
│   ├── test_phase_c.sh                   # Phase C 測試
│   ├── test_phase_d.sh                   # Phase D 測試
│   ├── test_phase_e.sh                   # Phase E 測試
│   ├── test_reply_extraction.py          # 歷史對話過濾單元測試
│   └── test_special_format_protection.py # SPECIAL_FORMAT 保護測試
│
├── data/
│   └── processed_message_ids.txt         # Message-ID 去重記錄
│
├── logs/
│   ├── translation_errors.log            # 錯誤日誌
│   ├── schedule_stdout.log               # 排程標準輸出日誌
│   └── schedule_stderr.log               # 排程錯誤輸出日誌
│
└── output/
    ├── translations/                     # 翻譯輸出
    │   └── YYYY-MM-DD/
    └── attachments/                      # 附件儲存
        └── YYYY-MM-DD/
```

---

## 核心工作流程

### 完整執行流程（run_phase_d.sh）

```
1. Phase C: 篩選客戶郵件
   ↓ (filter_client_mail.applescript)

2. Phase D: 翻譯處理
   ├─ 讀取郵件內容 (read_mail_content.applescript)
   ├─ HTML 轉純文字 (_html_to_text)
   ├─ 移除歷史對話 (_extract_latest_reply) ← 只對 DEFAULT_TRANSLATION
   ├─ 呼叫 Gemini API (_call_gemini_api)
   ├─ 寫入翻譯檔案 (_write_translation_file)
   └─ 儲存附件

3. Phase E: 郵件通知
   ├─ 發送個別通知 (每封翻譯)
   └─ 發送摘要郵件 (批次結束)
```

### 手動執行

```bash
# 完整流程
./scripts/run_phase_d.sh

# 測試
./scripts/test_phase_e.sh

# 清空處理記錄（重新處理）
rm -f data/processed_message_ids.txt
touch data/processed_message_ids.txt
```

---

## 重要技術決策記錄

### 決策 1: AppleScript + Python 混合架構
**原因：**
- AppleScript 是與 Mail.app 互動的最佳方式
- Python 更適合複雜邏輯、API 呼叫
- 平衡可維護性與效能

### 決策 2: Message-ID 去重而非時間戳
**原因：**
- RFC 5322 標準，每封郵件唯一
- Reply 郵件有新的 Message-ID，自動支援
- 比時間戳更可靠

### 決策 3: 使用 Gemini 2.0 Flash Exp
**原因：**
- 成本效益高
- 速度快
- 品質足夠

### 決策 4: 歷史對話採用預處理切割（方案 A）
**原因：**
- 節省 API token（方案 B 需傳送完整內容）
- 行為可預測、可除錯
- 效能更好
- 正規表達式雖需維護但模式相對固定

**權衡：**
- 需維護分隔符號清單（但實際上很少需要更新）
- 可能誤判（但機率極低，且可透過日誌追蹤）

### 決策 5: SPECIAL_FORMAT 不切割歷史對話
**原因：**
- C66 訂單郵件可能包含完整對話中的訂單資訊
- 歷史對話中可能有修改、補充的訂單細節
- CSV 轉換需要完整上下文

---

## 測試涵蓋範圍

### Phase C 測試
- ✓ 客戶郵件識別
- ✓ Message-ID 去重
- ✓ JSON 輸出格式

### Phase D 測試
- ✓ HTML 轉文字
- ✓ Gemini API 呼叫
- ✓ 附件儲存
- ✓ 錯誤日誌
- ✓ 雙輸出格式（TXT/CSV）

### Phase E 測試
- ✓ 個別郵件通知
- ✓ 附件包含（翻譯 + 原始）
- ✓ 摘要郵件生成
- ✓ Mail.app 發送驗證

### 歷史對話過濾測試
- ✓ 8 種分隔符號單元測試
- ✓ 實際郵件測試（85% 內容減少）
- ✓ SPECIAL_FORMAT 保護測試
- ✓ 無分隔符號郵件保持完整

---

## 已知限制與注意事項

### 系統限制
1. **需要 Mail.app 運行**
   - AppleScript 依賴 Mail.app
   - Mail.app 需要已配置帳號

2. **單執行緒處理**
   - 一次處理一封郵件
   - 大量郵件時較慢（但實際使用場景郵件量不大）

3. **依賴網路**
   - Gemini API 需要網路連線
   - 無離線模式

### 配置注意事項
1. **API 金鑰安全**
   - `api_keys.txt` 已加入 .gitignore
   - 不要提交到版本控制

2. **Mail.app 權限**
   - 首次執行需授予 Terminal/IDE 存取 Mail.app 權限
   - 系統偏好設定 → 安全性與隱私 → 自動化

3. **Message-ID 記錄**
   - `processed_message_ids.txt` 會持續增長
   - 建議定期清理舊記錄（保留最近 30 天）

---

## 下一步建議

**系統狀態：** ✅ 所有核心功能已完成，系統可完全自動化運作
- ✓ Phase A-G 全部完成
- ✓ 每天早上 10:00 自動執行
- ✓ 無需人工干預

以下為可選的增強功能，視實際需求而定：

---

### 選項 1: Phase F - 錯誤處理與監控增強
**目標：** 提升系統穩定性與可觀察性

**功能：**
- API 呼叫重試機制（指數退避）
- 更詳細的錯誤分類與通知
- 日誌輪替與分析工具
- 健康檢查腳本

**優先級：** 中（系統穩定但可更完善）

---

### 選項 2: Phase H - 效能優化
**目標：** 加快處理速度

**功能：**
- 並行處理多封郵件
- Gemini API 批次呼叫
- 快取機制（翻譯結果）
- 增量處理優化

**優先級：** 低（目前效能已足夠）

---

### 選項 3: Phase I - 功能擴充
**目標：** 新增實用功能

**可能功能：**
- 支援更多語言對（中→英等）
- 自定義翻譯風格（正式/非正式）
- 附件內容翻譯（PDF、圖片 OCR）
- 整合其他翻譯 API（備援）

**優先級：** 低（需求導向）

---

## 維護指南

### 日常維護
1. 檢查 `logs/translation_errors.log`
2. 清理舊的 `processed_message_ids.txt` 記錄
3. 監控 API 用量與成本

### 新增客戶
1. 編輯 `config/clients.md`
2. 在對應客戶區段加入郵件地址
3. 定義路由規則（DEFAULT 或 SPECIAL）
4. 測試：`./scripts/test_phase_c.sh`

### 新增分隔符號模式
1. 編輯 `scripts/translate.py`
2. 在 `_extract_latest_reply()` 函數的 `separators` 清單加入新模式
3. 測試：`python3 scripts/test_reply_extraction.py`

### 故障排除
- **無法讀取郵件：** 檢查 Mail.app 自動化權限
- **API 錯誤：** 驗證 `api_keys.txt` 配置
- **無法發送郵件：** 確認 Mail.app 帳號設定
- **翻譯品質問題：** 調整 prompt（`_build_translation_prompt`）

---

## 專案歷史

- **2026-01-15：** 專案啟動，Phase A-B 完成
- **2026-01-16：** Phase C 完成，去重機制實作
- **2026-01-17：** Phase D 完成，翻譯系統運作
- **2026-01-18：** Phase E 完成，郵件通知系統上線
- **2026-01-18：** Phase D 增強，歷史對話過濾功能新增
- **2026-01-18：** Phase G 完成，自動化排程系統上線，專案核心功能全部完成

---

## 聯絡與支援

**專案位置：** `/Users/ivan/claude-code-lab`

**重要檔案：**
- 治理規則：`CLAUDE.md`
- 客戶配置：`config/clients.md`
- 排程配置：`config/schedule.md`
- 核心邏輯：`scripts/translate.py`
- 執行腳本：`scripts/run_phase_d.sh`
- 排程管理：`scripts/setup_schedule.sh` / `scripts/check_schedule.sh` / `scripts/disable_schedule.sh`

**系統管理：**
```bash
# 檢查排程狀態
./scripts/check_schedule.sh

# 手動執行一次（測試用）
./scripts/run_phase_d.sh

# 完整系統測試
./scripts/test_phase_e.sh
```

---

**記錄結束**
