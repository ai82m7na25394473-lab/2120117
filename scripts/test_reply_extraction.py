#!/usr/bin/env python3
"""
Test script for _extract_latest_reply() function
Tests various email separator patterns
"""

import sys
from pathlib import Path

# Add project root to path
script_dir = Path(__file__).parent
project_root = script_dir.parent
sys.path.insert(0, str(script_dir))

from translate import EmailTranslator

def test_case(name, body, expected_truncated):
    """Run a single test case"""
    print(f"\n{'='*60}")
    print(f"Test: {name}")
    print(f"{'='*60}")
    print(f"Input body:\n{body}\n")

    translator = EmailTranslator(project_root)
    result, was_truncated = translator._extract_latest_reply(body)

    print(f"Was truncated: {was_truncated} (expected: {expected_truncated})")
    print(f"\nExtracted content:\n{result}\n")

    if was_truncated == expected_truncated:
        print("✓ PASS")
        return True
    else:
        print("✗ FAIL")
        return False

def main():
    """Run all test cases"""
    print("Testing _extract_latest_reply() function")

    tests_passed = 0
    tests_failed = 0

    # Test 1: Original Message separator
    result = test_case(
        "Original Message separator",
        """Thank you for your order. We will ship it tomorrow.

Best regards,
John

-----Original Message-----
From: customer@example.com
Sent: Monday, January 15, 2026 10:00 AM
To: sales@shop.com
Subject: Order inquiry

Hi, I would like to order...
""",
        expected_truncated=True
    )
    tests_passed += result
    tests_failed += not result

    # Test 2: "On ... wrote:" separator
    result = test_case(
        "On wrote separator",
        """Yes, we can ship to Taiwan. The shipping fee is $20.

Thanks,
Sam

On 2026-01-18, Customer <customer@example.com> wrote:
> Can you ship to Taiwan?
> What is the shipping fee?
""",
        expected_truncated=True
    )
    tests_passed += result
    tests_failed += not result

    # Test 3: Outlook format separator
    result = test_case(
        "Outlook format separator",
        """The order has been confirmed.

From: John Smith
Sent: Wednesday, January 17, 2026 3:45 PM
To: customer@example.com
Subject: Re: Order #12345

Previous message content...
""",
        expected_truncated=True
    )
    tests_passed += result
    tests_failed += not result

    # Test 4: HTML converted separator (underscores)
    result = test_case(
        "HTML underscore separator",
        """We received your payment. Thank you!

_____________________________
From: accounting@example.com
Date: Jan 18, 2026
Previous conversation...
""",
        expected_truncated=True
    )
    tests_passed += result
    tests_failed += not result

    # Test 5: Multiple quote lines
    result = test_case(
        "Quote lines separator",
        """I agree with all the points.

> Point 1: Quality matters
> Point 2: Price is reasonable
> Point 3: Delivery time is acceptable
> Point 4: Payment terms are clear
""",
        expected_truncated=True
    )
    tests_passed += result
    tests_failed += not result

    # Test 6: Chinese separator
    result = test_case(
        "Chinese separator",
        """收到，我會盡快處理。

---- 原始郵件 ----
寄件者：客戶 <customer@example.com>
傳送時間：2026年1月18日
之前的對話內容...
""",
        expected_truncated=True
    )
    tests_passed += result
    tests_failed += not result

    # Test 7: No separator (should not truncate)
    result = test_case(
        "No separator - full content",
        """Hello,

Thank you for reaching out. We are happy to help with your inquiry.

Please let us know if you have any questions.

Best regards,
Sales Team
""",
        expected_truncated=False
    )
    tests_passed += result
    tests_failed += not result

    # Test 8: Empty body
    result = test_case(
        "Empty body",
        "",
        expected_truncated=False
    )
    tests_passed += result
    tests_failed += not result

    # Summary
    print(f"\n{'='*60}")
    print(f"Test Summary")
    print(f"{'='*60}")
    print(f"Total tests: {tests_passed + tests_failed}")
    print(f"✓ Passed: {tests_passed}")
    print(f"✗ Failed: {tests_failed}")

    if tests_failed == 0:
        print("\n✓ All tests passed!")
        return 0
    else:
        print(f"\n✗ {tests_failed} test(s) failed")
        return 1

if __name__ == "__main__":
    sys.exit(main())
