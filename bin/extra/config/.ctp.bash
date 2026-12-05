# ==============================================================================
# Catppuccin All-in-One Prompt, Terminal & CLI Switcher
# ==============================================================================

# 1. Capture Real Exit Status (prevents __ctp_git_branch from overwriting $?)
if [[ -z "$PROMPT_COMMAND" ]]; then
    PROMPT_COMMAND='__CTP_LAST_EXIT=$?'
else
    PROMPT_COMMAND="__CTP_LAST_EXIT=\$?; ${PROMPT_COMMAND}"
fi

__ctp_exit_code() {
    [[ $__CTP_LAST_EXIT -ne 0 ]] && echo " [${__CTP_LAST_EXIT}]"
}

# 2. Dynamic Git Branch Helper
__ctp_git_branch() {
    local branch
    branch=$(git symbolic-ref --short HEAD 2>/dev/null || git rev-parse --short HEAD 2>/dev/null)
    [[ -n "$branch" ]] && echo " (${branch})"
}

# 3. Sync CLI Tools (LS_COLORS via vivid, bat, fzf, delta)
__ctp_sync_cli_tools() {
    local flavor="$1"
    local cap_flavor="${flavor^}" # Mocha, Macchiato, Frappe, Latte

    # LS_COLORS via vivid
    if command -v vivid &>/dev/null; then
        export LS_COLORS="$(vivid generate "catppuccin-${flavor}")"
    fi

    # bat & delta
    export BAT_THEME="Catppuccin ${cap_flavor}"
    export DELTA_FEATURES="+catppuccin-${flavor}"

    # fzf
    case "$flavor" in
        latte)
            export FZF_DEFAULT_OPTS=" \
--color=bg+:#ccd0da,bg:#eff1f5,spinner:#dc8a78,hl:#d20f39 \
--color=fg:#4c4f69,header:#d20f39,info:#8839ef,pointer:#dc8a78 \
--color=marker:#7287fd,fg+:#4c4f69,prompt:#8839ef,hl+:#d20f39 \
--color=selected-bg:#bcc0cc \
--multi"
            ;;
        frappe)
            export FZF_DEFAULT_OPTS=" \
--color=bg+:#414559,bg:#303446,spinner:#f2d5cf,hl:#e78284 \
--color=fg:#c6d0f5,header:#e78284,info:#ca9ee6,pointer:#f2d5cf \
--color=marker:#babbf1,fg+:#c6d0f5,prompt:#ca9ee6,hl+:#e78284 \
--color=selected-bg:#51576d \
--multi"
            ;;
        macchiato)
            export FZF_DEFAULT_OPTS=" \
--color=bg+:#363a4f,bg:#24273a,spinner:#f4dbd6,hl:#ed8796 \
--color=fg:#cad3f5,header:#ed8796,info:#c6a0f6,pointer:#f4dbd6 \
--color=marker:#b7bdf8,fg+:#cad3f5,prompt:#c6a0f6,hl+:#ed8796 \
--color=selected-bg:#494d64 \
--multi"
            ;;
        mocha)
            export FZF_DEFAULT_OPTS=" \
--color=bg+:#313244,bg:#1e1e2e,spinner:#f5e0dc,hl:#f38ba8 \
--color=fg:#cdd6f4,header:#f38ba8,info:#cba6f7,pointer:#f5e0dc \
--color=marker:#b4befe,fg+:#cdd6f4,prompt:#cba6f7,hl+:#f38ba8 \
--color=selected-bg:#45475a \
--multi"
            ;;
    esac
}

