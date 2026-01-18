# Phase D — 翻譯功能（Translation）

## 已完成內容

### 1. 檔案結構

```
config/
  ├── api_keys.txt.template       # API key 模板
  └── API_SETUP.md                # API key 設定說明

scripts/
  ├── read_mail_content.applescript  # 讀取郵件完整內容
  ├── translate.py                   # 翻譯主程式
  ├── run_phase_d.sh                 # 整合腳本（Phase C + D）
  └── test_phase_d.sh                # 測試腳本

output/
  ├── translations/                  # 翻譯結果
  │   └── 2026-01-18/
  │       ├── samnsue_font_sample_071822.txt
  │       └── susannaieng_re_gray_light_blue_123502.txt
  └── attachments/                   # 附件儲存
      └── 2026-01-18/
          └── (郵件附件)

logs/
  └── translation_errors.log         # 錯誤日誌

requirements.txt                     # Python 套件清單
.gitignore                          # Git 忽略規則
```

### 2. 核心功能

#### 2.1 讀取郵件內容（read_mail_content.applescript）

**功能：**
- 根據 Message-ID 從 Mail app 讀取郵件完整內容
- 判斷郵件格式（plain text / HTML）
- 提取並儲存附件到指定目錄
- 輸出 JSON 格式資料

**輸出格式：**
```json
{
  "message_id": "<id>",
  "subject": "...",
  "from": "...",
  "date": "...",
  "body": "...",
  "body_type": "html" or "plain",
  "attachment_count": 2,
  "attachments": ["file1.pdf", "file2.xlsx"],
  "attachment_path": "/path/to/attachments/"
}
```

#### 2.2 翻譯主程式（translate.py）

**功能模組：**

1. **API Key 管理**
   - 從 `config/api_keys.txt` 讀取 Gemini API key
   - 驗證 API key 格式

2. **Phase C 輸出解析**
   - 解析 Phase C 的郵件清單
   - 提取 Message-ID、Subject、From、Route Tag

3. **郵件內容讀取**
   - 呼叫 `read_mail_content.applescript`
   - 解析 JSON 輸出

4. **HTML 轉純文字**
   - 使用 `BeautifulSoup` 解析 HTML
   - 使用 `html2text` 轉換為純文字
   - 清理多餘空白與換行

5. **翻譯 Prompt 生成**
   - **[DEFAULT_TRANSLATION]**：易讀翻譯風格
   - **[SPECIAL_FORMAT]**：訂單格式（摘要 + 列點）

6. **Gemini API 呼叫**
   - 使用 Gemini 2.0 Flash Exp 模型
   - 傳送 prompt 並接收翻譯結果

7. **檔案輸出**
   - 產生檔案名稱：`{寄件者}_{subject}_{時間}.txt`
   - 寫入翻譯結果到 `output/translations/日期/`

8. **錯誤處理**
   - Try-catch 包裹所有 API 呼叫
   - 錯誤記錄到 `logs/translation_errors.log`
   - API 失敗時停止處理並通知用戶

#### 2.3 整合腳本（run_phase_d.sh）

**執行流程：**
```bash
Phase C（篩選客戶郵件）
    ↓
若有客戶郵件
    ↓
Phase D（翻譯）
    ↓
完成 / 錯誤
```

**使用方式：**
```bash
./scripts/run_phase_d.sh
```

#### 2.4 測試腳本（test_phase_d.sh）

**測試項目：**
1. ✓ Python 3 環境檢查
2. ✓ Python 套件安裝檢查
3. ✓ API key 設定檢查
4. ✓ 目錄結構檢查
5. ✓ 執行完整流程
6. ✓ 驗證翻譯檔案產生
7. ✓ 驗證附件儲存
8. ✓ 檢查錯誤日誌

**使用方式：**
```bash
./scripts/test_phase_d.sh
```

### 3. 翻譯 Prompt 設計

#### DEFAULT_TRANSLATION Prompt
```
你是一位專業的英翻中翻譯員。請將以下英文郵件翻譯成中文。

要求：
- 翻譯風格：易讀、自然、符合中文習慣
- 保持原意，不要添加或遺漏資訊
- 專業術語保持準確

郵件主旨：{subject}
郵件內容：{body}

請以以下格式輸出：
【主旨翻譯】
（翻譯後的主旨）

【內容翻譯】
（翻譯後的內容）
```

