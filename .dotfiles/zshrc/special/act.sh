#!/bin/zsh


function on_tab {
    act_ui
}


function act_ui {
    local input

    ZSH_HIGHLIGHT_REGEXP+=(
        '(?:^|[ \t])-\w+' fg=red
        '".*"' fg=yellow
        "'.*'" fg=yellow  
        " \w+" fg=green
        "\.\w+" fg=cyan
    )

    while :; do
        vared -p '%B%F{yellow}>%f%b ' -c input
        [[ -z $input || $input == 'q' ]] && break

        eval run_act $input
        echo

        print -s -- "$input"
        print -s -- " "
    done
}


function run_act {
    
    # handle day ----------------------------------------------------------------- #

    local start_day=$(date +%-d)
    if [[ $start_day != $(map -m act.start_day) ]]; then
        printf "\033]1337;ClearScrollback\a"
        echo "> $*" | to_color.sh yellow
        map -m set act.start_day "$start_day"
    fi

    # handle already running ----------------------------------------------------- #

    if map.sh -m -s act.running; then
        echo "[WARN] - Act is already running" | to_color.sh red
    fi

    # run ------------------------------------------------------------------------ #

    act "$@"

    # break reminder ------------------------------------------------------------- #

    { 
        if is_home && ! s_or 'head' 'travel' 'stiff' 'today.done.detach' && [[ $(map.sh streaks.gym 0) -ge 3 ]]; then
            echo 'home gym'  

        elif [[ $activity_name == "main" ]] && is_home --guess-yes; then
            echo $reminder_1
        fi 
    } | to_color.sh green
}


function handle_activity_presets {
    if [[ $activity_project != '.'* ]]; then
        return 0
    fi

    if [[ $activity_project == '.b' ]]; then
        activity_project='non-activity'
        [[ -z $activity_name ]] && activity_name='break'

        $activity_duration_overridden || activity_max_duration='15:00'
        echo 'Medd during' | to_color.sh cyan

    elif [[ $activity_project == '.medd' ]]; then
        activity_project='mind'
        activity_name='medd'
        do_meditation

    elif [[ $activity_project == '.walk' ]]; then
        activity_project='exor'
        activity_name='walk'
        ask 'cort 2.5?' yellow && a 'cort 2.5'

    # project mixed --------------------------------------------------------------- #

    elif [[ $activity_project == '.tv' ]]; then
      activity_project='mixed'
      [[ -z $activity_name ]] && activity_name='watch'
      echo 'Msg' | to_color.sh cyan

    elif [[ $activity_project == '.mv' ]]; then
      activity_project='mixed'
      [[ -z $activity_name ]] && activity_name='travel'
      map.sh -s s.fog && echo 'Process thoughts' | to_color.sh cyan
      map.sh -s s.stiff && echo 'Msg' | to_color.sh cyan

      # obc -F ACT 'travel'

    elif [[ $activity_project == '.read' ]]; then
        activity_project='mixed'
        [[ -z $activity_name ]] && activity_name='read'
        echo 'Floss' | to_color.sh cyan

    # calls and returns ---------------------------------------------------------- #

    elif [[ $activity_project == '.exor' ]]; then
        exor
        return 1

    elif [[ $activity_project == '.shower' ]]; then
        shower --from-act
        ! s_or "with" && a "process 20"
        return 1

    elif [[ $activity_project == '.eat' ]]; then
        eat --from-act -m "$activity_name"
        return 1
    else
        echo 'Invalid variable' | to_color.sh red >&2
    fi
}

# ==================== ACTIVITY FUNCTIONS ==================== #

function do_meditation {
    if ! is_home --guess-yes; then
        return
    fi

    if map.sh -s today.done.bedtime; then
        local medds_content=$(obc -T medds -f sleep)
    else
        local medds_content=$(obc -T medds)
    fi
    echo "$medds_content" | head -n 5 | to_color.sh cyan
    echo
}