# 4. Sync Terminal Emulator (Konsole D-Bus, Kitty, Alacritty, Foot, GNOME)
__ctp_sync_terminal() {
    local flavor="$1"
    local sync_all="$2"
    local cap_flavor="${flavor^}"

    # Konsole (switches active tab or --all tabs/windows via D-Bus + sets default)
    if [[ -n "$KONSOLE_DBUS_SERVICE" ]] || pgrep -x konsole &>/dev/null; then
        local prof_name="Catppuccin-${cap_flavor}"
        local qdbus_cmd
        qdbus_cmd=$(command -v qdbus6 || command -v qdbus)

        if [[ -n "$qdbus_cmd" ]]; then
            if [[ "$sync_all" == "true" ]]; then
                local svc sess
                for svc in $("$qdbus_cmd" 2>/dev/null | grep 'org.kde.konsole'); do
                    for sess in $("$qdbus_cmd" "$svc" 2>/dev/null | grep -E '^/Sessions/[0-9]+$'); do
                        "$qdbus_cmd" "$svc" "$sess" org.kde.konsole.Session.setProfile "$prof_name" &>/dev/null
                    done
                done
            elif [[ -n "$KONSOLE_DBUS_SERVICE" && -n "$KONSOLE_DBUS_SESSION" ]]; then
                "$qdbus_cmd" "$KONSOLE_DBUS_SERVICE" "$KONSOLE_DBUS_SESSION" org.kde.konsole.Session.setProfile "$prof_name" &>/dev/null
            fi
        fi

        if [[ -f "$HOME/.config/konsolerc" ]]; then
            sed -i "s|^DefaultProfile=.*|DefaultProfile=${prof_name}.profile|g" "$HOME/.config/konsolerc"
        fi
    fi

    # Kitty
    if [[ "$TERM" == "xterm-kitty" ]] && command -v kitten &>/dev/null; then
        kitten themes --reload-in=all "Catppuccin-${cap_flavor}" &>/dev/null
    fi

    # Alacritty
    local config_file="$HOME/.config/alacritty/alacritty.toml"
    local themes_dir=".config/alacritty/themes/themes"
    if [[ -f "$config_file" && -f "$HOME/$themes_dir/catppuccin_${1}.toml" ]]; then
        sed -i "s|$themes_dir/[^/]*.toml|$themes_dir/catppuccin_${1}.toml|g" "$config_file"
    fi

    # Foot
    local foot_cfg="$HOME/.config/foot/foot.ini"
    local foot_theme="$HOME/.config/foot/catppuccin-${flavor}.ini"
    if [[ -f "$foot_cfg" && -f "$foot_theme" ]]; then
        sed -i "s|catppuccin-[a-z]*\.ini|catppuccin-${flavor}.ini|g" "$foot_cfg"
    fi

    # GNOME Terminal
    if [[ -n "$GNOME_TERMINAL_SCREEN" ]] && command -v gsettings &>/dev/null; then
        local target_name="Catppuccin ${cap_flavor}"
        local uuids uuid prof_name
        uuids=$(gsettings get org.gnome.Terminal.ProfilesList list 2>/dev/null | tr -d "[]',")
        for uuid in $uuids; do
            prof_name=$(gsettings get "org.gnome.Terminal.Legacy.Profile:/org/gnome/terminal/legacy/profiles:/:${uuid}/" visible-name 2>/dev/null | tr -d "'")
            if [[ "$prof_name" == "$target_name" ]]; then
                gsettings set org.gnome.Terminal.ProfilesList default "$uuid" &>/dev/null
                break
            fi
        done
    fi
}

