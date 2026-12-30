#!/bin/zsh

export PATH="$PATH:/Applications/Obsidian.app/Contents/MacOS"

# ------------------------- VARIABLES ------------------------ #
export GPG_TTY=$(tty)
export FZF_DEFAULT_OPTS="--ansi --no-sort --layout=reverse-list"

export DOC="$HOME/Documents"
export DEV="$HOME/Developer"
export VAULT="$HOME/vault"
export CLOUD="$HOME/Library/Mobile Documents/com~apple~CloudDocs"

# ---------------------------- ZSH SETTINGS --------------------------- #

setopt autopushd
setopt extended_glob
export LANG=en_US.UTF-8

ZSH_HIGHLIGHT_HIGHLIGHTERS+=(regexp main)

setopt RE_MATCH_PCRE
typeset -A ZSH_HIGHLIGHT_REGEXP

# ------------------------- UNCATEGORISED ALIASES ------------------------ #

alias st="python3 $MY_SCRIPTS/lang/python/st.py"
alias lines="grep -v '^$' | wc -l | tr -d '[:space:]' && echo"

# ------------------ UNCATEGORISED FUNCTIONS ----------------- #

function ask {
    [[ $audio == 1 && $_extra == 1 ]] && beep $beep_volume frog 

    local prompt="$1 (y/N): "
    local color="$2"

    if [[ -n $color ]]; then
        echo -n "$prompt" | to_color.sh $color
    else
        echo -n "$prompt"
    fi
    
    read response
    [[ "$response" =~ ^[Yy]$ ]]
}

# Calculator via qalc
function c {
    if [[ -n $* ]]; then
        qalc -t "$*"
    else
        qalc
    fi
}

function clr {
    local cols=$(tput cols)
    printf '%*s' $cols | tr ' ' '='

    echo "\n"
    clear
}

# Counter function, used by other things
function cnt {
    local cnt_file="$HOME/.dotfiles/tmp/cnt.txt"
    local lock_dir="$HOME/.dotfiles/tmp/cnt.lock"
    local tries=0

    while ! mkdir "$lock_dir" 2>/dev/null; do
        ((tries += 1))
        [[ $tries -ge 500 ]] && break
        sleep 0.01
    done

    if [[ -e "$cnt_file" ]]; then
        local cnt=$(cat "$cnt_file")
    else
        local cnt=0
    fi
    [[ $cnt == <-> ]] || cnt=0

    echo $cnt
    echo -n $((cnt + 1)) >"$cnt_file"

    rmdir "$lock_dir" 2>/dev/null
}


