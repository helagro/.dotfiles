#!/bin/zsh

dawn_start='04:00'
day_start='12:00'
eve_start='18:00'
eve_end='01:00'

alias glo="tl.sh"
alias map="map.sh"

# ================================= FUNCTIONS ================================ #

function is_dawn { in_window.sh $dawn_start $day_start; }
function is_day { in_window.sh $day_start $eve_start; }
function is_eve { in_window.sh $eve_start $eve_end; }


function has_headphones {
    if [[ $(uname) != "Darwin" ]]; then
        return 1
    fi

    system_profiler SPBluetoothDataType | grep -B 99 'Not Connected:' | grep -Eq 'AirPods|Galaxy Buds|Henkes Hörlurar'
}


# Read piped lines aloud one at a time
function blind {
    local input=$(cat)
    local lines=("${(@f)input}")   # split on newlines
    local line_nr=1

    while true; do
        say -v samantha -r 270 -- "${lines[$line_nr]}"

        printf "(n)ext (p)revious (c)urrent (q)uit: " > /dev/tty
        read -k 1 choice </dev/tty
        echo >/dev/tty

        case "$choice" in
            n)
                line_nr=$((line_nr + 1))
            ;;
            p)
                line_nr=$((line_nr - 1))
            ;;
            q)
                break
            ;;
        esac
    done
}


# Git-add a vault note
function addo {
    pushd $VAULT > /dev/null
    git add "$1.md"
    popd > /dev/null
}


# Edit the activity table in config, optionally deploying
function ect {
    pushd $DEV/config > /dev/null
    vd public/server-app/act.tsv
    ask "Deploy to Firebase?" && firebase deploy
    popd > /dev/null
}


function dnd {
    if [[ $(uname) != 'Darwin' ]]; then
        return 1
    fi

    local mode do_phone=false do_wifi=false
    local was_on=$(map misc.is_dnd_on)

    while [[ $# -gt 0 ]]; do
        case "$1" in
        -p | --phone)
            do_phone=true
            shift 1
            ;;
        -w | --wifi)
            do_wifi=true
            shift 1
            ;;
        -f | --focus)
            if [[ $# -lt 2 ]]; then echo "Missing argument for $1" >&2; return 1; fi
            short -s focus "$2"
            sleep 2
            shift 2
            ;;
        *)
            mode="$1"
            shift 1
            ;;
        esac
    done

    if [[ ! -e /opt/homebrew/etc/blocky/config.yml ]]; then
        ln -s $HOME/.dotfiles/config/blocky.yml /opt/homebrew/etc/blocky/config.yml
    fi

    if [[ $mode == $was_on ]]; then
        return
    fi
    
    if [[ -z $mode ]]; then
        mode=$((1 - $was_on))
    fi

    if [[ $mode == 1 ]]; then
        if $do_phone; then
            short -s phondo 'flight mode'
            sleep 2
        fi

        if $do_wifi; then
            wifi off
        fi

        { 
            echo "block drop out quick from any to 17.0.0.0/8" | sudo pfctl -ef -
            sudo networksetup -setdnsservers Wi-Fi 127.0.0.1
            brew services restart blocky
        } >/dev/null 2>&1
        
        map.sh set misc.is_dnd_on 1
    else
        if $do_wifi; then
            wifi on
        fi

        {
            sudo pfctl -d
            sudo networksetup -setdnsservers Wi-Fi "Empty"
            brew services stop blocky
        } >/dev/null 2>&1

        map.sh set misc.is_dnd_on 0
    fi
}


# NOTE - Used by obsidian-extension
function exit_if_empty {
    local input=$(tee /dev/tty)

    if [[ -z "$input" ]]; then
        exit 0
    fi
}

