#!/bin/zsh

## @function back
## @param {string[]}  Arguments to pass to `loc` function
function back {
    ( loc "$@" & ) &>/dev/null
    
    # TODO - add calm down routine with timer
    
    do_now -w p/situations/return > /dev/null
    ob back | cat

    ( glo tracking values | python3 $HOME/.dotfiles/scripts/lang/python/sync_map.py & ) &>/dev/null
}

function cook {
    ( loc p out & ) &>/dev/null
    map.sh -s ps.off && echo $chore_reminder

    if map.sh -s ps.off; then
        obc -T diet
    fi

    obc -T docok

    if ! map.sh -m -s act.current; then
        act -n "cook" -L
    fi
}

# ================================ TIME BOUND ================================ #

function wake {
    # woke accidentally ----------------------------------------------------------- #

    if ask 'Involontary?'; then
        a 'woke_early 1'
        ask 'yesterday melatonin 1?' && a 'yesterday melatonin 1'
        obc -T woke

    # woke deliberatelly --------------------------------------------------------- #
    else
        ({
            red_mode 0
            dnd 0
        }&)

        # Handle loc command - Will call again if no internet
        if [[ -n $1 ]]; then
            loc "$@" 2>/dev/null
        fi

        if map.sh -s opt.presentable && ! map.sh -s ps.off; then
            echo "Salt rinse - presentable"
        else
            a '#b **salt rinse** @mv'
        fi

        # Handle cortisone
        local cort_taken
        vared -p 'Cort amt: ' -c cort_taken
        if [[ $cort_taken -eq 0 ]] && { tdls tod | grep 'cort 10'; }; then
            a '#b cort 10'
        fi

        ob wake

        if ! is_home --guess-yes; then
            "$MY_SCRIPTS/secret/wiswi.sh" "$(ssid)" wake
        fi

        a '#done @TASK @routine wake'
        wake_extra "$cort_taken"
    fi

    # execute things needing internet -------------------------------------------------------- #

    if [[ -n $1 || ( -n $cort_taken && $cort_taken != 0 ) ]]; then
        wifi on
        ({
            while ! ping_once 8.8.8.8; do
                sleep 0.3
            done

            if [[ -n $1 ]]; then
                loc "$@"
            fi

            if [[ -n $cort_taken ]]; then
                a "#took @cort $cort_taken"
                map.sh inc s.cort "$cort_taken"

                if [[ $cort_taken -ge 10 ]]; then
                    local cort_task=$(tdls tod | grep 'cort 10')
                    ( tdc $cort_task & )
                fi
            fi
        }&)
    fi
}


function dawn {
    wifi on

    local focus_mode="off"
    local night_shift=0
    local skip_extra=false

    set -- $($MY_SCRIPTS/lang/shell/expand_args.sh $*)
    while [[ $# -gt 0 ]]; do
        case "$1" in
        -f | --focus)
            if [[ $# -lt 2 ]]; then echo "Missing argument for $1" >&2; return 1; fi
            focus_mode="$2"
            shift 2
            ;;
        -n | --night)
            night_shift=1
            shift
            ;;
        -E | --skip-extra)
            skip_extra=true
            shift
            ;;
        *)
            echo "Unknown option: $1"
            return 1
            ;;
        esac
    done

    { ! $skip_extra && should_extra; } && local should_extra=true || local should_extra=false

    # sync ------------------------------------------------------- #

    while ! ping_once 8.8.8.8; do
        sleep 0.3
        echo "(waiting for internet...)"
    done

    (
        td s &
        dawn_extra &
        { state_calc && daily_calcs } &
        wait
    )

    # env -------------------------------------------------------- #

    ({
        dnd 0
        short -N -s focus "$focus_mode"
        short -s night_shift "$night_shift"
        red_mode 0
    }&)

    # display ---------------------------------------------------- #

    local cal=$(info tod)
    echo "$cal" | to_color.sh blue

    obc -T dawn

    local streaks=$(glo habits streaks)
    map.sh set 'streaks' "$streaks"

    local forecast=$(weather -l 1)
    if echo $forecast | grep -q "rain"; then
        echo "$forecast"
    fi

    later
    echo

    [[ $(ob risk | lines) -gt 1 ]] && map.sh -s opt.feat.risk && ob risk
    if [[ $(ob p | lines) -gt 1 ]]; then
        ob p
    else
        a '==`plan` - missing #b @max_7'
    fi

    echo $cal | "$MY_SCRIPTS/secret/agenda_switch.sh"
    ob p | "$MY_SCRIPTS/secret/agenda_switch.sh"
    ob b | "$MY_SCRIPTS/secret/agenda_switch.sh"

    # other ---------------------------------------------------------------------- #

    a '#tmp dawn'

    if $should_extra; then
        [[ $(ob rule | lines) -gt 1 ]] && ob rule
        echo "$streaks" | rat.sh -p --color=always -l json

        # If headache
        if map.sh -s 's.head' && ! map.sh -s 'ps.off'; then
            obc 'head period' -s
        fi
    fi

    if is_home; then
        do_now -w p/situations/return

        if (( $(loc sens temp) > 25 )); then
            a '#b open window - ( temp > 25°C )'
        fi
    fi
}


