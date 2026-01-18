-- Phase D: Read full mail content including body and attachments
-- Input: Message-ID, output directory for attachments
-- Output: JSON with mail content and attachment info

on run argv
    set targetMessageID to item 1 of argv
    set attachmentBasePath to item 2 of argv

    tell application "Mail"
        set foundMessage to missing value

        -- Search for message by Message-ID
        set allMessages to messages of inbox
        repeat with msg in allMessages
            try
                set msgID to message id of msg
                if msgID is equal to targetMessageID then
                    set foundMessage to msg
                    exit repeat
                end if
            end try
        end repeat

        if foundMessage is missing value then
            -- Return error via Python JSON encoding
            set errorMsg to "Message not found"
            return do shell script "python3 -c \"import json; print(json.dumps({'error': '" & errorMsg & "', 'message_id': '" & targetMessageID & "'}))\""
        end if

        -- Extract basic info
        set msgSubject to subject of foundMessage
        set msgSender to sender of foundMessage
        set msgDate to date received of foundMessage
        set msgDateStr to (msgDate as string)

        -- Extract body content
        set bodyContent to content of foundMessage

        -- Determine body type (check if contains HTML tags)
        set bodyType to "plain"
        if bodyContent contains "<html" or bodyContent contains "<HTML" or bodyContent contains "<body" or bodyContent contains "<BODY" then
            set bodyType to "html"
        end if

        -- Handle attachments
        set attachmentList to mail attachments of foundMessage
        set attachmentCount to count of attachmentList
        set attachmentNames to {}
        set attachmentSavedPath to ""

        if attachmentCount > 0 then
            -- Create attachment directory
            set attachmentDir to attachmentBasePath
            do shell script "mkdir -p " & quoted form of attachmentDir
            set attachmentSavedPath to attachmentDir

            -- Save each attachment
            repeat with att in attachmentList
                try
                    set attName to name of att
                    set attPath to attachmentDir & "/" & attName

                    -- Save attachment
                    save att in POSIX file attPath

                    set end of attachmentNames to attName
                end try
            end repeat
        end if

        -- Build attachment names list for JSON
        set attachmentNamesStr to ""
        if attachmentCount > 0 then
            repeat with i from 1 to count of attachmentNames
                set attName to item i of attachmentNames
                if i > 1 then
                    set attachmentNamesStr to attachmentNamesStr & ","
                end if
                set attachmentNamesStr to attachmentNamesStr & attName
            end repeat
        end if

        -- Use Python to generate proper JSON
        set pythonScript to "
import json
import sys

data = {
    'message_id': sys.argv[1],
    'subject': sys.argv[2],
    'from': sys.argv[3],
    'date': sys.argv[4],
    'body_type': sys.argv[5],
    'attachment_count': int(sys.argv[6]),
    'attachments': sys.argv[7].split(',') if sys.argv[7] else [],
    'attachment_path': sys.argv[8],
    'body': sys.argv[9]
}
print(json.dumps(data, ensure_ascii=False))
"

        return do shell script "python3 -c " & quoted form of pythonScript & " " & ¬
            quoted form of targetMessageID & " " & ¬
            quoted form of msgSubject & " " & ¬
            quoted form of msgSender & " " & ¬
            quoted form of msgDateStr & " " & ¬
            quoted form of bodyType & " " & ¬
            quoted form of (attachmentCount as string) & " " & ¬
            quoted form of attachmentNamesStr & " " & ¬
            quoted form of attachmentSavedPath & " " & ¬
            quoted form of bodyContent

    end tell
end run
