function diff --description "Watch Git changes in diffnav, or run the standard diff with arguments"
    if set -q argv[1]
        command diff $argv
    else
        command diffnav --unified --watch --watch-cmd 'git diff HEAD'
    end
end