# 5. Main Theme Switcher Command
ctp() {
    local flavor=""
    local sync_all="false"
    local state_file="$HOME/.cache/ctp_prompt_flavor"

    for arg in "$@"; do
        case "${arg,,}" in
            --all|-a)
                sync_all="true"
                ;;
            mocha|macchiato|frappe|frappé|latte)
                flavor="${arg,,}"
                [[ "$flavor" == "frappé" ]] && flavor="frappe"
                ;;
            *)
                echo "Usage: ctp [mocha|macchiato|frappe|latte] [--all|-a]"
                return 1
                ;;
        esac
    done

    # Cycle to next flavor if none specified
    if [[ -z "$flavor" ]]; then
        case "$CTP_CURRENT_FLAVOR" in
            mocha)     flavor="macchiato" ;;
            macchiato) flavor="frappe" ;;
            frappe)    flavor="latte" ;;
            *)         flavor="mocha" ;;
        esac
    fi

    local c_mauve c_red c_peach c_teal c_lavender c_blue c_subtext
    local c_reset='\[\e[0m\]'

    case "$flavor" in
        latte)
            c_mauve='\[\e[38;2;136;57;239m\]'
            c_red='\[\e[38;2;210;15;57m\]'
            c_peach='\[\e[38;2;254;100;11m\]'
            c_teal='\[\e[38;2;23;146;153m\]'
            c_lavender='\[\e[38;2;114;135;253m\]'
            c_blue='\[\e[38;2;30;102;245m\]'
            c_subtext='\[\e[38;2;108;111;133m\]'
            ;;
        frappe)
            c_mauve='\[\e[38;2;202;158;230m\]'
            c_red='\[\e[38;2;231;130;132m\]'
            c_peach='\[\e[38;2;239;159;118m\]'
            c_teal='\[\e[38;2;129;200;190m\]'
            c_lavender='\[\e[38;2;186;187;241m\]'
            c_blue='\[\e[38;2;140;170;238m\]'
            c_subtext='\[\e[38;2;165;173;206m\]'
            ;;
        macchiato)
            c_mauve='\[\e[38;2;198;160;246m\]'
            c_red='\[\e[38;2;237;135;150m\]'
            c_peach='\[\e[38;2;245;169;127m\]'
            c_teal='\[\e[38;2;139;213;202m\]'
            c_lavender='\[\e[38;2;183;189;248m\]'
            c_blue='\[\e[38;2;138;173;244m\]'
            c_subtext='\[\e[38;2;165;173;203m\]'
            ;;
        mocha)
            c_mauve='\[\e[38;2;203;166;247m\]'
            c_red='\[\e[38;2;243;139;168m\]'
            c_peach='\[\e[38;2;250;179;135m\]'
            c_teal='\[\e[38;2;148;226;213m\]'
            c_lavender='\[\e[38;2;180;190;254m\]'
            c_blue='\[\e[38;2;137;180;250m\]'
            c_subtext='\[\e[38;2;166;173;200m\]'
            ;;
    esac

    export CTP_CURRENT_FLAVOR="$flavor"
    mkdir -p "$HOME/.cache" && echo "$flavor" > "$state_file"

    # Build Root-Aware PS1
    local git_seg="${c_peach}\$(__ctp_git_branch)"
    local err_seg="${c_red}\$(__ctp_exit_code)"

    if [[ $EUID -eq 0 ]]; then
        PS1="${c_red}[${c_red}\u${c_subtext}@${c_lavender}\h ${c_blue}\W${c_red}]${git_seg}${err_seg}${c_red}\#${c_reset} "
    else
        PS1="${c_mauve}[${c_teal}\u${c_subtext}@${c_lavender}\h ${c_blue}\W${c_mauve}]${git_seg}${err_seg}${c_mauve}\$${c_reset} "
    fi

    # Sync CLI tools and terminal emulator
    __ctp_sync_cli_tools "$flavor"
    __ctp_sync_terminal "$flavor" "$sync_all"
}

# 6. Tab-Completion for ctp theme
_ctp_theme_completions() {
    local cur="${COMP_WORDS[COMP_CWORD]}"
    if [[ $COMP_CWORD -le 2 ]]; then
        COMPREPLY=($(compgen -W "mocha macchiato frappe latte --all" -- "$cur"))
    fi
}
complete -F _ctp_theme_completions ctp

# 7. Restore Last Active Flavor on Shell Startup
if [[ -f "$HOME/.cache/ctp_prompt_flavor" ]]; then
    ctp "$(cat "$HOME/.cache/ctp_prompt_flavor")"
else
    ctp mocha
fi

# 8. Set up alacritty theme
atp() {
    local config_file="$HOME/.config/alacritty/alacritty.toml"
    local themes_dir=".config/alacritty/themes/themes"
    if [[ -f "$config_file" && -f "$HOME/$themes_dir/${1}.toml" ]]; then
        sed -i "s|$themes_dir/[^/]*.toml|$themes_dir/${1}.toml|g" "$config_file"
    fi
}

# 9. Tab-Completion for alacritty theme
_atp_theme_completions() {
    local cur="${COMP_WORDS[COMP_CWORD]}"
    if [[ $COMP_CWORD -le 2 ]]; then
       bind 'set completion-query-items 200'
       bind 'set page-completions off'
       words=$(ls -1 $HOME/.config/alacritty/themes/themes | sed 's/\.[^.]*$//')
       COMPREPLY=($(compgen -W "$words" -- "$cur"))
    fi
}
complete -F _atp_theme_completions atp

