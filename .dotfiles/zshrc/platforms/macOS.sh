#!/bin/zsh

# ------------------------- OTHER ------------------------ #

export PATH="/Users/h/Library/Python/3.9/bin:$PATH"
export PATH="$HOME/.rbenv/bin:$PATH"
export PATH=$PATH:$HOME/go/bin

if command -v rbenv &>/dev/null; then
    eval "$(rbenv init -)"
fi

# ----------------------- OTHER ALIASES ---------------------- #

alias archive="$HOME/Documents/archiver-go/build/macOS"
alias wifi="networksetup -setairportpower en0" # ARG - on/off
alias is_sprint="loc is-running | jq '.is_running'"

alias tg="toggl"
alias tgc="toggl current | grep -vE 'Workspace|ID'"

# ------------------------- OTHER FUNCTIONS ------------------------ #

function vi { nvim "$@"; }

function beep {
    local vol=0.7
    [[ -n $1 ]] && vol=$1

    local sound="Purr"
    [[ -n $2 ]] && sound=$2

    (sox -v $vol "/System/Library/Sounds/$sound.aiff" -d >/dev/null 2>&1 & )
}

# Show the app list and reinstall note
function reinstall {
    cd "$MY_SCRIPTS/lang/shell" && ./list_app.sh
    ob reinstall
}

# Open the look_away config for editing
function breake {
    local config_path=$(look_away --config-path)
    if [ -z "$config_path" ]; then
        config_path="$HOME/Library/Application Support/look_away/config.yaml"
    fi

    vi "$config_path"
}

# Run the going-to-lecture routine
function lect {
    [[ $* != *'-T'* ]] && theme 0
    [[ $* != *'-M'* ]] && osascript -e 'set volume with output muted'

    # Misc
    ( a.sh 'plan return #b' & )
    [[ $* != *'-s'* ]] && open 'obsidian://open?file=p%2Flect'
    map.sh set today.done.lect 1
}


function theme {
    local new_mode=$1

    if [ -z "$new_mode" ]; then
        new_mode='not dark mode'
    fi

    osascript -e "
        tell application \"System Events\"
            tell appearance preferences
                set dark mode to $new_mode
            end tell
        end tell
    "

    if $is_red_tab; then
        printf "\033]10;rgb:ff/30/30\007"
    fi
}

# Clear the screen
function on_tab {
    clr
}

# ---------------------- APPLE SHORTCUTS --------------------- #

function short {
    local do_silent=false
    local skip_newline=false
    local multiline_output=false

    while [[ $# -gt 0 ]]; do
        case "$1" in
        -s | --silent)
            do_silent=true
            shift 1
            ;;
        -N | --no-newline)
            skip_newline=true
            shift 1
            ;;
        -m | --multiline-output)
            multiline_output=true
            shift 1
            ;;
        *)
            break
            ;;
        esac
    done

    output=$(
        if $skip_newline; then
            printf "$2" | shortcuts run "$1" --output-type public.plain-text
        else
            echo "$2" | shortcuts run "$1" --output-type public.plain-text
        fi
    )

    if ! $do_silent; then
        if $multiline_output; then
            echo "$output"
        else
            echo "$output" | tr -d '\n'
            echo
        fi
    fi

    if [[ $? -ne 0 ]]; then
        echo "Failure when running: $1 $2"
        return 1
    fi
}

# Toggle screen inversion
function inv {
    if [[ $1 == "1" ]]; then
        1="on"
    fi

    short invert $1
}

function info {
    short -m -N day "$1" | \
        grep -Ev 'full_detach|stable_on_or_off|latest_dinner' | \
        awk '!seen[$0]++' | \
        to_color.sh blue
        
    echo

    tdis
}

# -------------------------- TIMING -------------------------- #

alias timer="short -s timer"

# sw moved to zshrc/sys/activity.sh (portable, with Linux fallback)
