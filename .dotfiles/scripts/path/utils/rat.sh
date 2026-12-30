#!/bin/zsh

# cat fallback that strips bat-style flags
function my_cat {
    set -- $("$HOME/.dotfiles/scripts/lang/shell/expand_args.sh" $*)

    while [[ $# -gt 0 ]]; do
        case "$1" in
        -p | -P | -- | --color=always | --style=* | --paging=* | --theme=* | --no-pager)
            shift 
            ;;
        -l | --file-name)
            shift 2 
            ;;
        *)
            break 
            ;;
        esac
    done

    cat "$@"
}

if $is_red_tab; then
    my_cat "$@"
else
    if command -v bat >/dev/null 2>&1; then
        bat "$@" --theme=ansi
    elif command -v batcat >/dev/null 2>&1; then
        batcat "$@" --theme=ansi
    else
        my_cat "$@"
    fi
fi

