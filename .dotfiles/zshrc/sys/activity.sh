#!/bin/zsh

function is_occupied {
    local current_activity=$(map.sh -m act.current)

    [[ $current_activity =~ "^(study|p1|mind)$" ]]
}


function act {

    # initializations ------------------------------------------------------------ #

    activity_name=""
    activity_project=''
    activity_max_duration="60:00"
    activity_duration_overridden=false

    local full_input="$*"
    local important_flag="-i"
    local do_dnd=true
    local print_start_date=true
    local do_live_tracking=true

    should_extra && local do_local=true || local do_local=false
    local should_block=true

    in_window.sh 7:00 $(map.sh routine.latest_dinner 20:00) && local is_day=true || local is_day=false

    # calc connectivity ---------------------------------------------------------- #
    
    if is_online; then
        local online=true
    else
        local online=false
        echo "[OFFLINE]" | to_color.sh red
    fi

    if ! $online || ! is_home; then
        local was_home=false

        activity_max_duration=""
        do_dnd=false
    else
        local was_home=true
    fi

    # process arguments ---------------------------------------------------------- #

    while [[ $# -gt 0 ]]; do
        case "$1" in
        -n | --name)
            if [[ $# -lt 2 ]]; then echo "Missing argument for $1" >&2; return 1; fi
            activity_name="$2"
            shift 2
            ;;
        -d | --duration)
            if [[ $# -lt 2 ]]; then echo "Missing argument for $1" >&2; return 1; fi
            activity_max_duration="$2:00"
            activity_duration_overridden=true
            shift 2
            ;;
        -D | --no-duration)
            activity_max_duration=""
            shift 1
            ;;
        -F | --skip-focus)
            do_dnd=false
            shift 1
            ;;
        -f | --focus)
            do_dnd=true
            shift 1
            ;;
        -S | --continue-after-duration)
            important_flag=""
            shift 1
            ;;
        -L | --skip-local)
            do_local=false
            shift 1
            ;;
        --skip-start-date-print)
            print_start_date=false
            shift 1
            ;;
        *)
            activity_project="$1"
            shift 1
            ;;
        esac
    done

    # print secondary info ------------------------------------------------------- #

    $was_home && act_extra "$activity_name" "$activity_project"

    # handle activity variables -------------------------------------------------- #
    
    if command -v handle_activity_presets >/dev/null 2>&1; then
        handle_activity_presets || return
    fi

    $print_start_date && { date +"%Y-%m-%d %H:%M:%S" | to_color.sh blue; }

    # handle specific projects ------------------------------------------------- #

    activity_name_tracking="$activity_name"

    if [[ $activity_project =~ "study|p1" ]]; then
        activity_name="main"
        activity_name_tracking="main"

        if [[ $activity_project == "p1" ]]; then
            should_extra -c && echo 'Medd during' | to_color.sh cyan
        fi

    elif [[ $activity_project == "sys" ]]; then
        activity_name_tracking="msys"

        if ! $activity_duration_overridden && ! map.sh -s ps.off; then
            echo "Custom duration required" | to_color.sh cyan
            return 1
        fi

        should_extra -c && echo 'Medd during' | to_color.sh cyan
        should_block=false

    elif [[ $activity_project =~ "exor|mind|mixed|social" ]]; then
        if ! $activity_duration_overridden; then
            activity_max_duration=''
        fi

    elif [[ $activity_project == "improve" ]]; then
        activity_max_duration=''
        should_block=false
        map.sh set today.done.improve true

    elif [[ -z $activity_project ]]; then
        activity_max_duration=''
        should_block=false
    fi

    # handle connectivity -------------------------------------------------------- #

    if $online; then
        # toggl
        if [[ -n $activity_name && $(map.sh -m act.current) =~ 'non-activity|exor' ]]; then
            ask "Override tracking $(map.sh -m act.current)?" yellow || do_live_tracking=false
        fi
        $do_live_tracking && { tgs "$activity_project" "$activity_name" || do_live_tracking=false; }

        # local app
        if $do_local && in_window.sh 7:00 $(map.sh routine.full_detach 21:30); then
            local start_param="?blocking=$($should_block && echo 1 || echo 0)"

            if s_or head eye stiff; then
                start_param="$start_param&alert_frequency=17"
            fi

            # call loc
            (
                loc "start$start_param" &
                if $is_day; then 
                    # [[ $activity_name == 'main' ]] && loc dev colored color work &
                    [[ $activity_name == 'improve' ]] && loc dev colored color 55ff55 &
                fi
            ) >/dev/null 2>&1
        fi
    fi

    # handle focus -------------------------------------------------------------- #

    if $was_home; then
        local prev_focus=$(short get_focus)
        [[ -n $prev_focus ]] && do_dnd=false
    fi

    # run activity --------------------------------------------------------------- #

    if $do_dnd; then
        if map.sh -s opt.reachable; then
            short -s focus less
        else
            short -s focus on
        fi
    fi

    if $do_live_tracking; then
        if [[ -n $activity_project ]]; then
            map.sh -m set act.current "$activity_project"
        else
            map.sh -m set act.current "no project"
        fi
    fi

    local start_time=$(date +%H:%M)
    sw $important_flag -a "$activity_name_tracking" "$activity_max_duration"

    local stop_time=$(date +%H:%M)
    a "#act ; $start_time TO $stop_time ; $activity_project > $activity_name ; $(time_diff.sh $start_time $stop_time)"
    # date +"%Y-%m-%d %H:%M:%S" | to_color.sh blue

    $do_dnd && short -s focus off

    # stop activity -------------------------------------------------------------- #

    $do_live_tracking && map.sh -m set act.current null

    if $online; then
        (
            $do_live_tracking && { toggl stop || later 'toggl stop'; }
            loc stop &
            $is_day && loc "dev colored color chill" &
        ) >/dev/null 2>&1
    fi

    # post activity -------------------------------------------------------------- #

    if [[ $activity_project == 'mixed' ]]; then
        local main
        vared -p '%B%F{yellow}Main minutes:%f%b ' -c main
        [[ -n $main ]] && a "main $main"
    
    elif [[ $activity_project == "social" ]]; then
        should_extra -c && echo 'Wash hands' | to_color.sh cyan
    fi
}


