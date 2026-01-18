# Daily Mail Translation Automation

## Purpose
This project automates the daily processing of client emails received in the macOS Mail app.
Its goal is to reduce time spent reading English emails and accelerate daily client work by
automatically translating relevant emails into Chinese and delivering the results in a usable format.

## What This Project Does
- Scans the macOS Mail Inbox once per day at a fixed time
- Identifies emails received *today* from predefined clients
- Translates email content from English to Chinese
- Applies client-specific formatting rules when required
- Sends one translated result per email back to the user
- Detects failures and notifies the user at the end of the day

## What This Project Does NOT Do
- Automatically reply to client emails
- Modify or send emails on behalf of the user
- Process non-client emails
- Run continuously or in real time

## Status
✓ **Phase E Complete - System Ready for Production** (2026-01-18)

All core features implemented and tested:
- ✓ Client email filtering with Message-ID deduplication
- ✓ English-to-Chinese translation via Gemini API
- ✓ Client-specific formatting (C66 CSV orders)
- ✓ Historical conversation filtering (latest reply only)
- ✓ Email notifications with attachments
- ✓ Daily summary reports

**Quick Start:**
```bash
./scripts/run_phase_d.sh        # Run full workflow
./scripts/test_phase_e.sh       # Run tests
```

**For detailed status and development history, see:** `PROJECT_STATUS.md`

