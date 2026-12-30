#!/bin/zsh

alias td="todoist"
alias tdl="tdl.sh"
alias tdi="tdl '(tod|od|p1)'"

alias tds='(td s &)'
alias tdis='td s ; tdi'
alias tdls='td s ; tdl'


# Add a task or open the task entry UI
function a {
    if [ -z "$*" ]; then  # If no arguments passed
        if [ -t 0 ]; then # If terminal
            a_ui
        else # If piped
            # Read lines from pipe
            while read -r line; do
                line=$(echo "$line" | sed -e 's/^- \[ \] //' -e 's/^- //') # Remove checkboxes
                a "$line"
            done
        fi
    else # If arguments passed
        ({
            if command -v a.sh >/dev/null 2>&1; then
                nohup a.sh "$*" &>/dev/null &
            else
                echo "FAILED TO ADD: '$*' - a.sh not found"
            fi
        }&)
    fi
}


# Close Todoist tasks
function tdc {
    is_online
    local is_online_exit_code=$?
    if [[ $is_online_exit_code != 0 ]]; then
        echo "[OFFLINE]"
    fi

    for arg in "$@"; do # For every arg
        for id in ${(z)arg}; do # For every id in the arg
            if [[ ${#id} -le 3 ]]; then # If provided tdl index instead
                cat "$HOME/.dotfiles/tmp/tdl.txt" | while IFS= read -r line; do
                    if [[ $line == "($id)"* ]]; then # If tdl line matches
                        id=$(echo "$line" | awk '{print $2}')
                        log.sh -tof tdc "$line" | rat.sh --plain -l log
                        break
                    fi
                done
            fi

            if [[ $is_online_exit_code == 0 ]]; then # If is online
                if command -v todoist >/dev/null 2>&1; then
                    (nohup todoist c "$id" >/dev/null 2>&1 &)
                else
                    curl -sX POST "https://api.todoist.com/rest/v2/tasks/$id/close" \
                        -H "Authorization: Bearer $TODOIST_TOKEN"
                fi
            else # If is offline
                later "tdc \"$id\""
            fi
        done
    done
}