#!/bin/zsh

# Calculate and log an insulin dose
function diab {
    local amount_input meal

    while [[ $# -gt 0 ]]; do
        case "$1" in
        --fill)
            if [[ $# -lt 2 ]]; then echo "Missing argument for $1" >&2; return 1; fi
            amount_input="$2"
            shift 2
            ;;
        *)
            break
            ;;
        esac
    done

    if [[ -z $amount_input ]]; then
        local amount_input="$1"
        
        if [[ -z $amount_input ]]; then
            vared -p "%B%F{yellow}Amount:%f%b " -c amount_input
        fi
    else
        vared -p "%B%F{yellow}Amount:%f%b " -c amount_input
    fi

    "$MY_SCRIPTS/lang/shell/diab_util.sh" "$amount_input"

    local result="$(map.sh -m diab.insulin_amount)"
    local delay="$(map.sh -m diab.delay)"
    local carbs="$(map.sh -m diab.carbs)"
    local instant="$(map.sh -m diab.instant)"
    local protein="$(map.sh -m diab.protein)"
    local gluten="$(map.sh -m diab.gluten)"

    printf "%s\n" "$result"
    print -s -- "$amount_input"
    ( [[ $result -ne 0 ]] && a.sh "#tmp @diab preliminary ; $result ; $(date +%H:%M)" & )

    # Menu
    local response=""
    echo -n "\nMODIFIERS: (i)nc | (a)t | (m)eal fun \nCOMMANDS:  (sS)w $delay:00 | (t)ake | (e)dit | (d)iff: " | to_color.sh yellow 
    read response
    if [[ $response =~ [SsQqDdTt] ]]; then
        [[ $response =~ [SsTt] ]] && local was_taken=true || local was_taken=false

        if $was_taken; then 
            map.sh set diab.insulin_amount "$result"

            if [[ $carbs -eq 0 && $(map.sh -m diab.diff) -ne 0 ]]; then
                map.sh inc diab.diff "$result"
            else
                map.sh set diab.diff 0
            fi

            if [[ $response =~ [Aa] ]]; then
                local insulin_time
                vared -p "At (HH:MM): " -c insulin_time

                if [[ -n $insulin_time ]]; then
                    map.sh set diab.insulin_time "$insulin_time"
                else
                    echo "No time provided, using current time" | to_color.sh red
                    map.sh set diab.insulin_time "$(date +%H:%M)"
                fi
            else
                map.sh set diab.insulin_time "$(date +%H:%M)"
            fi

            if [[ $response =~ [Ss] ]]; then
                [[ $response == *'S'* ]] && sw -i --just-output "$delay:00" || sw --just-output "$delay:00"
                date +"%Y-%m-%d %H:%M:%S" | to_color.sh blue
            fi

            a "#took @diab $result ; $(date +%H:%M) ; $amount_input"

            if ! s_or travel country; then
                [[ -n $instant && $instant -gt 0 ]] && a "instant $instant"
                [[ -n $protein && $protein -gt 0 ]] && a "protein $protein"
                [[ -n $gluten && $gluten -gt 0 ]] && a "gluten $gluten"

              if [[ -n $carbs && $carbs -gt 0 ]]; then
                  a "carbohydrates $carbs"

                  local largest_meal=$(map.sh s.largest_meal 0)
                  [[ $carbs -gt $largest_meal ]] && a "largest_meal $carbs"
              fi
            fi


            [[ $response =~ [Mm] ]] && eat
        fi

        if [[ $response =~ [Dd] ]]; then
            if $was_taken || [[ $result -eq 0 ]]; then
                local diff
                vared -p "%B%F{yellow}Diff: %f%b" -c diff
                [[ -z $diff ]] && return 1
            else
                local diff="$result"
            fi

            if [[ $response =~ [Ii] ]]; then
                map.sh inc diab.diff "$diff"
                ( a.sh "#took @diab @diff_inc $diff ; $amount_input" & ) >/dev/null
            else
                map.sh set diab.diff "$diff"
                ( a.sh "#took @diab @diff_set $diff ; $amount_input" & ) >/dev/null
            fi
        fi
    elif [[ "$response" =~ [Ee] ]]; then
        print -s -- ""
        diab --fill "$amount_input"
    else
        return 1
    fi
}


# Show time since insulin and meal, and diabetes state
function insu {
    # Print previous info
    local time_since_insulin=$(time_diff.sh $(map.sh diab.insulin_time) $(date +%H:%M))
    [[ -z $time_since_insulin ]] && time_since_insulin="N/A"
    echo "Time since insulin: $time_since_insulin"

    local time_since_meal=$(time_diff.sh $(map.sh diab.meal_time) $(date +%H:%M))
    [[ -z $time_since_meal ]] && time_since_meal="N/A"
    echo "Time since meal:    $time_since_meal"

    echo

    map.sh diab
}
