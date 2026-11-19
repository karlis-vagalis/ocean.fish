function keepassxc-ssh --description "Load an SSH key attachment from KeePassXC into ssh-agent"
    if test (count $argv) -ne 3
        echo "Usage: keepassxc-ssh KDBX_FILE ENTRY ATTACHMENT" >&2
        return 2
    end

    for dependency in keepassxc-cli ssh-add
        if not command -q $dependency
            echo "Command not found: $dependency" >&2
            return 127
        end
    end

    for attempt in 1 2 3
        printf '\n🔐 Unlocking KeePassXC — attempt %s/3\n' $attempt >&2
        # Keep key material in memory and forward diagnostics immediately, including
        # the password prompt (which has no newline). Only credential errors retry.
        set -l key (LC_ALL=C command keepassxc-cli attachment-export --stdout $argv 2>| begin
            set -l diagnostic ''
            while read --null --nchars 1 --local character
                printf '%s' "$character" >&2
                set diagnostic "$diagnostic$character"
            end
            string match --quiet -- '*Invalid credentials were provided*' "$diagnostic"
        end)
        set -l export_statuses $pipestatus
        set -l export_status $export_statuses[1]
        if test $export_status -eq 0
            printf '%s\n' $key | command ssh-add -
            set -l add_status $pipestatus[2]
            set -e key
            if test $add_status -eq 0
                printf '\n✅ SSH key added to ssh-agent.\n' >&2
            else
                printf '\n❌ ssh-add failed; the SSH key was not added.\n' >&2
            end
            return $add_status
        end
        set -e key

        if contains -- $export_status 130 143
            return $export_status
        end
        if test $export_statuses[2] -ne 0
            printf '\n❌ Export stopped. Resolve the KeePassXC error above; no SSH key was added.\n' >&2
            return $export_status
        end
        if test $attempt -lt 3
            printf '\n⚠️  Credentials rejected. Re-enter the database password.\n' >&2
        else
            printf '\n❌ Credentials rejected after 3 attempts. Check the database password; no SSH key was added.\n' >&2
            return $export_status
        end
    end
end
