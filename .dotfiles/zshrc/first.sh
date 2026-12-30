#!/bin/zsh

# variables ------------------------------------------------------------------ #

export MY_SCRIPTS="$HOME/.dotfiles/scripts"
export LOCAL_SERVER_IP="192.168.0.198" # "192.168.3.46"
export chore_reminder="medd during"
export is_red_tab=false

ash="$HOME/.dotfiles/zshrc/secret/a.sh"

# -------------------------- ALIASES ------------------------- #

alias is_dark='[[ $(defaults read -g AppleInterfaceStyle 2>/dev/null) == "Dark" ]]'
alias gpt4="aichat -s -m openai:gpt-4o"
alias rand="$MY_SCRIPTS/lang/shell/rand.sh"

alias is_summery='test "$(date +%m)" -ge 5 -a "$(date +%m)" -le 9'
alias is_wintery='test "$(date +%m)" -ge 11 -o "$(date +%m)" -le 2'

# ---------------------------- ZSH --------------------------- #

autoload -Uz compinit
compinit

setopt HIST_IGNORE_ALL_DUPS # Remove old duplicate commands from history
setopt HIST_IGNORE_DUPS     # Remove new duplicate commands from history
setopt HIST_IGNORE_SPACE    # Remove commands starting with space from history, useful for secrets

HISTSIZE=10000
SAVEHIST=20000

# =================================== STATE ================================== #

# Check that all named states are true
function s_and {
    while [[ $# -gt 0 ]]; do
        if [[ $1 == *.* ]]; then 
            map.sh -s "$1" || return 1
        else
            map.sh -s "s.$1" || return 1 
        fi
        
        shift 1
    done
}

# Check that any named state is true
function s_or {
    while [[ $# -gt 0 ]]; do
        if [[ $1 == *.* ]]; then
            map.sh -s "$1" && return 0
        else
            map.sh -s "s.$1" && return 0
        fi
        shift 1
    done
    return 1
}

# ==================================== LOC =================================== #

alias loccb="loc p chill && sleep 0.3 && loc dev eve lvl 15"
alias roofl="loc dev roof lvl"

# Set the darkish local lighting preset
function locdb {
    loc p darkish
    sleep 0.3
    ( loc dev eve lvl 15 & )

    if is_day && map.sh -s s.bright; then
        ({
            sleep 0.5
            loc 'dev/plant?a=off' 
        }&)
    fi
}

# Send a request to the local server
function loc {
    local do_new_line=true
    local do_silent=false
    local timeout=2
    local port=8004
    local is_health=false
    local max_time=15

    while [[ $# -gt 0 ]]; do
        case "$1" in
        -n | --no-new-line)
            do_new_line=false
            shift 1
            ;;
        -S | --not-silent)
            do_silent=false
            shift 1
            ;;
        -s | --silent)
            do_silent=true
            shift 1
            ;;
        -t | --timeout)
            if [[ $# -lt 2 ]]; then echo "Missing argument for $1" >&2; return 1; fi
            timeout="$2"
            shift 2
            ;;
        -c | --cpp)
            port=8008
            shift 1
            ;;
        --health)
            is_health=true
            shift 1
            ;;
        *)
            break
            ;;
        esac
    done

    local params="${(j:/:)@}"
    if $is_health; then
        params="health"
        max_time=1
    fi

    local result

    if ! result=$(curl -sS --connect-timeout "$timeout" --max-time "$max_time" "$LOCAL_SERVER_IP:$port/$params"); then
        result='{"error": "Could not connect to local server"}'
        return 1
    fi

    if $do_silent || [[ $result == "ok" ]]; then
        return 0
    fi

    if $do_new_line; then
        echo "$result" | rat.sh -pPl "json"
    else
        echo -n "$result" | rat.sh -pPl "json"
    fi
}

# ================================== GENERAL ================================= #

function ssid { 
    local uname=$(uname)

    if [[ $uname == 'Darwin' ]]; then
        ipconfig getsummary en0 | awk -F' : ' '/ SSID : / {print $2}'; 
    else
        echo 'NULL'
    fi
}

function clear_if_newday {
    local view_name="$1"

    if ! map.sh -m -s "today.cleared.$1"; then
        printf "\033]1337;ClearScrollback\a"
        map.sh -m set "today.cleared.$1" true
    fi
}

# Show a function definition
function fun {
    {
        printf '# '
        whence -v "$@"
        functions "$@"
    } | rat.sh -l zsh -p --color=always --style=plain --paging=never
}

function ping_once {
    # -t is timeout on macOS but TTL on Linux; Linux timeout is -W (seconds)
    if [[ $(uname) == 'Darwin' ]]; then
        ping -c1 -t1 "$1" &>/dev/null
    else
        ping -c1 -W1 "$1" &>/dev/null
    fi
}

function is_online {
    is_home --not-offline || ping_once 8.8.8.8
}

function day {
    if [[ -z "$1" ]]; then
        date +'%Y-%m-%d'
        return
    fi

    if [[ $(uname) == 'Darwin' ]]; then
        if [[ "$1" == *-* ]]; then
            date -v"$1"d +"%Y-%m-%d"
        else
            date -v+"$1"d +"%Y-%m-%d"
        fi
    else
        date -d "$1 days" +"%Y-%m-%d"
    fi
}

function is_home {
    if [[ $* != *'--not-offline' && $(uname) == 'Darwin' ]]; then
        # By charger
        ioreg -rn AppleSmartBattery | grep 'C4H10860C7VLV74AS' &>/dev/null
        if [ $? -eq 0 ]; then
            return 0
        fi
    fi

    local ssid=$(ssid)
    if [[ $ssid == 'LimitedFolklore' || $ssid == 'suitcase_is_back' ]]; then
        return 0
    fi

    if [[ $* == *'--guess-yes'* ]]; then
        ! is_online
        return $?
    else
        return 1
    fi
}

function red_mode {
    if [[ $1 == '1' ]]; then
        printf "\033]10;rgb:ff/30/30\007"
        [[ -z $2 || $2 != 0 ]] && short -s filter 1

        ZSH_HIGHLIGHT_REGEXP=()
    else
        $is_red_tab || printf "\033]110\007"
        [[ -z $2 || $2 != 0 ]] && short -s filter 0

        ZSH_HIGHLIGHT_REGEXP=(
            '(?<!^ )\$[a-zA-Z0-9_][a-zA-Z0-9_]*' fg=cyan
            '[ \t]-*[0-9]+(\.[0-9]+)*(?=([ \t]|$|\)))' fg=blue
        )
    fi
}

