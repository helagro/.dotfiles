#!/bin/zsh

alias re_loc="git pull --rebase && clean && python src"
alias do_loc="cd $HOME/Developer/local-app/python_server && source /home/pi/.dotfiles/scripts/secret/local-app.env && source .venv/bin/activate && python ."
alias do_glo="cd $HOME/server-app && docker stack rm my_stack && clean && docker stack deploy -c docker-compose.yml my_stack"

# Prune all unused Docker data
function clean {
    docker system prune -a
}

function shout {
    if [ -n "$1" ]; then
        content="$1"
    else
        content=$(cat)
    fi

    if sudo -v &>/dev/null; then
        echo -n $content | sudo wall -n
    else
        echo -n $content | wall
    fi

}

# ------------------------- NO-OPS ------------------------ #
# Counterparts of the macOS-only helpers in platforms/macOS.sh, so
# unguarded callers get a no-op on Linux instead of command not found.

function short { :; }
function wifi { :; }
function theme { :; }
function beep { :; }
function timer { :; }
function vi { nvim "$@"; } # same as macOS.sh, just not defined there for Linux

function info {
    # No Shortcuts `day` calendar on Linux; keep the task list part.
    command -v tdis >/dev/null && tdis
    return 0
}
