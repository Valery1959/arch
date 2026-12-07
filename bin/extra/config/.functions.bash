#!/usr/bin/env bash

[ -z $EDITOR ] && export EDITOR=nvim

export FZF_DEFAULT_COMMAND="fd --type d"

# fuzzy search directories or files with preview
# use tree or bat to preview directories or files 
___fuzzy_search_dir___() {

  fzf --query "${*:-}" \
    --prompt 'Dirs> ' \
    --color 'header:italic' \
    --header 'Ctrl-t: toggle Files/Dirs, Ctrl-o: toggle preview, Ctrl-p: preview up|down|right' \
    --bind 'ctrl-t:transform:[[ ! $FZF_PROMPT =~ Files ]] &&
            echo "change-prompt(Files> )+reload(fd --type f)" ||
            echo "change-prompt(Dirs> )+reload(fd --type d)"' \
    --bind 'ctrl-o:toggle-preview' \
    --bind 'ctrl-p:change-preview-window(up|down|right)' \
    --preview '[[ $FZF_PROMPT =~ Files ]] && bat --color=always {} || tree {}' \
    --preview-window '40%,border-sharp'
}

# change current directory / edit file / view file dependencies
ccd() {
  [ -z "$1" ] || { cd "$1"; shift; }

  d=$(___fuzzy_search_dir___ $@); [ -z $d ] && return

  [ -d "$d" ] && { builtin cd -- $d; return; }

  f=$(file "$d")
  case "$f" in
     *ASCII*|*text*) builtin cd -- "$(dirname $d)"; $EDITOR "$(basename $d)" ;;
     *ELF*|*binary*) ldd "$d" ;;
     *) echo "Unknown file type: $f" ;;
  esac
}

# Two-phase file filtering with rg(ripgrep) and fzf
# 1. Search for text in files using rg
# 2. Interactively restart rg with reload action
# 3. Switch between Ripgrep mode and fzf filtering mode by Ctrl-t
# 4. Open the file in Vim
rff() {
  rm -f /tmp/rg-fzf-{r,f}
  RG_PREFIX="rg --column --line-number --no-heading --color=always --smart-case"
  INITIAL_QUERY="${*:-}"
  : | fzf --ansi --disabled --query "$INITIAL_QUERY" \
    --prompt 'rg> ' \
    --color "header:italic,hl:-1:underline,hl+:-1:underline:reverse" \
    --header 'Ctrl-t: toggle rg/fzf, Ctrl-o: toggle preview, Ctrl-p: preview up|down|right' \
    --delimiter : \
    --bind "start:reload:$RG_PREFIX {q}" \
    --bind "change:reload:sleep 0.1; $RG_PREFIX {q} || true" \
    --bind 'ctrl-t:transform:[[ ! $FZF_PROMPT =~ rg ]] &&
      echo "rebind(change)+change-prompt(rg> )+disable-search+transform-query:echo \{q} > /tmp/rg-fzf-f; cat /tmp/rg-fzf-r" ||
      echo "unbind(change)+change-prompt(fzf> )+enable-search+transform-query:echo \{q} > /tmp/rg-fzf-r; cat /tmp/rg-fzf-f"' \
    --bind 'ctrl-o:toggle-preview' \
    --bind 'ctrl-p:change-preview-window(up|down|right)' \
    --preview 'bat --color=always {1} --highlight-line {2}' \
    --preview-window '60%,border-sharp' \
    --bind 'enter:become(nvim {1} +{2})'
}

cdp() {
  ccd /shared/projects $1; nvim .
}

y() {
  which yazi > /dev/null 2>&1; [ $? -ne 0 ] && { echo "yazi not found"; return 1; }
  local tmp="$(mktemp -t "yazi-cwd.XXXXXX")" cwd
  yazi "$@" --cwd-file="$tmp"
  if cwd="$(command cat -- "$tmp")" && [ -n "$cwd" ] && [ "$cwd" != "$PWD" ]; then
  builtin cd -- "$cwd"
  fi
  rm -f -- "$tmp"
}

