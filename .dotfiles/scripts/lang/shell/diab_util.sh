#!/bin/zsh

set -o pipefail

zmodload zsh/mathfunc

instant_carbs_limit=40.0
insulin_glucose_lowering=4 # Per 1 u

# ================================== ENTRIES ================================= #

micro='0$(inc_delay -6)'
w8='0`dec_delay`'
i='`instant 1`'

u='0`map.sh -m inc diab.insulin_amount`'
mol='`add mol1 D2`'

# foods ---------------------------------------------------------------------- #

protein_soy='`add Tpowder p21 c0.3`' # per scoop https://www.svensktkosttillskott.se/core-soy-protein

# LIQUID

chisa='`add Tchilli i22 c22 p0.5`' # per 100ml - chilli sauce

jam_T='`instant 14`' # per tablespoon

juice='`instant 9.5`'

lassi='`instant 4.5`' # per 100ml

milk='`add Tmilk i4.7 p3.5`' # per 100ml

yoghurt='`add c3.7 p3.5`' # per 100 ml

# SOLID

# fruit

apple='`add c25 p0.5`'
pear='`add c28 p0.6`'
banana='`add c27 p1.3`' # per medium banana

# misc

bread_ling='`add c16.8 gluten100 p3.2`' # per slice lingon grova
bread_white='`add c16 gluten100 p2.9`' # per slice white bread

berry_cream_g='`instant 20`' # per 100g

beetroot_st='`add c9.6 p1.6`' # per st (estimate)

bolognese='`add c6 p8`' # per 100g bolognese

chickeb='`add c4.9 p17`' # per 100g chicken kebab
chicknugg='`add c14 p14`' # per 100g chicken nuggets

crusts='`add c61 p8.5`' # per 100g crusts
crust="$crusts\*amt0.145"
carrot='`add c6 d-1 p0.6`' # per medium carrot

coki_duo='`instant 8.8`' # per duo cookie
coki_mari='`instant 4.5`' # per duo cookie
coki_wafer='`add c5 i8.6`' # per duo cookie
coki_sprits='`add i7 c9`' # per "spritsad kaka"
coki_dream='`add i7`' # per dream cookie

fish_frit='`add Tprocessed p15 c19`' # per deep fried fish (100g)

flour_spellsift='`add c68 p11`' # sifted spell flour per 1dl
flour_spellfull='`add c59 p12`' # full spell flour per 1dl

honey_t='`add i6`' # per tea spoon

kvarg='`add p9.7 c4`' # per 100g

lentil_green_c='`add c20 D-1 p9`' # per 100g
lentil_green_pot="$lentil_green_c\*amt0.75" # per 100g

lentil_red_dl='`add c50 p20`' # per dl

lupin_bean='`add c9.4 p14.8`' # per 100g
lupin_bean_dl='`add c8.8 p13.9`' # per dl

lussebulle_s='`add i20 c20`' # per lussebulle 

meatball='`add c11 p12`' # per 100g

mung='`add c42 D-1 p24`' # per 100g uncooked pealed mungbeans
mung_dl='`add c31 D-1 p17.7`' # per 1dl uncooked (estimate) pealed mungbeans

nut_pecan='`add c13.9 p9.2`' # per 100g

oat_dl='`add c26 p5.1`' # per 1 dl oats uncooked
onion_roast='`instant 40`' # per 100g

pasta='`add c75 gluten100 p13`' # per 100g uncooked
pasta_c='`add c28 gluten37 p5.3`' # per 100g cooked

pea='`add c14 p5.4`' # per 100g uncooked
pea_gray_dl='`add c15 p6`' # per 1dl uncooked (estimate)

# potato=19 # per 100g
potatos='`add Tpotato c19 p2`' # per 100g
potbull='`add Tpotato c10.7 d1`' # per potatisbulle
potmash_p='`add Tpotato c40`'
potmash='`add Tpotato c16 p1.9`' # per 100g potato mash (esitmated)

rice='`add c77 p7`' # per 100g uncooked
rice_c='`add c28 p2.7`' # per 100g cooked
rice_dl='`add c65.5 p6`'

rice_oat='`add c55 p12.5`'
rice_oat_dl='`add c49.5 p11.3`'

rice_cake_popcorn='`add c7.2 p0.8`'

soy='$(e 17 ; a soy 1)' # per 100g