function eve {
    local screen decomp tv
    local skip_flight=false skip_env=false skip_extra=false

    set -- $($MY_SCRIPTS/lang/shell/expand_args.sh $*)

    while [[ $# -gt 0 ]]; do
        case "$1" in
        -F | --skip-flight)
            local skip_flight=true
            shift
            ;;
        --skip-env)
            local skip_env=true
            shift
            ;;
        -E | --skip-extra)
            local skip_extra=true
            shift
            ;;
        *)
            break
            ;;
        esac
    done

    local month=$(date +%m)

    [[ $(date +%H) -ge 16 ]] && local before_midnight=true || local before_midnight=false

    in_window.sh $(map.sh routine.full_detach 21:30) 05:00 && local is_late=true || local is_late=false

    map.sh -s s.visit && local is_visit=true || local is_visit=false
    is_home && local is_home=true || local is_home=false
    is_online && local is_online=true || is_online=false

    { ! $skip_extra && should_extra; } && local should_extra=true || local should_extra=false

    # environment ------------------------------------------------ #

    if ! $skip_env; then
        (loc p eve &) 2>/dev/null
        theme 1

        short -s focus sleep # NOTE - should run early, before short phondo
        short -s night_shift 1
    fi

    # reset ---------------------------------------------------------------------- #

    if [[ $(ob rule | lines) -gt 1 ]] && ! $is_visit; then
        ob rule
    fi

    do_now -Dw p/risk
    do_now -Dw p/rule
    do_now -Dw p/plan/p

    # other info ------------------------------------------------- #

    info tom | grep -vE 'lunch|dinner|detach|full_detach|bed_time' 
    echo

    "$MY_SCRIPTS/lang/shell/battery.sh" 40

    if map.sh -s ps.off; then
        echo "is off" | to_color.sh yellow
    fi

    # conditional displays ----------------------------------------------------------- #

    "$MY_SCRIPTS/secret/wiswi.sh" "$(ssid)" eve

    obc henrik | tail -n +2

    if ! $is_visit && $is_online; then
        printf 'Cort: '
        is 'cort' 2

        if ! $is_late; then
            if ! map.sh -s today.done.excuse && map.sh -s opt.feat.excuse_reminder; then
                echo "Do excuse practice"
            fi

            if ! map.sh -s today.done.improve && map.sh -s ps.off; then
                a '#b retrospective - off @tod'
            fi
        fi

        if map.sh -s 's.low_sleep'; then
            echo "Turn off alarm? - sleepy"
        fi

        # Handle snow
        if [[ $month -ge 11 || $month -le 2 ]]; then
            local forecast=$(weather)

            if echo $forecast | grep -q "snow"; then
                echo "$forecast"
                if ask "Add ear plugs? - snow"; then 
                    a "ear plugs #b"
                fi
            fi
        fi

        # Handle temperature
        if [[ $month -ge 5 && $month -le 8 ]]; then
            local temp=$(loc -S sens temp)
            if [[ -n $temp ]]; then
                if (( $temp > 23 )); then
                    echo "open window & rm curtains - ( $temp > 23°C )"
                elif (( $temp > 21 )); then
                    echo "open window - ( $temp > 21°C )"
                fi
            fi
        fi
        
        if [[ $(date +"%m") -gt 5 && $(date +"%m") -le 8 && $(date +%H) -le 21 ]] && is_home; then 
            echo "optimize melatonin - summer"
        fi
    fi


    if [[ $(date +%u) -eq 7 ]] && map.sh -s ps.off; then
        if $is_late || $is_visit; then
            a "**log week** #b"
        else
            echo "LOG #week"
        fi
    fi

    # manual track ------------------------------------------------- #

    echo

    if $before_midnight && ! $is_visit && $is_online; then
        # vared -p "Screen: " -c screen
        # if [[ -n "$screen" ]]; then 
        #     local screen_min=$(hm $screen)
        #     a "screen $screen_min s"
        # fi

        if map.sh -s 'opt.track_decomp'; then
            vared -p "Decomp: " -c decomp
            if [[ -n "$decomp" ]]; then 
                local decomp_min=$(hm $decomp)
                a "decomp $decomp_min"
            fi
        fi

        vared -p "TV: " -c tv
        if [[ -n "$tv" ]]; then 
            local tv_min=$(hm $tv)
            a "tv $tv_min"
        fi

        if [[ "$(map.sh streaks.gym)" -ge 4 ]] && ! map.sh -s today.done.gym && ! map.sh -s 's.sick' && ! $is_late; then
            leverage 'no_gym'
        fi

        clear
    fi

    # auto track ------------------------------------------------- #


    if $before_midnight && $is_online; then
        (
            eve_track &
            ! s_or off && "$MY_SCRIPTS/lang/shell/rolling_average.sh" -i meditation_min_avg &
        )
    fi

    # display main ----------------------------------------------- #

    ! $is_late && eve_extra "$tv_min"

    if $is_home; then
        ob eve
    else
        obc -T eve -F home
    fi

    "$HOME/.dotfiles/scripts/lang/shell/battery.sh" 50

    # extra dnd ------------------------------------------------ #

    if $skip_flight && ! $is_visit && ! map -s opt.reachable && is_home; then
        short phondo "flight mode"
        dnd 1
    fi

    # other ------------------------------------------------------------ #

    if $is_home; then
        local load_res=$(is -v "load" 1)
        if [[ "$load_res" -gt 6 ]]; then
            a "#b :p load - %% $load_res %% "
        fi
    fi

    later

    a '#done @TASK @routine detach'
    map.sh set 'today.done.detach' true
}


