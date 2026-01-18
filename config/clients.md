## CLIENT_EMAILS
- aloha@samnsue.com
- SusannaIeng@hotmail.com
- efraico@gmail.com
- sema1223@yahoo.com
- sales@efrai.com


# Client Configuration

This file defines:
1. Which email senders are considered clients
2. How translated output should be formatted under specific conditions

---

## Default Behavior (Applies to ALL clients)
- Translate email subject and body from English to Chinese
- Tone: semi-formal, professional, easy to read
- No special formatting
- Output should be a direct, clean translation only

---

## Client List

### Client: C66
Email:
- aloha@samnsue.com
- SusannaIeng@hotmail.com
- sema1223@yahoo.com

Special Formatting Rules:
- Apply ONLY when:
  - Email subject equals "new order" (case-insensitive)

Output Format:
- CSV format (for direct Excel import)
- No summary paragraph
- Follow Excel template structure strictly

【C66 訂單整理－完整規則表】

一、款式代碼對應
RW → 介指
SW → 拍介
RSW → 套戒（介指 + matching band）
SSW → 配對戒 / fitted band
PW → 吊墜
NP → 頸鏈

二、金屬名稱統一
18k yellow gold → 18K 王
18k white gold → 18K 白
14k rose gold → 14K 紅
14k yellow gold → 14K 王
platinum → PT950

三、寶石名稱翻譯
emerald → 綠寶石
ruby → 紅寶石
sapphire → 藍寶石
green sapphire → 綠色藍寶石
aquamarine → 海藍寶
morganite → 摩根石
moissanite → 莫桑石

四、切割形狀代碼
Round / Round cut → 圓形
Oval / Oval cut → OV
Cushion / Cushion cut → CU
Radiant / Radiant cut → OC
Emerald cut → OC 階梯切割
Pear / Pear cut → 梨形
Marquise / Marquise cut → 馬眼
Trillion → Trillion

五、培育鑽石與字印規則
use lab-grown diamonds / use lab diamond → （培育鑽石）
（培育鑽石）一律放在款式名稱後的括號內
若款式已標示（培育鑽石），不可再顯示「配石：培育鑽石」

engrave LG → 字印：正常字印 + LG
engrave LG-MOI → 字印：正常字印 + LG-MOI

六、特殊款式用語
eternity band → （全隻有石）
solid band → （光金肶）
half diamond band → 正常肶一半石
fitted band → fitted band（保留英文）

七、主石標準寫法
主石:【形狀】 【尺寸】 【寶石名稱】

例：
主石: CU 10x8mm 摩根石
主石: OV 9x7mm 培育紅寶石
主石: OC 階梯切割 10x8mm 培育綠寶石
主石: 圓形 7mm 莫桑石
主石: 五粒圓形 培育藍寶石

八、配石顯示規則
只有在非（培育鑽石）主款時才顯示配石
配石格式：
配石：莫桑石
配石：Trillion 莫桑石
沒有配石則整行不顯示

九、手寸與數量格式
手寸:X號-1隻
手寸:X號-2隻
手寸:X號-3隻

例：
套戒三隻 → 手寸:6.25號-3隻
fitted band x2 → 手寸:5.5號-2隻

十、Excel（C66 模板）固定結構
每張訂單順序固定如下：
1. #序號（A欄）＋ 款式名稱（B欄）
2. 金屬
3. 主石（如有）
4. 配石（如需）
5. 字印（如有）
6. 手寸
7. #310xxx 訂單號
每張訂單之間需空一行

Behavior when condition is NOT met:
- Fall back to Default Behavior (simple translation only)

---

### Client: C210
Email:
- sales@efrai.com
- efraico@gmail.com

Behavior:
- Always use Default Behavior

---

### Client: CLIENT_C
Email:
- contact@clientc.com

Behavior:
- Always use Default Behavior
