#!/bin/zsh

# NOTE!! - Doesn't work for states not currently in map

state_json=$(jq -n --argjson s "$(map.sh s)" --argjson ps "$(map.sh ps)" '$s * $ps')

state_keys=($(echo $state_json | jq -r 'keys[]'))

# ============================== MATCH FUNCTIONS ============================= #

# Print line (without *-IF part) if any state condition matches
function match_or {
    local line="$1"

    for state in "${state_keys[@]}"; do
        local state_val=$(echo $state_json | jq -r ".$state")

        if [[ "$line" =~ ".*-IF.* !$state.*" ]] && ! is_truthy "$state_val"; then
            echo "${line/\*-IF*/}\n"
            break
        elif [[ "$line" =~ ".*-IF.* $state.*" ]] && is_truthy "$state_val"; then
            echo "${line/\*-IF*/}\n"
            break
        fi
    done
}

# Print line (without **-IF part) only if all state conditions match
function match_and {
    local line="$1"

    for state in "${state_keys[@]}"; do
        local state_val=$(echo "$state_json" | jq -r ".$state")

        if [[ "$line" =~ ".*-IF.* !$state.*" ]] && is_truthy "$state_val"; then
            return
        elif [[ "$line" =~ ".*-IF.* $state.*" ]] && ! is_truthy "$state_val"; then
            return
        fi
    done

    echo "${line/\*\*-IF*/}\n"
}

# ================================== HELPERS ================================= #

function is_truthy {
    [[ $1 == true ]] && return 0
    [[ $1 == <-> || $1 == -<-> ]] && [[ $1 -ge 1 ]] && return 0
    [[ -n $1 && $1 != false && $1 != null && $1 != <-> && $1 != -<-> ]]
}

# ==================================== EXECUTION =================================== #


non_state_matches=""

while IFS= read -r line; do
    local output=$(
        if [[ "$line" == *'**-IF'* ]]; then
            match_and "$line"

        elif [[ "$line" == *'*-IF'* ]]; then
            match_or "$line"
            
        elif [ -n "$line" ] && [[ "$line" != "---" ]]; then
            echo "$line" | sed 's/- \[ \] //g'
        fi
    )

    echo $output | sed "s/\$chore_reminder/$chore_reminder/g" 
done