# Run or log a workout and track its duration
function exor {
    local workout_time=$(date +"%Y-%m-%d %H:%M")

    # Track old workouts
    local is_recent_workout=true
    if [[ $1 == "-o" ]]; then
        is_recent_workout=false
        shift

        # Workout time
        workout_time=""
        vared -p "Workout time (freeform): " -c workout_time
        [[ -z $workout_time ]] && return 1
    fi

    # handle workout types ------------------------------------------------------- #

    local cardio_types=("cardio" "floorball" "run" "badminton" "tennis" "bike")
    local type="$1"
    if [[ -z $type ]]; then
        vared -p "Workout type: " -c type
        [[ -z $type ]] && return 1
    fi

    [[ $type == *'home'* ]] && local is_exorita=true || local is_exorita=false
    [[ -n ${(M)cardio_types:#$type} ]] && local is_cardio=true || local is_cardio=false 
    [[ $type == *'run'* ]] && local is_run=true || local is_run=false
    [[ $type == *'gym'* ]] && local is_gym=true || local is_gym=false

    # track specifics ------------------------------------------------------------ #

    if $is_recent_workout; then
        
        # Track workout for times
        if in_window.sh 18:00 23:50; then
            a "gym_eve 1"
        elif in_window.sh 4:00 12:00; then
            a "gym_dawn 1"
        fi

        # Track cardio
        if $is_cardio; then
            if $is_recent_workout; then
                a "cardio 1"
            else
                a "$workout_time t cardio"
            fi

            echo "[tracked cardio]" | to_color.sh blue
        fi
    fi

    # take duration input -------------------------------------------------------- #

    local duration
    vared -p "Duration minutes (empty for start): " -c duration

    # run current workout -------------------------------------------------------- #

    if $is_recent_workout && [[ -z $duration ]]; then

        # Show warnings
        if map.sh -s s.low_sleep && in_window.sh 07:00 14:00; then
            echo "WARN - Workout when tired, consider afternoon energy" | to_color.sh magenta
        elif map.sh -s s.fam && ! map.sh -s ps.off; then
            echo "WARN - Workout when fam, consider energy" | to_color.sh magenta
        fi

        # Show relevant note
        local types_with_notes=("floorball" "tennis" "bike")
        if [[ -n ${(M)types_with_notes:#$type} ]]; then
            obc "$type"
        elif [[ $type == *"run"* ]]; then
            obc "running"
            ask 'Continue?' 'yellow'
        elif $is_gym; then
            if map.sh -s s.wk; then
                obc "gym prob"
            else
                obc "gym"
            fi
        fi
        
        # Setup env
        if $is_exorita; then
            (loc dev bath lvl 130 &>/dev/null &) 
        fi

        # Track and time
        local start_time=$(date +%s)
        act exor -n "exor - $type" -D
        local end_time=$(date +%s)

        # Set duration
        duration=$(( (end_time - start_time) / 60 ))
        vared -p "Duration minutes equation: " -c duration
        duration=$(echo "$duration" | bc)

        # Track time results    
        if $is_gym && ! map.sh -s ps.off; then
            if map.sh -s 'opt.track_decomp'; then
                local decomp
                vared -p "Decompress minutes: " -c decomp
                if [[ -n $decomp && $decomp -gt 0 ]]; then
                    a "decomp $decomp"
                fi
            fi

            local main
            vared -p "Main minutes: " -c main
            if [[ -n $main && $main -gt 0 ]]; then
                a "main $main"
            fi
        fi

        # Restore physical environment
        if $is_exorita; then
            ({
                loc dev bath lvl 30
                sleep 0.5
                loc t bath
            }&) &>/dev/null
        fi

        # Print reminders
        is_home && ! $is_exorita && ! $is_run && echo "Wash hands"
        echo "Upper pmr"
    fi

    # handle duration ------------------------------------------------------------ #

    if [[ -z $duration || $duration -lt 5 ]]; then
        echo "Invalid duration"
        return 1
    elif [[ $duration -gt 25 ]]; then
        map.sh set today.done.gym true
    fi

    # final tracking -------------------------------------------------------------- #

    if $is_recent_workout; then
        a "c gym"
        a "#xord $type ; $duration"
        a "workouts_min $duration ; workouts 1"
        map.sh set today.done.gym true

        # Track leg day
        if [[ "$type" == *"leg"* && $duration -ge 20 ]]; then
            a 't leg_day'
            map.sh set s.leg_day true
        fi
    else
        a "$workout_time c gym"
        a "$workout_time #xord $type ; $duration"
        a "$workout_time workouts_min $duration ; workouts 1"
    fi
}


# Guided progressive muscle relaxation sequence
function pmr {
    local messages=("Feet" "Calves" "Thighs" "Torso" "Back" "Hands" "Biceps" "Triceps" "Shoulders & Neck" "Face")

    trap 'print -n "\e[?25h"; return ; return' INT
    print -n "\e[?25l"

    for s in $messages; do
        printf "%s%*s" "$s" $((COLUMNS - ${#s})) "██"
        sleep 7

        print -n "\r\e[2K"
        sleep 7
    done

    print -n "\e[?25h"
    a 'mindwork 2'
    map.sh inc stat.pmr 1
}


# Start Toggl tracking for a project
function tgs {
    local project_name=$1

    if [[ -z $project_name ]]; then
        toggl start "$*"
        return
    elif [[ $project_name == 'none' ]]; then
        shift
        toggl start "$*"
        return
    else
        shift
    fi
    
    [[ -z $toggl_projects ]] && toggl_projects=$(toggl projects 2>/dev/null)
    local project_id=$(echo "$toggl_projects" | grep -F " $project_name" | awk '{print $1}')

    if [[ -n "$project_id" ]]; then
        toggl start -P "$project_id" "$*"
    else
        echo "Project not found" | to_color.sh red 1>&2
        return 1
    fi
}


# Moved from platforms/macOS.sh so act works on Linux too; see fallback inside.
# Stopwatch timer that can track activity minutes
function sw {
    # Initialise variables
    local just_output=false
    
    local time=""
    local trackable=false
    local activity=""
    local is_important=false

    # Parse options
    while [[ $# -gt 0 ]]; do
        case "$1" in
        -j | --just-output)
            just_output=true
            shift
            ;;
        -i | --important)
            is_important=true
            shift
            ;;
        -a | --activity)
            if [[ $# -lt 2 ]]; then echo "Missing argument for $1" >&2; return 1; fi
            activity=$2
            shift 2
            ;;
        *)
            break
            ;;
        esac
    done

    local trackActivity=$activity

    [[ -n $1 ]] && time=$1
    [[ $activity =~ "medd|mindwork|main|msys|process" ]] && trackable=true

    if [[ $activity == *"decomp"* ]] && map.sh -s 'opt.track_decomp'; then
        trackActivity="decomp"
        trackable=true
    fi

    # handle pre-timer setup ----------------------------------------------------- #

    if $trackable; then
        echo "[TRACKING $trackActivity]" | to_color.sh magenta   
    fi

    # run stopwatch -------------------------------------------------------------- #

    local start_time=$(date +%s)
    local sw_status=0
    if [[ $(uname) == 'Darwin' && -x $DOC/stopwatch/main ]]; then
        if $just_output; then
            if command -v 'caffeinate' >/dev/null; then
                caffeinate -disu -i $DOC/stopwatch/main $time 1>&2
            else
                $DOC/stopwatch/main $time 1>&2
            fi
        else
            if command -v 'caffeinate' >/dev/null; then
                caffeinate -disu -i $DOC/stopwatch/main $time
            else
                $DOC/stopwatch/main $time
            fi
        fi
        sw_status=$?
    else
        # Portable fallback stopwatch (e.g. Linux, where $DOC/stopwatch/main
        # is a macOS binary): count up in zsh until $time (MM:SS) is reached
        # or Enter/q/Ctrl-C. Display goes to stderr if just_output, so stdout
        # stays clean for the minute count.
        local limit=0
        if [[ $time == *:* ]]; then
            local -a parts=(${(s.:.)time})
            if [[ ${#parts} -eq 3 ]]; then
                limit=$(( parts[1] * 3600 + parts[2] * 60 + parts[3] ))
            else
                limit=$(( parts[1] * 60 + parts[2] ))
            fi
        elif [[ -n $time ]]; then
            limit=$(( time * 60 ))
        fi

        setopt localoptions localtraps
        local sw_interrupted=false
        trap 'sw_interrupted=true' INT

        local elapsed=0 key=''
        while true; do
            if $just_output; then
                printf '\r%02d:%02d' $(( elapsed / 60 )) $(( elapsed % 60 )) >&2
            else
                printf '\r%02d:%02d' $(( elapsed / 60 )) $(( elapsed % 60 ))
            fi

            [[ $limit -gt 0 && $elapsed -ge $limit ]] && break
            $sw_interrupted && break

            if [[ -t 0 ]]; then
                key=''
                read -k 1 -t 1 key 2>/dev/null
                [[ $key == $'\n' || $key == $'\r' || $key == 'q' ]] && break
            else
                sleep 1
            fi

            elapsed=$(( $(date +%s) - start_time ))
        done

        if $just_output; then
            printf '\n' >&2
        else
            printf '\n'
        fi
    fi

    # handle timer ending --------------------------------------------------- #

    if [[ $sw_status -ne 2 ]] && ! $just_output; then
        if $is_important; then
            timer 0
        elif command -v asciiquarium >/dev/null; then
            asciiquarium
        fi
    fi

    # Calculate time
    local end_time=$(date +%s)

    local delta=$(( end_time - start_time ))
    local min=$(( delta / 60 ))
    local sec=$(( delta % 60 ))

    # add one extra minute with probability sec/60
    if (( RANDOM < sec * 32768 / 60 )); then
        (( min++ ))
    fi

    # handle result -------------------------------------------------------------- #

    if $just_output; then
        echo -n "$min"
    elif $trackable; then

        if [ "$min" -eq 0 ]; then
            echo "(Not tracking because time was less than 1 minute)"
        else
            # Track time
            if is_online; then
                local track_cmd="$trackActivity $min"
            else
                local track_cmd="$(day) $trackActivity $min"
            fi

            printf '%s - ' $(date +%H:%M) | to_color.sh blue
            echo "$track_cmd" | to_color.sh magenta
            a "$track_cmd"
            map.sh inc "s.$trackActivity" $min
        fi
    else
        echo "$(date +%H:%M)" | to_color.sh blue
    fi
}
