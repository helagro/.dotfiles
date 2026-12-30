#!/bin/zsh

[[ "$PWD" == "$HOME/.dotfiles/config/tabs/"* ]] && is_special_tab=true || is_special_tab=false
$is_special_tab && [[ "$PWD" == "$HOME/.dotfiles/config/tabs/work" ]] && is_work_tab=true || is_work_tab=false

source "$HOME/.dotfiles/zshrc/first.sh"
path=("$HOME/.dotfiles/scripts/path" "$HOME/.dotfiles/scripts/path"/*(/N) $path)
typeset -U path

# ========================== SECRETS ========================= #

if [[ -d "$HOME/.dotfiles/zshrc/secret" ]]; then
    for file in "$HOME/.dotfiles/zshrc/secret/always_sourced/"*.sh(N); do
        [ -f "$file" ] && source "$file"
    done

    if ! $is_work_tab; then 
        for file in "$HOME/.dotfiles/zshrc/secret/sys/"*.sh(N); do
            [ -f "$file" ] && source "$file"
        done
    fi
fi

# ========================== SIMPLE SPECIAL WINDOWS ========================== #

if $is_special_tab; then
    if [[ "$PWD" == "$HOME/.dotfiles/config/tabs/ai"* ]]; then
        source "$HOME/.dotfiles/zshrc/special/ai.sh"
        return 0
    fi

    if [[ "$PWD" == "$HOME/.dotfiles/config/tabs/hotkey"* ]]; then
        source "$HOME/.dotfiles/zshrc/secret/sys/sys.sh"
        source "$HOME/.dotfiles/zshrc/secret/hotkey.sh"
        source "$HOME/.dotfiles/zshrc/special/hotkey.sh"

        if [[ "$PWD" == "$HOME/.dotfiles/config/tabs/hotkey/note" ]]; then
            vim $HOME/Desktop/1.md
        fi

        return 0
    fi
fi

# =================================== GENERAL ================================== #

source "$HOME/.dotfiles/zshrc/main.sh"

# ================================ ALTERED TABS ================================ #

red_mode 0 0

if $is_work_tab; then
    cd "$HOME"
else
    for file in "$HOME/.dotfiles/zshrc/sys/"*.sh(N); do
        [ -f "$file" ] && source "$file"
    done
fi

# ===================== PLATFORM SPECIFIC ==================== #

if [ "$(uname)" = "Darwin" ]; then

    if command -v brew >/dev/null 2>&1; then
        brew_prefix=$(brew --prefix)

        if [[ -f "$brew_prefix/share/zsh-autosuggestions/zsh-autosuggestions.zsh" ]] && ! $is_work_tab ; then
            source "$brew_prefix/share/zsh-autosuggestions/zsh-autosuggestions.zsh"
        fi

        if [[ -f "$brew_prefix/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh" ]]; then
            source "$brew_prefix/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh"
        fi

        unset brew_prefix
    fi

    source "$HOME/.dotfiles/zshrc/platforms/macOS.sh"

elif [ "$(uname)" = "Linux" ]; then
    source "$HOME/.dotfiles/zshrc/platforms/linux.sh"
    [[ -f "$HOME/.dotfiles/zshrc/secret/platforms/linux.sh" ]] && source "$HOME/.dotfiles/zshrc/secret/platforms/linux.sh"
fi

# ========================== COMPLEX SPECIAL TABS ========================= #

if $is_special_tab; then
    if [[ "$PWD" == "$HOME/.dotfiles/config/tabs/acts" ]]; then
        source "$HOME/.dotfiles/zshrc/special/acts.sh"
    elif [[ "$PWD" == "$HOME/.dotfiles/config/tabs/a" ]]; then
        source "$HOME/.dotfiles/zshrc/secret/a.sh"
        source "$HOME/.dotfiles/zshrc/special/a_custom.sh"
        source "$HOME/.dotfiles/zshrc/special/a.sh"
    elif [[ "$PWD" == "$HOME/.dotfiles/config/tabs/act" ]]; then
        source "$HOME/.dotfiles/zshrc/special/act.sh"
    fi
else
    source "$HOME/.dotfiles/zshrc/routine.sh"
fi

# ========================== PLUGINS ========================= #

# if command -v brew >/dev/null 2>&1 && [ -f $(brew --prefix)/opt/zsh-vi-mode/share/zsh-vi-mode/zsh-vi-mode.plugin.zsh ]; then
#     source $(brew --prefix)/opt/zsh-vi-mode/share/zsh-vi-mode/zsh-vi-mode.plugin.zsh
# fi

# =========================== LAST =========================== #


if [[ -n "$ZSH_HIGHLIGHT_STYLES" ]]; then
    ZSH_HIGHLIGHT_STYLES+=(
        single-hyphen-option 'fg=red'
        double-hyphen-option 'fg=red'
    )
fi
