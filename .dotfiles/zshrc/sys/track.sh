#!/bin/zsh

function group { python3 $MY_SCRIPTS/lang/python/group.py "$@" | rat.sh -pPl 'json'; }
function csv { conda run -n main python3 "$MY_SCRIPTS/lang/python/jsons_to_csv.py" $@ | rat.sh -pPl 'tsv'; }
alias is_mw='is main $(date +%u) | st sum | hm'
alias is=is.sh


# Update and show the decomp total
function is_d {
    local value=$(is decomp 1)

    map.sh set s.decomp $(printf '%s' $value | jq -r 'to_entries[1].value')
    echo $value | hm
}


function plan {
    local item
    local b=$(ob b)
    is_home --guess-yes && local was_home=true || local was_home=false
    # load 

    if in_window.sh 20:00 15:00 && [[ $(date +"%m") -le 2 ]]; then # Is Jan or Feb
        later 'vared -c s && a "$s - reflection #p"'
    fi

    if in_window.sh 20:00 13:00 && ! (echo "$b" | grep -q @bigb); then
        vared -p "$(echo "big break: " | to_color.sh yellow)" -c item
        [[ -n $item ]] && a "@bigb $item #p"
        item=""
    fi

    if in_window.sh 18:00 7:00 && ! (echo "$b" | grep -q @start); then
        vared -p "$(echo "start: " | to_color.sh yellow)" -c item
        [[ -n $item ]] && a "@start $item #p"
        item=""
    fi

    if ! $was_home && ! (echo "$b" | grep -q @return) && ! map.sh -s s.away; then
        vared -p "$(echo "return: " | to_color.sh yellow)" -c item
        [[ -n $item ]] && a "@return $item #p #b"
        item=""
    fi 

    if map.sh -s opt.feat.risk && { $was_home || map.sh -s s.away || ask "Do full planning?"; }; then
        vared -p "$(echo "risk: " | to_color.sh yellow)" -c item
        while [[ -n $item && $item != "q" ]]; do
            [[ -n $item ]] && a "$item #risk"
            item=""
            vared -p "$(echo "risk: " | to_color.sh yellow)" -c item
        done 
    fi

    if [[ $(map.sh s.tv) -gt 120 ]]; then
        vared -p "$(echo "media: " | to_color.sh yellow)" -c item
        item=""
    fi

    if map.sh -s s.cardio; then
        vared -p "$(echo "energy: " | to_color.sh yellow)" -c item
        [[ -n $item ]] && a "@energy $item #p"
        item=""
    fi

    vared -p "$(echo "plan: " | to_color.sh yellow)" -c item
    while [[ -n $item && $item != "q" ]]; do
        [[ -n $item ]] && a "$item #p"
        item=""
        vared -p "$(echo "plan: " | to_color.sh yellow)" -c item
    done
}


function plot {
    if [[ -p /dev/stdin ]]; then
        local input=$(cat)
        (nohup conda run -n main --live-stream python3 "$MY_SCRIPTS/lang/python/plot_json.py" "$1" "$input" >/dev/null &)
        # conda run -n main --live-stream python3 "$MY_SCRIPTS/lang/python/plot_json.py" "$input" "$1"
    else
        # (nohup conda run -n main --live-stream python3 "$MY_SCRIPTS/lang/python/plot_json.py" "$@" >/dev/null &)
        conda run -n main --live-stream python3 "$MY_SCRIPTS/lang/python/plot_json.py" "Plot" "$@" 
    fi
}


function to_days {
    cat | jq -r 'to_entries | map("\(.key) \(.value)") | .[]' | while read the_date value; do
        if [[ $(uname) == 'Darwin' ]]; then
            weekday=$(date -j -f "%Y-%m-%d" $the_date +"%a")
        else
            weekday=$(date -d "$the_date" +"%a")
        fi
        echo "{\"$weekday\": $value}"
    done | jq -s 'add' | rat.sh -pl json
}


# Print tracked attributes matching a pattern
function isl {
    is plainlist $2 | grep $1 | while read attribute; do
        printf "$attribute "
    done
}
