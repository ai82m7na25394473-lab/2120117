# Execution Schedule

## Frequency
- Once per day

## Execution Time
- Local time
- 10:00 (10:00 AM)

## Timing Rules
- Execution must start exactly at the specified time
- Execution should not be delayed or skipped
- If the system was asleep or powered off at the scheduled time:
  - Run immediately on next wake
  - Mark the run as "delayed"

## Scope of Each Run
- Process emails received on the same calendar date
- Do not process emails from previous dates

## Failure Handling
- If the scheduled run fails entirely:
  - Notify the user on the same day

