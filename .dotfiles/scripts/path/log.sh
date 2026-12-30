#!/bin/zsh

set -- $($HOME/.dotfiles/scripts/lang/shell/expand_args.sh "$@")

do_output=false
do_output_input=true
do_stdin=false
do_read=false
include_timestamp=false
file_name=""

# ================================ PARSE INPUT =============================== #

while [[ $# -gt 0 ]]; do
    case "$1" in
    -o | --output)
        do_output=true
        shift 1
        ;;
    -O | --output-input)
        do_output=true
        do_output_input=true
        shift 1
        ;;
    -s | --stdin)
        do_stdin=true
        shift 1
        ;;
    -t | --timestamp)
        include_timestamp=true
        shift 1
        ;;
    -f | --file)
        if [[ $# -lt 2 ]]; then echo "Missing argument for $1" >&2; exit 1; fi
        file_name="$2"
        shift 2
        ;;
    -r | --read)
        do_read=true
        shift 1
        ;;
    -R)
        do_read=true
        if [[ $# -lt 2 ]]; then echo "Missing argument for $1" >&2; exit 1; fi
        file_name="$2"
        shift 2
        ;;
    -l | --list)
        ls -1 "$HOME/.dotfiles/logs"
        exit 0
        ;;
    -h | --help)
        printf 'Usage: log.sh [options...]  <log content>\n'
        printf " %-3s %-20s %s\n" "-o" "--output" "Output to stdout"
        printf " %-3s %-20s %s\n" "-s" "--stdin" "Read from stdin"
        printf " %-3s %-20s %s\n" "-h" "--help" "Show this help message"
        exit 0
        ;;
    *) break ;;
    esac
done

# ================================ SETUP FILE =============================== #

if [[ -z "$file_name" ]]; then
    echo "Missing file name" >&2
    exit 1
fi
file_path="$HOME/.dotfiles/logs/$file_name.log"

if [[ ! -e "$file_path" ]]; then
    if $do_read; then
        echo "File not found" >&2
        exit 1
    fi

    touch "$file_path"
fi

# ================================ TRIM LOG FILE ================================ #

log_size=$(wc -l $file_path | awk '{print $1}')
excess=$(expr $log_size - 1000)

if [ $excess -gt 0 ]; then
    del_amt=$(expr $excess + 500)
    sed -i.bak "1,${del_amt}d" "$file_path" && rm "$file_path.bak"
fi

# ================================ HANDLE LOG ================================ #

timestamp=$(date -Iseconds)

if $do_stdin; then
    if $do_output && ! $do_output_input; then
        printf "$timestamp - " | tee -a $file_path
    else
        printf "$timestamp - " >>$file_path
    fi

    if $do_output; then
        cat | tee -a $file_path
    else
        cat >>$file_path
    fi
elif [[ -n "$*" ]]; then
    if $include_timestamp; then
        new_content="$timestamp - $*"
    else
        new_content="$*"
    fi

    echo "$new_content" >>$file_path
    if $do_output; then
        echo "$new_content"
    fi
fi

if $do_read; then
    rat.sh --no-pager $file_path
fi
