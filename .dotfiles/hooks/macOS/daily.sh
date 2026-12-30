source "$HOME/.zshrc" || exit 1
setopt pipe_fail

function main {
    echo "\n\n ========================== RUNNING daily.sh ==========================\n"

    if [[ $(date +%u) -eq 7 ]]; then
        weekly 2>&1
    fi

    if [[ $(date +%d) -eq 1 ]]; then
        monthly 2>&1
    fi

    # tasks -------------------------------------------------------------------- #

    a "#tmp @todoist_dump $(todoist --csv l | base64)"

    # archiver
    echo "\n----------------- archiver"
    "$HOME/Documents/archiver-go/build/macOS" 2>&1

    # add tasks
    echo "\n----------------- add_day_tasks"
    do_now -w p/auto/day 2>&1
}

function weekly {
    echo "Running weekly tasks..."

    # Controlls length of lookaway log
    log.sh -f lookaway
    
    # Log weekly
    if map off; then
        a '#b weekly log'
    fi
    
    # List apps
    echo "\n----------------- list_app"
    cd "$MY_SCRIPTS/lang/shell" && ./list_app.sh 2>&1
}

function monthly {
    echo "Running monthly tasks..."
    a.sh '#x ============================== new month =============================='
}

# =================================== START ================================== #

main 2>&1 | log.sh -stof daily
