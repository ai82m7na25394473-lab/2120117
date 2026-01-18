#!/usr/bin/env python3
"""
Phase D: Email Translation System
Translates client emails using Gemini API
"""

import os
import sys
import json
import re
import subprocess
from datetime import datetime
from pathlib import Path

# HTML processing
try:
    from bs4 import BeautifulSoup
    import html2text
except ImportError:
    print("Error: Required packages not installed. Run: pip3 install -r requirements.txt")
    sys.exit(1)

# Gemini API
try:
    from google import genai
except ImportError:
    print("Error: google-genai not installed. Run: pip3 install google-genai")
    sys.exit(1)


class TranslationError(Exception):
    """Custom exception for translation errors"""
    pass


class EmailTranslator:
    def __init__(self, project_root):
        self.project_root = Path(project_root)
        self.config_dir = self.project_root / "config"
        self.output_dir = self.project_root / "output"
        self.log_dir = self.project_root / "logs"
        self.scripts_dir = self.project_root / "scripts"

        # Load configuration
        self.api_key, self.recipient_email = self._load_config()

        # Initialize Gemini
        self.client = genai.Client(api_key=self.api_key)

    def _load_config(self):
        """Load configuration from config file"""
        config_file = self.config_dir / "api_keys.txt"

        if not config_file.exists():
            raise TranslationError(
                f"Config file not found: {config_file}\n"
                f"Please create it using: cp config/api_keys.txt.template config/api_keys.txt"
            )

        api_key = None
        recipient_email = None

        with open(config_file, 'r') as f:
            for line in f:
                line = line.strip()
                if line.startswith('GEMINI_API_KEY='):
                    key = line.split('=', 1)[1].strip()
                    if key and key != 'your_gemini_api_key_here':
                        api_key = key
                elif line.startswith('RECIPIENT_EMAIL='):
                    email = line.split('=', 1)[1].strip()
                    if email and email != 'your_email@example.com':
                        recipient_email = email

        if not api_key:
            raise TranslationError(
                "GEMINI_API_KEY not found or not configured in config/api_keys.txt"
            )

        if not recipient_email:
            raise TranslationError(
                "RECIPIENT_EMAIL not found or not configured in config/api_keys.txt"
            )

        return api_key, recipient_email

    def _log_error(self, sender, subject, error_message):
        """Log translation error to file"""
        log_file = self.log_dir / "translation_errors.log"
        timestamp = datetime.now().strftime("%Y-%m-%d %H:%M:%S")

        log_entry = f"""[{timestamp}] FAILED
寄件者：{sender}
主旨：{subject}
失敗原因：{error_message}
---

"""

        with open(log_file, 'a', encoding='utf-8') as f:
            f.write(log_entry)

    def _parse_phase_c_output(self, phase_c_output):
        """Parse Phase C output to extract email metadata"""
        emails = []
        lines = phase_c_output.strip().split('\n')

        current_email = {}
        for line in lines:
            line = line.strip()

            if line.startswith('['):
                # Route tag
                current_email = {'route_tag': line}
            elif line.startswith('Message-ID:'):
                current_email['message_id'] = line.split(':', 1)[1].strip()
            elif line.startswith('Subject:'):
                current_email['subject'] = line.split(':', 1)[1].strip()
            elif line.startswith('From:'):
                current_email['from'] = line.split(':', 1)[1].strip()
            elif line == '----':
                if current_email:
                    emails.append(current_email)
                    current_email = {}

        return emails

    def _read_mail_content(self, message_id, attachment_dir):
        """Call AppleScript to read full mail content"""
        applescript_path = self.scripts_dir / "read_mail_content.applescript"

        try:
            result = subprocess.run(
                ['osascript', str(applescript_path), message_id, attachment_dir],
                capture_output=True,
                text=True,
                timeout=30
            )

            if result.returncode != 0:
                raise TranslationError(f"AppleScript error: {result.stderr}")

            return json.loads(result.stdout)

        except subprocess.TimeoutExpired:
            raise TranslationError("Reading mail content timed out")
        except json.JSONDecodeError as e:
            raise TranslationError(f"Failed to parse mail content JSON: {e}")

    def _html_to_text(self, html_content):
        """Convert HTML to plain text"""
        try:
            # Use BeautifulSoup to parse and extract text
            soup = BeautifulSoup(html_content, 'html.parser')

            # Remove script and style elements
            for script in soup(["script", "style"]):
                script.decompose()

            # Use html2text for better formatting
            h = html2text.HTML2Text()
            h.ignore_links = False
            h.ignore_images = True
            h.ignore_emphasis = False
            h.body_width = 0  # No wrapping

            text = h.handle(str(soup))

            # Clean up excessive newlines
            text = re.sub(r'\n{3,}', '\n\n', text)

            return text.strip()

        except Exception as e:
            raise TranslationError(f"HTML to text conversion failed: {e}")

    def _extract_latest_reply(self, body):
        """
        Extract only the latest reply content from email body.
        Removes historical conversation based on common separator patterns.

        Returns: (latest_content, was_truncated)
        """
        # Define separator patterns (ordered by priority)
        separators = [
            # English patterns
            r'^-{5,}\s*Original Message\s*-{5,}',  # -----Original Message-----
            r'^On .+?, .+? wrote:',  # On 2026-01-18, John wrote:
            r'^From:\s*.+?\s+Sent:\s*.+?\s+To:',  # Outlook format
            r'^_{5,}',  # _____ (HTML converted separator)
            r'^Forwarded message',  # Forwarded message

            # Chinese patterns
            r'^-{4,}\s*原始郵件\s*-{4,}',  # ---- 原始郵件 ----
            r'^寄件者：.+?傳送時間：',  # 寄件者：... 傳送時間：...
            r'^轉寄的郵件',  # 轉寄的郵件

            # Quote patterns (multiple consecutive lines starting with >)
            r'^(?:>\s*.+\n){3,}',  # 3+ consecutive lines starting with >
        ]

        # Compile patterns
        patterns = [re.compile(sep, re.MULTILINE | re.IGNORECASE) for sep in separators]

        # Find the earliest separator match
        earliest_pos = len(body)
        matched_pattern = None

        for pattern in patterns:
            match = pattern.search(body)
            if match and match.start() < earliest_pos:
                earliest_pos = match.start()
                matched_pattern = pattern

        # If separator found, extract content before it
        if matched_pattern and earliest_pos < len(body):
            latest_content = body[:earliest_pos].rstrip()
            return latest_content, True

        # No separator found, return full content
        return body, False

    def _build_translation_prompt(self, route_tag, subject, body):
        """Build translation prompt based on route tag"""

        if route_tag == '[SPECIAL_FORMAT]':
            prompt = f"""你是 C66 珠寶訂單處理專員。請將以下英文訂單郵件轉換為 CSV 格式，嚴格遵守所有規則。

【C66 訂單整理規則】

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
- use lab-grown diamonds / use lab diamond → （培育鑽石）
- （培育鑽石）一律放在款式名稱後的括號內
- 若款式已標示（培育鑽石），不可再顯示「配石：培育鑽石」
- engrave LG → 字印：正常字印 + LG
- engrave LG-MOI → 字印：正常字印 + LG-MOI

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

八、配石顯示規則
- 只有在非（培育鑽石）主款時才顯示配石
- 配石格式：配石：莫桑石 或 配石：Trillion 莫桑石
- 沒有配石則整行不顯示

九、手寸與數量格式
手寸:X號-1隻 / 手寸:X號-2隻 / 手寸:X號-3隻
例：套戒三隻 → 手寸:6.25號-3隻

十、CSV 輸出格式（Excel 模板結構）
每張訂單必須按以下順序輸出，每行一個欄位：
1. #序號,款式名稱
2. ,金屬
3. ,主石（如有）
4. ,配石（如需）
5. ,字印（如有）
6. ,手寸
7. ,#310xxx 訂單號
8. （空行）

【重要】
- 第一欄（A欄）只有第一行有 # 序號，其他行留空
- 第二欄（B欄）包含所有內容
- 嚴格遵守所有翻譯規則
- 每張訂單之間必須有一個空行

【輸出範例】
如果郵件包含以下訂單：
"Order #31012345
1. RW with oval 8x6mm morganite, 18k yellow gold, use lab diamonds, size 6"

正確輸出（CSV 格式）：
#1,介指（培育鑽石）
,18K 王
,主石: OV 8x6mm 摩根石
,手寸:6號-1隻
,#31012345

---

郵件主旨：{subject}

郵件內容：
{body}

請直接輸出 CSV 格式，不要任何額外說明或摘要。"""
        else:  # DEFAULT_TRANSLATION
            prompt = f"""你是一位專業的英翻中翻譯員。請將以下英文郵件翻譯成中文。

要求：
- 翻譯風格：易讀、自然、符合中文習慣
- 保持原意，不要添加或遺漏資訊
- 專業術語保持準確

郵件主旨：{subject}

郵件內容：
{body}

請以以下格式輸出：
【主旨翻譯】
（翻譯後的主旨）

【內容翻譯】
（翻譯後的內容）"""

        return prompt

    def _call_gemini_api(self, prompt):
        """Call Gemini API for translation"""
        try:
            response = self.client.models.generate_content(
                model='gemini-2.0-flash-exp',
                contents=prompt
            )
            return response.text

        except Exception as e:
            raise TranslationError(f"Gemini API call failed: {str(e)}")

    def _generate_filename(self, sender, subject, date, is_csv=False):
        """Generate output filename"""
        # Extract email username
        email_match = re.search(r'<(.+?)@', sender)
        if email_match:
            username = email_match.group(1)
        else:
            username = re.sub(r'[^\w\s-]', '', sender)[:20]

        username = username.lower()

        # Simplify subject
        subject_clean = re.sub(r'[^\w\s-]', '', subject)
        subject_clean = re.sub(r'\s+', '_', subject_clean)
        subject_clean = subject_clean[:30]  # Limit length

        # Extract time (HHMMSS)
        time_str = date.strftime("%H%M%S")

        # Choose extension based on format
        ext = '.csv' if is_csv else '.txt'
        filename = f"{username}_{subject_clean}_{time_str}{ext}"

        return filename

    def _write_translation_file(self, email_data, mail_content, translation, output_path, is_csv=False):
        """Write translation result to file"""

        if is_csv:
            # For CSV format, write translation directly (Gemini outputs CSV format)
            content = translation.strip()
        else:
            # For text format, add metadata header
            attachment_info = ""
            if mail_content['attachment_count'] > 0:
                attachment_info = f"{mail_content['attachment_count']} 個附件已儲存到 {mail_content['attachment_path']}"
            else:
                attachment_info = "無"

            content = f"""寄件者：{email_data['from']}
收件日期：{mail_content['date']}
原始主旨：{email_data['subject']}
附件：{attachment_info}

{translation}
"""

        with open(output_path, 'w', encoding='utf-8') as f:
            f.write(content)

    def _build_summary_email(self, today, processed_results, translation_dir):
        """Build summary email body with processing statistics"""
        total = len(processed_results)
        success_count = sum(1 for r in processed_results if r['status'] == 'success')
        failed_count = total - success_count

        summary = f"""【每日郵件處理摘要】

處理日期：{today}
輸出目錄：{translation_dir}

═══════════════════════════════
處理統計
═══════════════════════════════
總郵件數：{total}
成功處理：{success_count}
處理失敗：{failed_count}

"""

        # List all processed emails
        if success_count > 0:
            summary += "═══════════════════════════════\n成功處理的郵件\n═══════════════════════════════\n"
            for i, result in enumerate(processed_results, 1):
                if result['status'] == 'success':
                    email = result['email']
                    summary += f"{i}. 寄件者：{email['from']}\n"
                    summary += f"   主旨：{email['subject']}\n"
                    summary += f"   路由：{result.get('route', 'N/A')}\n"
                    summary += f"   輸出：{result.get('output_file', 'N/A')}\n\n"

        # List failed emails
        if failed_count > 0:
            summary += "═══════════════════════════════\n處理失敗的郵件\n═══════════════════════════════\n"
            for i, result in enumerate(processed_results, 1):
                if result['status'] == 'failed':
                    email = result['email']
                    summary += f"{i}. 寄件者：{email['from']}\n"
                    summary += f"   主旨：{email['subject']}\n"
                    summary += f"   錯誤：{result.get('error', 'Unknown error')}\n\n"

        summary += "═══════════════════════════════\n處理完成\n═══════════════════════════════\n"

        return summary

    def _send_email_via_mail_app(self, recipient, subject, body, attachments):
        """Send email via Mail.app using AppleScript"""
        applescript_path = self.scripts_dir / "send_email.applescript"

        # Build attachment list (comma-separated)
        attachment_str = ",".join(str(p) for p in attachments) if attachments else ""

        try:
            result = subprocess.run(
                ['osascript', str(applescript_path), recipient, subject, body, attachment_str],
                capture_output=True,
                text=True,
                timeout=30
            )

            if result.returncode != 0:
                raise TranslationError(f"AppleScript error: {result.stderr}")

            return result.stdout.strip()

        except subprocess.TimeoutExpired:
            raise TranslationError("Sending email timed out")
        except Exception as e:
            raise TranslationError(f"Failed to send email: {str(e)}")

    def translate_emails(self, phase_c_output):
        """Main translation workflow"""

        # Parse Phase C output
        emails = self._parse_phase_c_output(phase_c_output)

        if not emails:
            print("No emails to translate.")
            return

        print(f"Found {len(emails)} email(s) to translate.")

        # Create output directories
        today = datetime.now().strftime("%Y-%m-%d")
        translation_dir = self.output_dir / "translations" / today
        attachment_base_dir = self.output_dir / "attachments" / today

        translation_dir.mkdir(parents=True, exist_ok=True)
        attachment_base_dir.mkdir(parents=True, exist_ok=True)

        # Track processing results
        processed_results = []

        # Process each email
        for idx, email in enumerate(emails, 1):
            print(f"\n[{idx}/{len(emails)}] Processing: {email['subject']}")

            try:
                # Generate attachment directory for this email
                email_date = datetime.now()  # We'll get actual date from mail content
                filename_base = self._generate_filename(email['from'], email['subject'], email_date, is_csv=False)
                # Remove extension to use as directory name
                filename_base = filename_base.replace('.txt', '').replace('.csv', '')

                attachment_dir = str(attachment_base_dir / filename_base)

                # Read full mail content
                print(f"  → Reading mail content...")
                mail_content = self._read_mail_content(email['message_id'], attachment_dir)

                if 'error' in mail_content:
                    raise TranslationError(mail_content['error'])

                # Process body content
                body = mail_content['body']
                if mail_content['body_type'] == 'html':
                    print(f"  → Converting HTML to text...")
                    body = self._html_to_text(body)

                # Extract latest reply (only for DEFAULT_TRANSLATION)
                route_tag = email['route_tag']
                was_truncated = False
                if route_tag == '[DEFAULT_TRANSLATION]':
                    print(f"  → Extracting latest reply...")
                    body, was_truncated = self._extract_latest_reply(body)
                    if was_truncated:
                        print(f"  → Historical conversation removed")

                # Build translation prompt
                prompt = self._build_translation_prompt(route_tag, email['subject'], body)

                # Call Gemini API
                print(f"  → Translating via Gemini API...")
                translation = self._call_gemini_api(prompt)

                # Determine if output should be CSV
                is_csv = (route_tag == '[SPECIAL_FORMAT]')

                # Generate output filename (use current time for simplicity)
                filename = self._generate_filename(email['from'], email['subject'], datetime.now(), is_csv=is_csv)
                output_path = translation_dir / filename

                # Write translation file
                self._write_translation_file(email, mail_content, translation, output_path, is_csv=is_csv)

                print(f"  ✓ Translation saved: {output_path}")

                if mail_content['attachment_count'] > 0:
                    print(f"  ✓ {mail_content['attachment_count']} attachment(s) saved to: {attachment_dir}")

                # Collect processing result
                processed_results.append({
                    'status': 'success',
                    'email': email,
                    'route': route_tag,
                    'output_file': str(output_path.name),
                    'mail_content': mail_content,
                    'translation_file': output_path,
                    'attachment_dir': attachment_dir if mail_content['attachment_count'] > 0 else None
                })

            except TranslationError as e:
                error_msg = str(e)
                print(f"  ✗ Translation failed: {error_msg}")

                # Log error
                self._log_error(email['from'], email['subject'], error_msg)

                # Collect failure result
                processed_results.append({
                    'status': 'failed',
                    'email': email,
                    'error': error_msg
                })

            except Exception as e:
                error_msg = f"Unexpected error: {str(e)}"
                print(f"  ✗ {error_msg}")

                # Log error
                self._log_error(email['from'], email['subject'], error_msg)

                # Collect failure result
                processed_results.append({
                    'status': 'failed',
                    'email': email,
                    'error': error_msg
                })

        # Count successes and failures
        success_count = sum(1 for r in processed_results if r['status'] == 'success')
        failure_count = sum(1 for r in processed_results if r['status'] == 'failed')

        print(f"\n✓ Translation processing completed!")
        print(f"  Success: {success_count}, Failed: {failure_count}")
        print(f"  Output directory: {translation_dir}")

        # Phase E: Send email notifications
        print(f"\n=== Phase E: Sending Email Notifications ===\n")

        # Send individual email for each successfully translated email
        for result in processed_results:
            if result['status'] == 'success':
                try:
                    email_data = result['email']
                    mail_content = result['mail_content']
                    translation_file = result['translation_file']
                    attachment_dir = result['attachment_dir']

                    # Build email subject
                    email_subject = f"【郵件翻譯】{email_data['subject']}"

                    # Build email body
                    email_body = f"""寄件者：{email_data['from']}
收件日期：{mail_content['date']}
原始主旨：{email_data['subject']}

翻譯結果已附加在附件中。"""

                    # Collect attachments
                    attachments = [translation_file]

                    # Add original email attachments if any
                    if attachment_dir and Path(attachment_dir).exists():
                        for attachment in Path(attachment_dir).iterdir():
                            if attachment.is_file():
                                attachments.append(attachment)

                    # Send email
                    print(f"  → Sending notification for: {email_data['subject']}")
                    self._send_email_via_mail_app(
                        self.recipient_email,
                        email_subject,
                        email_body,
                        attachments
                    )
                    print(f"  ✓ Email sent successfully")

                except Exception as e:
                    print(f"  ✗ Failed to send email: {str(e)}")
                    # Continue with other emails

        # Send summary email
        print(f"\n  → Sending summary email...")
        try:
            summary_subject = f"【每日郵件處理摘要】{today}"
            summary_body = self._build_summary_email(today, processed_results, translation_dir)

            self._send_email_via_mail_app(
                self.recipient_email,
                summary_subject,
                summary_body,
                []  # No attachments for summary
            )
            print(f"  ✓ Summary email sent successfully")

        except Exception as e:
            print(f"  ✗ Failed to send summary email: {str(e)}")

        print(f"\n✓ All notifications sent!")


def main():
    if len(sys.argv) < 2:
        print("Usage: python3 translate.py <phase_c_output>")
        print("\nExample:")
        print("  phase_c_output=$(osascript filter_client_mail.applescript ...)")
        print("  python3 translate.py \"$phase_c_output\"")
        sys.exit(1)

    phase_c_output = sys.argv[1]

    # Determine project root
    script_dir = Path(__file__).parent
    project_root = script_dir.parent

    # Initialize translator
    try:
        translator = EmailTranslator(project_root)
        translator.translate_emails(phase_c_output)

    except TranslationError as e:
        print(f"\nTranslation Error: {e}")
        sys.exit(1)

    except Exception as e:
        print(f"\nUnexpected Error: {e}")
        import traceback
        traceback.print_exc()
        sys.exit(1)


if __name__ == "__main__":
    main()
