# API Key 設定說明

## 設定步驟

### 1. 取得 Gemini API Key

1. 前往 [Google AI Studio](https://aistudio.google.com/app/apikey)
2. 登入你的 Google 帳號
3. 點擊 "Get API Key" 或 "Create API Key"
4. 複製產生的 API key

### 2. 設定 API Key

1. 複製模板檔案：
   ```bash
   cp config/api_keys.txt.template config/api_keys.txt
   ```

2. 編輯 `config/api_keys.txt`：
   ```bash
   nano config/api_keys.txt
   ```

3. 將 `your_gemini_api_key_here` 替換成你的實際 API key：
   ```
   GEMINI_API_KEY=AIzaSyAbCd...你的實際金鑰
   ```

4. 儲存並關閉檔案

### 3. 驗證設定

執行測試腳本確認 API key 設定正確：
```bash
python3 scripts/test_api_key.py
```

## 安全注意事項

⚠️ **重要：請勿將 `api_keys.txt` 提交到 git**

- `api_keys.txt` 已加入 `.gitignore`
- 僅提交 `api_keys.txt.template` 模板檔案
- 不要在任何公開場合分享你的 API key

## 疑難排解

### 錯誤：API key not found
- 確認 `config/api_keys.txt` 檔案存在
- 確認檔案中包含 `GEMINI_API_KEY=...` 這一行
- 確認沒有多餘的空格或換行

### 錯誤：Invalid API key
- 檢查 API key 是否完整複製
- 確認 API key 是否已啟用
- 前往 Google AI Studio 重新產生新的 key

### 錯誤：API quota exceeded
- 檢查 Google AI Studio 的配額使用情況
- Gemini API 有免費額度限制
- 若需要更高額度，可能需要升級帳號
