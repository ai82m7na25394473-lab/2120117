-- Phase C: Client filtering + subject-based routing + deduplication
on run argv
    set clientsPath to item 1 of argv
    set processedIdsPath to item 2 of argv
    set clientEmails to {}

    -- Read client emails from clients.md
    set configText to do shell script "cat " & quoted form of clientsPath

    set inClientBlock to false
    repeat with lineText in paragraphs of configText
        if lineText starts with "## CLIENT_EMAILS" then
            set inClientBlock to true
        else if inClientBlock and lineText starts with "## " then
            exit repeat
        else if inClientBlock and lineText starts with "- " then
            set end of clientEmails to (text 3 thru -1 of lineText)
        end if
    end repeat

    -- Ensure processed IDs file exists
    do shell script "touch " & quoted form of processedIdsPath

    tell application "Mail"
        set todayDate to current date
        set todayYear to year of todayDate
        set todayMonth to month of todayDate
        set todayDay to day of todayDate

        set inboxMessages to messages of inbox
        set outputText to ""

        repeat with msg in inboxMessages
            set receivedDate to date received of msg

            if (year of receivedDate = todayYear) and ¬
               (month of receivedDate = todayMonth) and ¬
               (day of receivedDate = todayDay) then

                set senderText to sender of msg
                set subjectText to subject of msg
                set isClient to false

                repeat with clientEmail in clientEmails
                    if senderText contains clientEmail then
                        set isClient to true
                        exit repeat
                    end if
                end repeat

                if isClient then
                    -- Get Message-ID for deduplication
                    try
                        set msgID to message id of msg
                    on error
                        -- Fallback: use hash of subject + sender + date
                        set msgID to "FALLBACK_" & (do shell script "echo " & quoted form of (subjectText & senderText & (receivedDate as string)) & " | md5")
                    end try

                    -- Check if already processed
                    set isProcessed to false
                    try
                        set grepResult to do shell script "grep -Fx " & quoted form of msgID & " " & quoted form of processedIdsPath & " 2>/dev/null || true"
                        if grepResult is not "" then
                            set isProcessed to true
                        end if
                    end try

                    -- Only process if not already processed
                    if not isProcessed then
                        -- POSIX-safe, case-insensitive subject check
                        set subjectLower to do shell script "echo " & quoted form of subjectText & " | tr '[:upper:]' '[:lower:]'"

                        if subjectLower contains "new order" then
                            set routeTag to "[SPECIAL_FORMAT]"
                        else
                            set routeTag to "[DEFAULT_TRANSLATION]"
                        end if

                        set outputText to outputText & routeTag & linefeed
                        set outputText to outputText & "Message-ID: " & msgID & linefeed
                        set outputText to outputText & "Subject: " & subjectText & linefeed
                        set outputText to outputText & "From: " & senderText & linefeed
                        set outputText to outputText & "----" & linefeed

                        -- Record this message as processed
                        do shell script "echo " & quoted form of msgID & " >> " & quoted form of processedIdsPath
                    end if
                end if

            end if
        end repeat

        return outputText
    end tell
end run
