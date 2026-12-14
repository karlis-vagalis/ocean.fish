function zellij --description "Attach to or create the default Zellij session when called without arguments"
    if test (count $argv) -eq 0
        command zellij attach --create default
    else
        command zellij $argv
    end
end
