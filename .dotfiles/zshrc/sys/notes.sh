#!/bin/zsh

function sleeper {
    obc sleeper "$@" | state_switch.sh | grep -v "^$" | rat.sh -p -l markdown
}


function do_now {
    set -- $($MY_SCRIPTS/lang/shell/expand_args.sh $*)

    local do_write=false
    local do_add=true

    while [[ $# -gt 0 ]]; do
        case "$1" in
        -h | --help)
            echo "Usage: do_now [-w] <file_name>"
            echo "  -w: Overwrite the contents following '----'"
            return 0
            ;;
        -w | --write)
            do_write=true
            shift 1
            ;;
        -D | --do-not-add)
            do_add=false
            shift 1
            ;;
        *)
            local file_name="$VAULT/$1.md"
            shift
            ;;
        esac
    done

    if [[ ! -e "$file_name" ]]; then
        echo "$file_name does not exist"
        return 1
    fi

    local content
    content=$(cat "$file_name")

    if [[ $? -eq 0 ]]; then
        if $do_add; then
            local tasks=$(echo "$content" | awk '/----/ {found = NR; next} NR > found' | state_switch.sh)

            echo "$tasks" | a
            echo "$tasks"
        fi

        if $do_write; then
            echo "$content" | awk '/----/ {exit} {print}' >"$file_name"
            echo "----" >>"$file_name"
        fi
    else
        echo "Error reading file: $file_name"
        return 1
    fi
}


# Print a vault note with checklist filtering
function obc {
    local lang="markdown"
    local filter_args=()

    while [[ $# -gt 0 ]]; do
        case "$1" in
        -l | --list)
            lang="json"
            shift
            ;;
        -f | -F)
            if [[ $# -lt 2 ]]; then echo "Missing argument for $1" >&2; return 1; fi
            filter_args+=("$1" "$2")
            shift 2
            ;;
        -r | --raw | -s | --section | -T | --skip-tags)
            filter_args+=("$1")
            shift 1
            ;;
        *)
            local file="$1"
            shift
            ;;
        esac
    done

    ob --note-only "$file" | python3 "$MY_SCRIPTS/lang/python/ob_filter.py" $filter_args | \
        cat -s | \
        rat.sh -Pl "$lang" --file-name "$file"
}


# Day Length
function dale {
    local num='0'
    [[ -n $1 ]] && num="$1"
    cat | grep -F $(day $num) | lines
}


# Print a vault note via ob.sh
function ob {
    ob.sh "$@"
}
function _ob_completions {
    _files -W $VAULT
    _files -W $VAULT/i
    _files -W $VAULT/p
    _files -W $VAULT/tmp
}
compdef _ob_completions ob