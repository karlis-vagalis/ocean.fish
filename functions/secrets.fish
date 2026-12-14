function secrets --description "Run a command with a named SOPS environment profile"
    if test (count $argv) -lt 1
        echo "Usage: secrets PROFILE [ARG...]" >&2
        return 2
    end

    set -l profile $argv[1]
    if functions -q -- "$profile"
        # Fish aliases are functions. Load the selected definition after SOPS decrypts.
        set -lx __ocean_secrets_function (functions -- "$profile" | string collect)
        sops_profile run "$profile" (status fish-path) --no-config -c '
            set -l definition $__ocean_secrets_function
            set -e __ocean_secrets_function
            builtin eval "$definition"; or exit
            $argv[1] $argv[2..-1]
        ' -- "$profile" $argv[2..-1]
        return $status
    end

    set -l command_path (command -s -- "$profile")
    if test -z "$command_path"
        echo "No Fish function or executable named '$profile' found." >&2
        return 127
    end
    sops_profile run "$profile" "$command_path" $argv[2..-1]
end
