# Product Definition

## Problem Statement
Daily client emails are received in English and require time-consuming manual reading
and translation before they can be acted upon. This creates unnecessary cognitive load
and slows down daily work.

## Target User
- Primary user: the mailbox owner (single-user system)
- Not intended for multi-user or team usage

## Core Workflow
1. Once per day at a fixed time, scan the macOS Mail Inbox
2. Identify emails received on the current date
3. Match sender against a predefined client list
4. For each matched email:
   - Extract subject, body, and date
   - Translate content from English to Chinese
   - Apply client-specific formatting rules if defined
   - Send the translated result to the user as a standalone message

## Success Criteria
- Translated results are delivered every day at the scheduled time
- Translation quality is sufficient for direct work use
- Each email is processed exactly once
- Failures are always reported to the user

## Constraints
- Must run locally on macOS
- Must integrate with the macOS Mail app
- Must not interfere with normal email usage
- Must be reliable over long-term daily use

## Explicit Non-Goals
- Automated replies or drafting responses
- Cross-platform support
- Real-time or continuous monitoring
- Processing non-client emails

## Open Questions
(None — all initial requirements confirmed)