#### SPECIAL_FORMAT Prompt
```
你是一位專業的英翻中翻譯員，專門處理訂單相關郵件。

要求：
1. 先提供簡短摘要（2-3 句話，說明這是什麼訂單）
2. 然後列點呈現關鍵訂單資訊：
   - 突出數量、價格、日期等關鍵數據
   - 使用清晰的列點格式
   - 不添加推測或解讀

郵件主旨：{subject}
郵件內容：{body}

請以以下格式輸出：
【主旨翻譯】
（翻譯後的主旨）

【內容翻譯】
（摘要段落）

關鍵訂單資訊：
• （列點 1）
• （列點 2）
...
```

### 4. 輸出檔案格式

**翻譯結果檔案範例：**
```
寄件者：samNsue <aloha@samnsue.com>
收件日期：2026-01-18 07:18:22
原始主旨：Font sample
附件：無

【主旨翻譯】
字體樣本

【內容翻譯】
（翻譯後的郵件內容）
```

**檔案命名：**
- 格式：`{寄件者email前綴}_{subject簡化}_{HHMMSS}.txt`
- 範例：`samnsue_font_sample_071822.txt`

### 5. 錯誤處理

**錯誤日誌格式（translation_errors.log）：**
```
[2026-01-18 10:05:32] FAILED
寄件者：aloha@samnsue.com
主旨：Font sample
失敗原因：Gemini API call failed: quota exceeded
---
```

**錯誤處理策略：**
- API 失敗 → 停止處理，記錄錯誤，通知用戶
- 保留所有失敗記錄到 `logs/translation_errors.log`

---

## 使用說明

### 前置準備

#### 1. 安裝 Python 套件
```bash
pip3 install -r requirements.txt
```

#### 2. 設定 Gemini API Key
```bash
# 複製模板
cp config/api_keys.txt.template config/api_keys.txt

# 編輯並填入你的 API key
nano config/api_keys.txt
```

參考 `config/API_SETUP.md` 取得詳細說明。

### 執行翻譯

#### 方法 1：執行完整流程（推薦）
```bash
./scripts/run_phase_d.sh
```

#### 方法 2：分步執行
```bash
# 1. 執行 Phase C（篩選客戶郵件）
PHASE_C_OUTPUT=$(osascript scripts/filter_client_mail.applescript \
  "$(pwd)/config/clients.md" \
  "$(pwd)/data/processed_message_ids.txt")

# 2. 執行 Phase D（翻譯）
python3 scripts/translate.py "$PHASE_C_OUTPUT"
```

### 測試功能
```bash
./scripts/test_phase_d.sh
```

---

## 技術規格

### API
- **服務：** Google Gemini API
- **模型：** Gemini 2.0 Flash Exp
- **SDK：** google-generativeai (Python)

### Python 套件
- `google-generativeai` >= 0.3.0
- `beautifulsoup4` >= 4.12.0
- `html2text` >= 2020.1.16
- `lxml` >= 4.9.0

### 檔案編碼
- AppleScript：UTF-8
- Python：UTF-8
- 輸出檔案：UTF-8

---

## 驗證清單

- [ ] Python 3.8+ 已安裝
- [ ] Python 套件已安裝（執行 test_phase_d.sh 檢查）
- [ ] Gemini API key 已設定在 config/api_keys.txt
- [ ] 執行測試腳本確認功能正常
- [ ] 檢查翻譯結果檔案格式正確
- [ ] 驗證附件儲存功能
- [ ] 確認錯誤處理機制運作

---

## 已知限制與未來改進

### 目前限制
1. Gemini API 配額限制（取決於帳號等級）
2. 翻譯結果暫無品質驗證機制
3. 無重試機制（API 失敗直接停止）

### 未來改進
1. **Phase E：結果傳送**
   - 將翻譯結果傳送到通訊工具（Slack/Email/etc.）

2. **Phase F：錯誤處理與通知**
   - 完整的錯誤通知系統
   - 重試機制

3. **Phase G：排程自動化**
   - 使用 launchd 設定每日自動執行

---

## 疑難排解

### 錯誤：API key not found
- 確認 `config/api_keys.txt` 檔案存在
- 確認檔案中包含 `GEMINI_API_KEY=...`
- 確認 API key 不是預設的 placeholder 值

### 錯誤：Required packages not installed
```bash
pip3 install -r requirements.txt
```

### 錯誤：Gemini API call failed
- 檢查 API key 是否有效
- 檢查網路連線
- 檢查 Gemini API 配額使用情況
- 前往 [Google AI Studio](https://aistudio.google.com/) 確認狀態

### 錯誤：Message not found
- 確認 Mail app 中有今天的客戶郵件
- 確認 Phase C 輸出包含有效的 Message-ID

---

## 下一個 Phase

**Phase E：結果傳送**
- 設計傳送方式（Email / Slack / 其他）
- 整合傳送功能到 Phase D
- 測試端對端流程
