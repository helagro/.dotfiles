MY_SCRIPTS="$HOME/.dotfiles/scripts"

# =================================== DELAY ================================== #

if [ $# -eq 0 ]; then
    echo "Waiting..."
    sleep 45
fi

# =================================== MAIN =================================== #

{
    echo "\n\n ========================== RUNNING on_login.sh ==========================\n"

    # state ---------------------------------------------------------------------- #

    $MY_SCRIPTS/path/state/map.sh set today.done.boot 1 2>&1 

    # ------------------------- ARCHIVER ------------------------- #

    echo "\n----------------- archiver" 
    $HOME/Documents/archiver-go/build/macOS 2>&1 

    # ------------------------- APP LIST ------------------------- #

    echo "\n----------------- list_app"
    cd "$MY_SCRIPTS/lang/shell" && ./list_app.sh 2>&1

    # ------------------------ BREW STUFF ------------------------ #

    brew cleanup 2>&1
} | $MY_SCRIPTS/path/log.sh -stof on_login