# Change theme in Konsole, Kitty, and Alacritty
cct() {

   [[ -z "$__ctp_current_terminal__" ]] || [[ -z "$@" ]] && return 0

   case "$__ctp_current_terminal__" in
      konsole)
         local prof_name=""
         local sync_all="false"
         for arg in "$@"; do
            case "${arg}" in
               --all|-a) sync_all="true" ;;
               *) prof_name="${arg}" ;;
            esac
         done

         if [ ! -f $HOME/.local/share/konsole/${prof_name}.profile ] ; then
            echo "Usage: cct <profile name> [--all|-a]"; return 1
         fi

         # switch active tab or --all tabs/windows via D-Bus
         local qdbus_cmd=$(command -v qdbus6 || command -v qdbus);  [ -z "$qdbus_cmd" ] && return 1
         local qsess_cmd="org.kde.konsole.Session.setProfile"

         if [[ "$sync_all" == "true" ]]; then
            local svc sess
            for svc in $("$qdbus_cmd" 2>/dev/null | grep 'org.kde.konsole'); do
               for sess in $("$qdbus_cmd" "$svc" 2>/dev/null | grep -E '^/Sessions/[0-9]+$'); do
                  "$qdbus_cmd" "$svc" "$sess" $qsess_cmd "$prof_name" &>/dev/null
               done
            done
         elif [[ -n "$KONSOLE_DBUS_SERVICE" && -n "$KONSOLE_DBUS_SESSION" ]]; then
            "$qdbus_cmd" "$KONSOLE_DBUS_SERVICE" "$KONSOLE_DBUS_SESSION" $qsess_cmd "$prof_name" &>/dev/null
         fi

         if [[ -f "$HOME/.config/konsolerc" ]]; then
            sed -i "s|^DefaultProfile=.*|DefaultProfile=${prof_name}.profile|g" "$HOME/.config/konsolerc"
         fi ;;
      kitty)
        local kitty_profile=""
        case "$1" in
           Breeze)                kitty_profile="Konsole Breeze Dark." ;;
           Campbell|Catppuccin-*) kitty_profile="$1" ;;
           *)    echo "Usage: cct <profile name>"; return 1 ;;
        esac
        kitten themes --reload-in=all "$kitty_profile" &>/dev/null ;;
      alacritty)
         local config_file="$HOME/.config/alacritty/alacritty.toml"
         local themes_dir=".config/alacritty/themes/themes"
         [ -f "$config_file" ]                || { echo "Missing $config_file file"; return 1; }
         [ -f "$HOME/$themes_dir/${1}.toml" ] || { echo "Usage: cct <profile name>"; return 1; }
         sed -i "s|$themes_dir/[^/]*.toml|$themes_dir/${1}.toml|g" "$config_file" ;;
   esac
}

# Define and overwrite prompt, identify and export terminal
__cct_identify_prompt_terminal__() {

   local c_white='\[\e[00;37m\]'; local c_green='\[\e[01;32m\]'; local c_blue='\[\e[01;34m\]'
   local e='\[\e[00m\]' # reset

   if [ -n "$SSH_CLIENT" ] || [ -n "$SSH_TTY" ]; then
     export PS1="$c_green\u@\h$e: $c_blue\w$e\$ "
     return 0
   fi

   export PS1="$c_white\u@\h$e: $c_blue\w$e\$ "

   [ -z "$__ctp_current_terminal__" ] || return 0

   local termn=""; local emsg=""; local procs=(); local ptree=$(pstree -s -A $$)
   IFS='|' read -ra procs <<< "${ptree//---/|}"
   for proc in "${procs[@]}"
   do
      case $proc in
         alacritty|konsole|kitty) termn="$proc" ;;
         tmux*)              emsg=" under tmux" ;;
      esac
   done
   [[ -z "$termn" ]] && { echo "cannot identify terminal$emsg"; return 0; }

   export __ctp_current_terminal__=$termn

   complete -F _cct_theme_completions cct
}

# get all konsile profiles installed
_cct_konsole_profiles__() {
  \ls -1 $HOME/.local/share/konsole | grep -E "^.*\.profile$" | sed 's/\.[^.]*$//'
}

# Change terminal theme completions
_cct_theme_completions() {
   local cur="${COMP_WORDS[COMP_CWORD]}"
   if [[ $COMP_CWORD -le 2 ]]; then
      case "$__ctp_current_terminal__" in
         konsole)   words="$(_cct_konsole_profiles__) --all" ;;
         kitty)     words="$(_cct_konsole_profiles__ | grep -E '^Breeze$|^Campbell$|^Catppuccin-.*$')" ;;
         alacritty) bind 'set completion-query-items 200'
                    bind 'set page-completions off'
                    words=$(\ls -1 $HOME/.config/alacritty/themes/themes | sed 's/\.[^.]*$//') ;;
      esac
      COMPREPLY=($(compgen -W "$words" -- "$cur"))
   fi
}

__cct_identify_prompt_terminal__

#complete -F _cct_theme_completions cct