# Open a project, file or dotfile, cloning from GitHub if needed
function e {
    local do_read=false
    local do_list=false

    while [[ $# -gt 0 ]]; do
        case "$1" in
            (-r | --read) 
                do_read=true
                shift ;;
            (-l | --list) 
                do_list=true
                shift ;;
            (*) break
        esac
    done

    ! $do_read && command -v e_checks &>/dev/null && { e_checks "$1" || return 1; }

    if ! map.sh -s "today.done.e.${(j: :)@//.//}"; then
        map.sh set "today.done.e.${(j: :)@//.//}" true
        ! $do_read && ! $do_list && a "#done @e $*"
    fi

    if [ -d "$DEV/$1" ]; then
        code "$DEV/$1"
    elif [ -d "$DOC/$1" ]; then
        code "$DOC/$1"
    elif [ -d "$1" ]; then
        code "$1"
    elif [[ -e "$*" ]]; then
        if $do_read; then
            rat.sh "$*"
        else
            vi "$*"
        fi
        return 0
    elif ls $HOME/.dotfiles/**/$* 2>&1 >/dev/null; then
        if $do_read; then
            rat.sh $HOME/.dotfiles/**/$*
        elif $do_list; then
            ls $HOME/.dotfiles/**/$*
        else
            vi $HOME/.dotfiles/**/$*
        fi
        return 0
    else
        gclone $1

        if [ $? -eq 0 ]; then
            code "$DEV/$1"
        else
            return 1
        fi
    fi

    if [ $# -ge 2 ]; then
        shift
        local e_flags=()
        $do_read && e_flags+=(-r)
        $do_list && e_flags+=(-l)
        e $e_flags "$@"
    fi
}

function e_completion {
    _files -W $DEV
    _files -W $DOC
}

compdef e_completion e


# Convert a duration to minutes
function hm { 
    is_output=$(python3 $MY_SCRIPTS/lang/python/hm.py "$@")
    echo "$is_output" | rat.sh -pPl "json"
}


function indent {
    local prefix="${1:-    }"  # default: 4 spaces
    sed "s/^/${prefix}/"
}


function pass {
    local do_copy=false

    if [[ $1 == "-c" ]]; then
        do_copy=true
        shift
    fi

    local passw
    passw=$(op item get "$@" --reveal --fields password) || return 1
    [[ -n $passw ]] || return 1
    printf '%s\n' "$passw"

    if $do_copy; then
        printf '%s' "$passw" | pbcopy
    fi
}


function tab {
    cd "$HOME/.dotfiles/config/tabs/$1"

    if [[ -z $2 ]]; then
        exec zsh -ic 'on_tab; exec zsh'
    fi
}


function talk {
    local save=false do_play=false do_pause=false
    local arg
    for arg in "$@"; do
        case "$arg" in
            (-s) save=true ;;
            (-p) do_play=true ;;
            (-P) do_pause=true ;;
        esac
    done

    if $save; then
        local folder="$HOME/Library/Mobile Documents/com~apple~CloudDocs/media"
    else
        local folder="$HOME/Desktop"
    fi

    local text
    read -r -d '' text

    # process text ----------------------------------------------- #

    text=$(
        echo "$text" |
            sed -E 's/\[([0-9]| e|,)+\]//g' |
            sed -E 's/\([0-9]+\)//g' |
            sed -E 's/\([0-9]+\)//g; s/[`_]//g' |
            tr -s '[:space:]' |
            sed -E 's/\(s\)/s/g' |
            sed 's/[^[:alnum:][:punct:][:space:]]//g'
    )

    if [[ -z ${text//[[:space:]]/} ]]; then
        echo "talk: no text" >&2
        return 1
    fi

    # prepare running -------------------------------------------- #

    local chunk_size=4000
    local text_length=${#text}
    local start=1
    local files=()
    local file_name=""

    # record in chunks ------------------------------------------- #

    while ((start <= text_length)); do
        local chunk="${text[start, start + chunk_size - 1]}"

        file_name="$folder/tmp_$(cnt | tr -d '[:space:]').mp3"
        if ! echo "$chunk" | gosling - "$file_name" -r 1.2; then
            echo "talk: gosling failed" >&2
            return 1
        fi
        files+=("$file_name")
        ((start += chunk_size))
        sleep 0.5
    done

    # combine chunks --------------------------------------------- #

    file_name="$folder/$(cnt | tr -d '[:space:]').mp3"
    if ! cat "${files[@]}" >"$file_name"; then
        echo "talk: combining chunks failed" >&2
        return 1
    fi
    rm "${files[@]}"

    if $do_play; then
        mpv --msg-level=all=error,statusline=status "$file_name"
    elif $do_pause; then
        mpv --msg-level=all=error,statusline=status --pause "$file_name"
    else
        open "$file_name"
    fi
}


function weather {
    local layout="2"

    if [[ "$1" == "-l" ]]; then
        if [[ $# -lt 2 ]]; then echo "Missing argument for $1" >&2; return 1; fi
        layout="$2"
        shift 2
    fi

    curl -s --max-time 4 "wttr.in$1?${layout}AMnQ$2"
}


function yadm_enc {
    echo -n "" | pbcopy

    if ! pass -c yadm >/dev/null 2>&1; then
        return 1
    fi

    if [[ $(pbpaste | wc -c) -lt 16 ]]; then
        echo "Password too short"
        return 1
    fi

    if ! yadm encrypt; then
        echo -n "" | pbcopy
        return 1
    fi

    pbpaste

    echo -n "" | pbcopy
}


# ---------------------------- GIT --------------------------- #

alias gaa="git add ."      # Git Add All
alias gcm="git commit -m " # Git Commit Message
alias gsw="git switch "    # Git Switch

function gclone { git clone "git@github.com:helagro/$1.git" $DEV/$1; }      # Git Clone
function gi { curl -s https://www.toptal.com/developers/gitignore/api/$@; } # Git Ignore
function yq { yadm add -u && yadm commit -m "$*" && yadm push; }            # Yadm Quick
function gqa { gaa && git commit --amend && git push -f; }                  # Git Quick Amend

# Git Quick
function gq { 
    gql "$*" 
    read -q "?Press enter to push..."
    git push
}

# Git Quick Local
function gql {
    local commit_message="$*"
    if [ -z "$commit_message" ]; then
        local commit_message="Unspecified"
    fi

    git add .
    git commit -m "$commit_message"
}

# Git Delete Branch
function gdelbra {
    git branch -d "$1"
    git push origin --delete "$1"
}

function repo {
    local url=$(git config --get remote.origin.url)
    local url=$(echo $url | sed 's/git@github.com:/https:\/\/github.com\//g')
    open $url
}

# later ---------------------------------------------------------------------- #

alias latery="latero 'youtube.com/results?search_query='"

function later { python3 $HOME/.dotfiles/scripts/lang/python/later.py "$@"; }
function _later_completions {
    _arguments '*:command:_command_names'
}
compdef _later_completions later

# Queue adding a task for later
function latera { later "a \"$*\""; }

# Queue opening a URL for later
function latero {
    local url="$*"
    if [[ $url != http* ]]; then
        url="https://$url"
    fi

    later "open \"$url\""
}
# --------------------------- DATES -------------------------- #

function year_day {
    local this_year_day=$(date +%j)

    if [ -z "$1" ]; then
        echo $this_year_day
    else
        echo $((this_year_day + $1 * 365))
    fi

}
