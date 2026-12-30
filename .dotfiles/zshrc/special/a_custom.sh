#!/bin/zsh

# Misc
is="#zz @wifi @eye > is"
p1="#other p1"
florinef="get florinef in 122 days"

# Special activities
reboot='`sudo shutdown -r now` #b'
eat='`eat` #b @mv'
exor='`exor` #b @mv @tod'
clean="[[clean]] - _${chore_reminder}_ #b @mv @home"

# Run
rb="@run #other :b"
rp="@run #other :p"
pom="@run #other :p tom"

# Tags
mv="@mv @home"
bo="@out #b"
bm="@mv @home #b"
Bm="@mv @home :b"
bmt="@mv @home @tod #b"
h="@home"

alias tea="drink tea"
alias water="drink water"
alias mouwash="map set today.done.mouthwash true"

# Time shortcuts
yd="yesterday"
yyd="two days ago"

# ================================= FUNCTIONS ================================ #

function day_part {
    if is_dawn; then
        out 'is_dawn'
    elif is_day; then
        out 'is_day'
    else
        out 'is_eve'
    fi
}

function ut {
    out_part "$@" | out_pipe

    map.sh -s s.social && _hist=0
    printf '\033c' >&3
}

function remind_eat {
    if in_window.sh "$(map routine.lunch 11:00)" 14:00; then
        ! map -s today.done.lunch && is_home && out 'eat lunch'
    elif in_window.sh "$(map routine.dinner 17:00)" 21:00; then
        ! map -s today.done.dinner && is_home && out 'eat dinner'
    fi
}

# manually executed ------------------------------------------------------------ #

# Format an hourly reminder entry
function hr {
    local hour="$1"
    local dest="$2"
    local message="$(in)"

    if [[ -z $hour || -z $dest || -z $message ]]; then
        out "Missing hour, dest, or message"
        return 1
    fi

    echo "#hour $hour ; + :$dest $message"
}

# Format an hourly reminder entry for b
function hrb {
    hr "$1" b
}

function tv {
    echo "#b \`tv $1 &<wbr>& echo\` @p @tod"
}

# Clear previous terminal lines
function dk {
    local lines=$1
    [[ -z $lines ]] && lines=1

    printf "\033[$((1+$lines))A\033[J" >&3
}

alias pyg="py get --"

# Speak the queued item count
function len {
    my_speak $(py len)
}

# Speak a queued item
function p {
    my_speak $(py get -- -1p)
}

function share {
    echo "#share ![$1]($1)"
}

function exp {
    if [[ -n $1 ]]; then
        local food="$1"
    else
        local food=$(in 'food: ')
    fi

    local output="#docok $1"
    local hard_deadline=$(in 'hard deadline: ')
    if [[ -n $hard_deadline ]]; then
        output="$output && #b **finish $1** $hard_deadline"
    fi
}

# utils ---------------------------------------------------------------------- #

alias e="echo"

function in {
    [[ $audio == 1 && $_extra == 1 ]] && beep $beep_volume frog
    
    print -n "  > $1" >&3
    local stdin_input=$(head -n 1 </dev/tty | tr -d '\n' )
    
    if [[ -z $stdin_input ]]; then
        return 1
    fi

    if [[ -n $1 ]]; then
        printf '%s' "$1 $stdin_input" 
    else
        printf '%s' "$stdin_input"    
    fi

}

function ask {
    if ! extra; then
        return 1
    fi

    local ask_once=false
    if [[ $1 == *'-o'* ]]; then
        ask_once=true
        shift

        local stored_ans=$(map.sh -s today.ask_res."$1")
        [[ $stored_ans == 'true' ]] && return 0
        [[ $stored_ans == 'false' ]] && return 1
    fi

    if in "$1? :" | grep -q 'y$'; then
        $ask_once && map.sh set today.ask_res true
        eval "$1"
    else
        $ask_once && map.sh set today.ask_res false
        return 1
    fi
}

function inc_log {

    if [[ $1 == '-w' ]]; then
        local count_words=true
        shift
    else
        local count_words=false
    fi

    local log_name=$1
    shift

    if is_occupied && extra; then
        out "405 - occupied"
        return 1
    fi

    if $count_words; then
        local word_count=${#${(S)*// }}
        map inc stat.$log_name $word_count
    else
        local extra_items="${#${(S)*//[^+]}}"
        if [[ $* == *" + " || $* == *" +" ]]; then
            extra_items=$((extra_items - 1))
        fi

        map inc stat.$log_name $(( 1 + extra_items ))
    fi

    if extra -c; then
        local padded=$(printf "%03d" $(map stat.$log_name))
        print_top_right $padded -C
    fi
}