function bedtime {
    map.sh set today.done.bedtime true
    ( bedtime_extra & ) 2>/dev/null

    short -s focus sleep

    if map.sh -s 'opt.track_decomp'; then
        local decomp=""
        vared -p "Decomp: " -c decomp
        if [[ -n "$decomp" ]]; then 
            local decomp_min=$(hm $decomp)
            a "decomp $decomp_min"
        fi
    fi

    # Flush tasks in desktop
    a 'flush @rm'

    if is_home; then
        if s_or stiff ps.off; then
            echo "heat pad"
        fi

        # handle loc ----------------------------------------------------------------- #

        (
            [[ -n $1 ]] && loc "$@" &
            loc led "green?a=off" &
            loc led "red?a=off" &
        ) 2>/dev/null

        # display seasonal -------------------------------------------------------------------- #

        local month=$(date +%m)
        if [[ "$month" == "03" || "$month" == "04" || "$month" == "05" ]]; then
            echo "earbuds - spring"
        elif [[ $(date +%a) == (Fri|Sat) ]]; then
            echo "earplugs - weekend"
        fi

        if [[ $month -le 2 || $month -ge 11 ]]; then
            echo "scarf?"
        elif [[ $month -ge 4 && $month -le 5 ]]; then
            echo 'USE eye mask'
        
            local temp=$(loc -S sens/temp)
            if [[ -n $temp ]] && (( $temp > 21 )); then
                echo "USE fan - $temp > 21°C"

                if (( $temp > 22 )); then
                    echo "cold pad UNDER pillow - $temp > 22°C"
                fi
            fi
        fi

        if [[ $(map s.sleep_delay) -ge 90 ]]; then
            echo "sleep somewhere different - sleep delay"
        fi

        # general ------------------------------------------------------------ #

        local zink_len=$(ob zink | lines)
        if [[ $zink_len -ge 14 ]]; then
            printf "len zink : %s\n" "$zink_len"
        fi
    else
        "$MY_SCRIPTS/secret/wiswi.sh" "$(ssid)" bedtime
    fi

    ob "state bedtime" | state_switch.sh
    ob bedtime

    a '#done @routine @TASK bedtime ; -------------------------------'
    
    # shut down ------------------------------------------------------------------ #

    if is_home --not-offline && ! map.sh -s opt.reachable && ask "Set flight mode on phone?"; then
        short -s phondo "flight mode"
    fi

    local boot_time ten_days_ago
    if [[ $(uname) == 'Darwin' ]]; then
        boot_time=$(sysctl -n kern.boottime | awk '{print $4}' | tr -d ',')
        ten_days_ago=$(date -v-10d +%s)
    else
        boot_time=$(( $(date +%s) - $(cut -d. -f1 /proc/uptime) ))
        ten_days_ago=$(date -d '-10 days' +%s)
    fi
    if [[ $boot_time -lt $ten_days_ago ]]; then
        if ask "Shut down?"; then
            wait
            sudo shutdown -h now
        fi
    fi

    if is_online && ask "Turn off wifi?"; then
        wait
        wifi off
        pkill -2 $BROWSER
    else
        if pgrep -x $BROWSER; then
            if ask "Close browser?"; then
                pkill -2 $BROWSER
            fi
        fi
    fi
}

