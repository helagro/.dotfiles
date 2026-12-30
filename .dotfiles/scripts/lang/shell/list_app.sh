# ------------------------- LIST APPS ------------------------ #

function list_apps() {
    ls /Applications
    ls $HOME/Applications
}

apps=""
while IFS= read -r line; do
    apps=$(echo "$apps $line ;" | tr -d '\n')
done <<<"$(list_apps)"

echo "#tmp @apps $apps"
$HOME/.dotfiles/scripts/path/task/a.sh "#tmp @apps $apps"

# ------------------------- LIST BREW ------------------------ #

# Print stdin lines as brew install commands
function store_brew() {
    while IFS= read -r line; do
        [[ -n $line ]] && echo "brew install ${1:+$1 }\"$line\" -q"
    done
}

brew_pkgs="$HOME/.dotfiles/setup/macOS/brewPkgs.sh"
leaves=$(brew leaves) || exit 1
casks=$(brew list --cask) || exit 1

tmp_brew_pkgs=$(mktemp "${brew_pkgs}.tmp.XXXXXX") || exit 1
{
    echo "# Leaves"
    print -r -- "$leaves" | store_brew
    echo "# Casks"
    print -r -- "$casks" | store_brew --cask
} >"$tmp_brew_pkgs" && mv "$tmp_brew_pkgs" "$brew_pkgs"