veggi='`add c4.5 D-2`' # per 100g - vegetables

# meals ---------------------------------------------------------------------- #

pancake_s='`add c8 p2`' # per pancake
mango_pie='`add c30 p2.5`' # per 100 g

oatmeal="$oat_dl + $milk*4 + $jam_T*1.5" # per meal
granola_p='`add c60 p10`' # per meal

soup_pea_yellow='`add c15 p6`' # per 100g

# =================================== FUNCTIONS =================================== #

alias e='printf'
alias inc_delay='map.sh -m inc diab.delay'

# Add a task via a.sh in the background
function a {
  ( a.sh "$*" & )
}

# Total food macros and record protein, delay, gluten and insulin effects
function add {
    while [[ $# -gt 0 ]]; do
        if [[ $1 == 'amt'* ]]; then
            local count_equation=${1#amt}
        elif [[ $1 == 'c'* ]]; then
            local carbs=${1#c}
        elif [[ $1 == 'd'* ]]; then
            inc_delay ${1#d}
        elif [[ $1 == 'D'* ]]; then
            local delay=${1#D}
        elif [[ $1 == 'gluten'* ]]; then
            local gluten=${1#gluten}
        elif [[ $1 == 'i'* ]]; then
            local instant=${1#i}
        elif [[ $1 == 'mol'* ]]; then
            local insu
            insu=$(printf 'scale = 2; %s / %s\n' "${1#mol}" "$insulin_glucose_lowering" | bc) || {
                echo "Invalid insulin equation: ${1#mol} / $insulin_glucose_lowering" | to_color.sh red >&2
            }
            # [[ $insu - ]]
        elif [[ $1 == 'p'* ]]; then
            local protein=${1#p}
        elif [[ $1 == 'T'* ]]; then
            local tag=${1#T}
            map.sh -s "s.$tag" || a "$tag 1"
        else
            break
        fi
        shift
    done

    local count="$1"
    [[ -z $count ]] && count=1
    if [[ -n $count_equation ]]; then
        count=$(printf "scale = 2; %s\n" "$count_equation" | bc | tr -d '\n') || {
            echo "Invalid count equation: $count_equation" | to_color.sh red >&2
        }
    fi

    [[ -n $delay ]] && inc_delay $(( int(rint( $delay * $count )) ))
    [[ -n $protein ]] && protein "$protein" "$count"

    if [[ -n $insu ]]; then
        local insu_res
        insu_res=$(printf "%f * %f\n" "$insu" "$count" | bc | tr -d '\n') || {
            echo "Invalid insulin equation: $insu * $count" | to_color.sh red >&2
        }
        map.sh -m inc diab.insulin_amount $(printf "%f" "$insu_res") 
    fi

    if [[ -n $gluten ]]; then
        local gluten_res
        gluten_res=$(printf "%f * %f\n" "$gluten" "$count" | bc | tr -d '\n') || {
            echo "Invalid gluten equation: $gluten * $count" | to_color.sh red >&2
        }
        map.sh -m inc diab.gluten $(printf "%f" "$gluten") 
    fi

    [[ -n $instant ]] && local instant_amt=$(instant "$instant" "$count")
    
    if [[ -n $carbs ]]; then
        local carbs_amt
        carbs_amt=$(printf "%s * %s\n" "$carbs" "$count" | bc | tr -d '\n') || {
            echo "Invalid carbs equation: $carbs * $count" | to_color.sh red >&2
        }
    fi

    if [[ -n $instant_amt && -n $carbs_amt ]]; then
        printf "(%s+%s)" "$instant_amt" "$carbs_amt"
    elif [[ -n $instant_amt || -n $carbs_amt ]]; then
        printf "%s" "$instant_amt$carbs_amt"
    else
      printf '0'
    fi
}

function dec_delay {
    if [[ $1 == *'-'* ]]; then
        inc_delay "$1"
    else
        inc_delay "-$1"
    fi
}

function instant {
    [[ -n $2 ]] && local count="$2" || local count=1
    local total
    total=$(printf "scale = 3; %s * %s\n" "$1" "$count" | bc | tr -d '\n') || {
        echo "Invalid instant equation: $1 * $count" | to_color.sh red >&2
    }

    map.sh -m inc diab.instant $(printf '%f' "$total")
    printf "%s" "$total" 
}

# NOTE - Useful for manual tracking
function protein {
    [[ -n $2 ]] && local count="$2" || local count=1
    local total
    total=$(printf "scale = 3; %s * %s\n" "$1" "$count" | bc | tr -d '\n') || {
        echo "Invalid protein equation: $1 * $count" | to_color.sh red >&2
    }

    map.sh -m inc diab.protein $(printf '%f' "$total")
}

function main {
    amount="$1"

    # Adds omitted multiplications and escape them
    sanitized_input=$(echo "$amount" | sed -E 's/([^+]) ([^+])/\1\*\2/g' | sed 's/\*/\\*/g')
    # echo "$sanitized_input"

    map.sh -m set diab.delay 0
    map.sh -m set diab.protein 0
    map.sh -m set diab.instant 0
    map.sh -m set diab.insulin_amount 0
    map.sh -m set diab.gluten 0

    # Expands and moves multiplications as a final argument to functions surrounded by backticks
    expanded_1=$(
      eval echo \"$sanitized_input\" |\
      sed -E 's/`([^`]+)`\\\*([^ ]+)/`\1 \2`/g'
    )
    # echo "$expanded_1"

    # Expands & unescapes multiplication & remove double plus signs & removes leading and trailing plus signs
    expanded_amount=$(
      eval echo \"$expanded_1\" |\
      sed 's/\\\*/*/g' |\
      sed -E 's/^\+ *//g' |\
      sed -E 's/ *\+$//g'
    )
    # eval echo \"$expanded_1\" # |\
    #  sed 's/\\\*/*/g' |\
    #  sed -E 's/ *\++ *\++ */ + /g' #|\

    if map.sh -m -s diab.insulin_amount; then
        printf 'Incremented insulin: ' | to_color.sh yellow >&2  
        map.sh -m diab.insulin_amount | to_color.sh blue >&2
    fi

    if [[ -n $expanded_amount ]]; then
        carbs=$(printf "scale = 2; %s\n" "$expanded_amount" | bc | tr -d '\n') || {
            echo "Invalid expanded amount equation: $expanded_amount" | to_color.sh red >&2
        }
        if [[ -z $carbs ]]; then
            printf "Expanded amount: " | to_color.sh yellow >&2
            echo "$expanded_amount" | to_color.sh blue >&2  

            echo "Invalid amount" | to_color.sh red >&2
            return 1
        fi

        local meal_delay=$("$MY_SCRIPTS/lang/shell/diab_time_map.sh" 11 7 -2)
        if [[ -n $meal_delay ]]; then
            map.sh -m inc diab.delay $(( int(rint($meal_delay)) ))
        else
            echo "Meal delay result is empty" | to_color.sh red >&2
            return 1
        fi

        local icr_result=$("$MY_SCRIPTS/lang/shell/diab_time_map.sh" 8.6 9.9 12.5)
        if [[ -z $icr_result ]]; then
            echo "ICR result is empty" | to_color.sh red >&2
            return 1
        else
            if map.sh -s s.sick; then
                echo "Use sick values" | to_color.sh yellow >&2  
            fi
            
            printf 'ICR: ' | to_color.sh yellow >&2
            echo "$icr_result" | to_color.sh blue >&2
        fi

        local -F 2 result
        result=$(printf "scale = 2; ( %s ) / %s\n" "$carbs" "$icr_result" | bc | tr -d '\n') || {
            echo "Invalid from equation: ( $carbs ) / $icr_result" | to_color.sh red >&2
        }

        map.sh -m set diab.carbs $carbs
        map.sh -m inc diab.insulin_amount "$result"
    else
        map.sh -m set diab.carbs 0
    fi


    if [[ $expanded_amount != $amount ]]; then
        printf "Expanded amount: " | to_color.sh yellow >&2
        echo "$expanded_amount" | to_color.sh blue >&2
    fi

    local instant="$(map.sh -m diab.instant)"

    local instant_delay
    instant_delay="$(printf 'scale = 0; %s / 8\n' $instant | bc | tr -d '\n')" || {
        echo "Invalid instant delay equation: $instant / <constant>" | to_color.sh red >&2
    }
    inc_delay "$instant_delay"

    if (( $instant > 0 )); then
        printf "Instant carbs: " | to_color.sh yellow
        echo "$instant" | to_color.sh blue
    fi
}

main "$@"
