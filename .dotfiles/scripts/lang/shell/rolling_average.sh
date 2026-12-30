#!/bin/zsh

# rolling_average.sh [-i] <variable>
# Tracks the average of the last 7 days of <variable> (via is.sh + jq)
# as <variable>_avg, using a.sh. -i rounds the average to an integer.

integer=false
if [[ $1 == -i ]]; then
    integer=true
    shift
fi

[[ -z $1 ]] && echo "Usage: $0 [-i] <variable>" >&2 && exit 1

variable=$1

average=$(is.sh -v "$variable" 7 --nonull | jq -s -r --argjson integer "$integer" '[.[] | select(type == "number")] | if length == 0 then empty elif $integer then (add / length | round) else ((add / length) * 100 | round) / 100 end')

[[ -z $average ]] && echo "rolling_average.sh: no values for $variable in the last 7 days" >&2 && exit 1

a.sh "${variable}_avg $average"
