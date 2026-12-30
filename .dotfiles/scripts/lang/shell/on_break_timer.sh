#!/bin/zsh

source "$HOME/.dotfiles/zshrc/first.sh"

# =============================== NOTIFICATIONS ============================== #

notif=$("$HOME/.dotfiles/scripts/path/note/ob.sh" 'notif' | tail -n 1)
if [[ -n $notif ]]; then
    afplay /System/Library/Sounds/Submarine.aiff
    printf '%s' "$notif"
    exit 0
fi

# =============================== REQUIREMENTS =============================== #

# If not stiff
if ! "$MY_SCRIPTS/path/state/map.sh" -s s.stiff || map.sh -m act.current; then
  # Is at home
  loc --health &>/dev/null
  if [ $? -eq 0 ]; then
      exit 1
  fi

  # Is doing some activity
  if ! "$MY_SCRIPTS/path/state/map.sh" -m -s act.current; then
      exit 1
  fi
fi

# If is end message
if [[ $* == *'--break-end'* ]]; then
    exit 0
fi

# =============================== RANDOM TASKS =============================== #

/opt/homebrew/bin/todoist sync &

# =============================== DEPENDENCIES =============================== #

export PATH="/opt/homebrew/bin:$PATH"

if ! command -v "shuf" &>/dev/null; then
    echo "ERR: shuf command not found"
    exit 1
fi

# ============================== DISPLAY ============================= #

if ! command -v shortcuts &>/dev/null; then
    echo "ERR: shortcuts command not found (macOS only)" >&2
    return 1
fi

cal=$(echo tod | shortcuts run day --output-type public.plain-text)

if ! echo $cal | grep -Fq "full_detach"; then
    if ! echo $cal | grep -Fq "bed_time"; then
        print -n "bed_time"
        exit 0
    fi

    print -n "full_detach"
    exit 0
fi

# find items ------------------------------------------------- #

note_name="auto/remind"
[ -n "$1" ] && note_name="$1"

note=$($HOME/.dotfiles/scripts/path/note/ob.sh "$note_name")
matches=$(echo $note | $HOME/.dotfiles/scripts/path/state/state_switch.sh)

# choose one ------------------------------------------------- #

choosen_one=$(echo $matches | shuf -n 1)
print -n $choosen_one | sed 's/ \*-IF.*//g'
