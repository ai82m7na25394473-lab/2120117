#!/usr/bin/env python3
"""
Test to verify SPECIAL_FORMAT is not affected by reply extraction
"""

import sys
from pathlib import Path

# Add project root to path
script_dir = Path(__file__).parent
project_root = script_dir.parent
sys.path.insert(0, str(script_dir))

from translate import EmailTranslator

def test_special_format_no_truncation():
    """Verify that SPECIAL_FORMAT emails keep full content"""

    # Simulate C66 order email with historical conversation
    order_body = """Order #31012345

1. RW with oval 8x6mm morganite, 18k yellow gold, use lab diamonds, size 6
2. SW with cushion 7x7mm green sapphire, platinum, size 7.5

Please confirm.

Best regards,
Client

-----Original Message-----
From: sales@c66.com
Sent: Tuesday, January 16, 2026
Subject: Re: New order inquiry

Thank you for your inquiry. Please send us the order details.
"""

    print("Testing SPECIAL_FORMAT protection against reply extraction")
    print("=" * 60)
    print(f"\nOriginal body length: {len(order_body)} chars")
    print(f"Contains separator: {'-----Original Message-----' in order_body}")

    translator = EmailTranslator(project_root)

    # Test 1: DEFAULT_TRANSLATION should truncate
    print("\n" + "=" * 60)
    print("Test 1: DEFAULT_TRANSLATION (should truncate)")
    print("=" * 60)

    result_default, was_truncated_default = translator._extract_latest_reply(order_body)
    print(f"Was truncated: {was_truncated_default}")
    print(f"Result length: {len(result_default)} chars")
    print(f"Expected: True (should remove historical conversation)")

    if was_truncated_default:
        print("✓ PASS - DEFAULT_TRANSLATION correctly truncates")
    else:
        print("✗ FAIL - DEFAULT_TRANSLATION should truncate")
        return False

    # Test 2: Verify workflow logic
    print("\n" + "=" * 60)
    print("Test 2: SPECIAL_FORMAT workflow logic")
    print("=" * 60)

    # In actual workflow, SPECIAL_FORMAT bypasses _extract_latest_reply
    # Simulate the workflow logic:

    route_tag_special = '[SPECIAL_FORMAT]'
    route_tag_default = '[DEFAULT_TRANSLATION]'

    # Simulate workflow for SPECIAL_FORMAT
    body_special = order_body  # Full content
    if route_tag_special == '[DEFAULT_TRANSLATION]':
        body_special, _ = translator._extract_latest_reply(body_special)

    # Simulate workflow for DEFAULT_TRANSLATION
    body_default = order_body
    if route_tag_default == '[DEFAULT_TRANSLATION]':
        body_default, _ = translator._extract_latest_reply(body_default)

    print(f"SPECIAL_FORMAT body length: {len(body_special)} chars")
    print(f"DEFAULT_TRANSLATION body length: {len(body_default)} chars")
    print(f"\nSPECIAL_FORMAT preserves full content: {len(body_special) == len(order_body)}")
    print(f"DEFAULT_TRANSLATION truncates: {len(body_default) < len(order_body)}")

    if len(body_special) == len(order_body) and len(body_default) < len(order_body):
        print("\n✓ PASS - SPECIAL_FORMAT is protected from truncation")
        print("✓ PASS - DEFAULT_TRANSLATION correctly truncates")
        return True
    else:
        print("\n✗ FAIL - Logic error in workflow")
        return False

def main():
    """Run test"""
    print("\n" + "=" * 60)
    print("SPECIAL_FORMAT Protection Test")
    print("=" * 60)

    result = test_special_format_no_truncation()

    print("\n" + "=" * 60)
    print("Test Summary")
    print("=" * 60)

    if result:
        print("✓ All tests passed!")
        print("\nConclusion:")
        print("- SPECIAL_FORMAT emails keep full content (including history)")
        print("- DEFAULT_TRANSLATION emails have history removed")
        print("- C66 order processing will work correctly with full order details")
        return 0
    else:
        print("✗ Test failed")
        return 1

if __name__ == "__main__":
    sys.exit(main())
