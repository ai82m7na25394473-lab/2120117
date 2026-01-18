-- Phase E: Send email via Mail.app
-- Input: recipient, subject, body, attachments (comma-separated paths)
-- Output: success or error message

on run argv
    if (count of argv) < 3 then
        return "Error: Missing arguments. Usage: osascript send_email.applescript <recipient> <subject> <body> [attachments]"
    end if

    set recipientEmail to item 1 of argv
    set emailSubject to item 2 of argv
    set emailBody to item 3 of argv

    -- Parse attachments (optional 4th argument)
    set attachmentPaths to {}
    if (count of argv) >= 4 then
        set attachmentStr to item 4 of argv
        if attachmentStr is not "" then
            set AppleScript's text item delimiters to ","
            set attachmentPaths to text items of attachmentStr
            set AppleScript's text item delimiters to ""
        end if
    end if

    tell application "Mail"
        -- Create new message
        set newMessage to make new outgoing message with properties {subject:emailSubject, content:emailBody, visible:false}

        tell newMessage
            -- Add recipient
            make new to recipient at end of to recipients with properties {address:recipientEmail}

            -- Add attachments
            repeat with attachmentPath in attachmentPaths
                set attachmentPath to attachmentPath as text
                -- Remove any leading/trailing whitespace
                set attachmentPath to do shell script "echo " & quoted form of attachmentPath & " | xargs"

                try
                    set attachmentFile to POSIX file attachmentPath
                    make new attachment with properties {file name:attachmentFile} at after the last paragraph
                on error errMsg
                    -- Log error but continue
                    log "Warning: Could not attach file " & attachmentPath & ": " & errMsg
                end try
            end repeat

            -- Send message
            try
                send
                return "Success: Email sent to " & recipientEmail
            on error errMsg
                return "Error: Failed to send email: " & errMsg
            end try
        end tell
    end tell
end run
