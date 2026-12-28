#!/bin/zsh

[[ $# -lt 3 ]] && echo "Usage: $0 <breakfast> <lunch> <dinner>" >&2 && exit 1

typeset -F 2 breakfast_value=$1
typeset -F 2 lunch_value=$2
typeset -F 2 dinner_value=$3

# Meal times
breakfast_time=$(map.sh routine.breakfast 09:00)
typeset -F 2 breakfast_hour=${breakfast_time%%:*}

lunch_time=$(map.sh routine.lunch 13:00)
[[ -z $lunch_time ]] && exit 1
typeset -F 2 lunch_hour=${lunch_time%%:*}

dinner_time=$(map.sh routine.dinner 19:00)
[[ -z $dinner_time ]] && exit 1
typeset -F 2 dinner_hour=${dinner_time%%:*}
typeset -F 2 dinner_end_hour=$((dinner_hour + 3))

if [[ -n $4 ]]; then
    typeset -F 2 hour=$4
    echo "Using provided hour: $hour" | to_color.sh yellow >&2
else
    typeset -F 2 hour=$(date +%H)
fi

typeset -F 2 result x1 x2 y1 y2

# Handle overnight (19:00 -> 09:00)
if (( hour < breakfast_hour )); then
    hour+=24
fi

if (( hour < lunch_hour )); then
    x1=$breakfast_hour
    x2=$lunch_hour
    y1=$breakfast_value
    y2=$lunch_value
elif (( hour < dinner_hour )); then
    x1=$lunch_hour
    x2=$dinner_hour
    y1=$lunch_value
    y2=$dinner_value
elif (( hour < dinner_end_hour )); then
    printf "%.2f\n" $dinner_value
    exit 0
else
    x1=$dinner_end_hour
    x2=$((breakfast_hour + 24))
    y1=$dinner_value
    y2=$breakfast_value
fi

result=$(( y1 + (hour - x1) * (y2 - y1) / (x2 - x1) ))

printf "%.2f\n" $result
