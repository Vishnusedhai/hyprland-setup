# ╭──────────────────────────────────────────────────────────╮
# │  hyprisland zsh                                           │
# │  prompt: starship (colors follow the wallpaper)           │
# │  plugins: autosuggestions, syntax highlighting, fzf-tab,  │
# │           history substring search, zoxide                │
# │  Personal stuff → ~/.zshrc.local (never overwritten)      │
# ╰──────────────────────────────────────────────────────────╯

[[ $- != *i* ]] && return

# ── Greeting ────────────────────────────────────────────────
# fastfetch in new terminals (not in nested shells, VS Code, or when NO_FETCH=1)
if [[ -z "$NO_FETCH" && "$TERM_PROGRAM" != "vscode" && $SHLVL -le 2 ]] && command -v fastfetch >/dev/null; then
    fastfetch
fi

# ── History ─────────────────────────────────────────────────
HISTFILE="$HOME/.zsh_history"
HISTSIZE=50000
SAVEHIST=50000
setopt EXTENDED_HISTORY SHARE_HISTORY HIST_IGNORE_ALL_DUPS HIST_IGNORE_SPACE \
       HIST_REDUCE_BLANKS HIST_VERIFY INC_APPEND_HISTORY

# ── Options ─────────────────────────────────────────────────
setopt AUTO_CD AUTO_PUSHD PUSHD_IGNORE_DUPS PUSHD_SILENT EXTENDED_GLOB \
       INTERACTIVE_COMMENTS NO_BEEP GLOB_DOTS COMPLETE_IN_WORD
WORDCHARS='*?_-.[]~=&;!#$%^(){}<>'

# ── Completion ──────────────────────────────────────────────
autoload -Uz compinit
_zcomp="${XDG_CACHE_HOME:-$HOME/.cache}/zsh/zcompdump"
mkdir -p "${_zcomp:h}"
# Rebuild the completion cache at most once a day (fast startup)
if [[ -n ${_zcomp}(#qN.mh+24) ]]; then compinit -d "$_zcomp"; else compinit -C -d "$_zcomp"; fi
zmodload zsh/complist

zstyle ':completion:*' use-cache on
zstyle ':completion:*' cache-path "${XDG_CACHE_HOME:-$HOME/.cache}/zsh/zcompcache"
zstyle ':completion:*' matcher-list 'm:{a-zA-Z}={A-Za-z}' 'r:|[._-]=* r:|=*' 'l:|=* r:|=*'
zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"
zstyle ':completion:*' menu no
zstyle ':completion:*:descriptions' format '[%d]'
zstyle ':completion:*:git-checkout:*' sort false

# ── Plugins (installed by pacman / install.sh) ──────────────
_plug() { [[ -r "$1" ]] && source "$1"; }

# fzf-tab must load after compinit and before autosuggestions
_plug "$HOME/.local/share/zsh/plugins/fzf-tab/fzf-tab.plugin.zsh" ||
_plug /usr/share/zsh/plugins/fzf-tab-git/fzf-tab.plugin.zsh ||
_plug /usr/share/zsh/plugins/fzf-tab/fzf-tab.plugin.zsh
zstyle ':fzf-tab:*' use-fzf-default-opts yes
zstyle ':fzf-tab:*' switch-group '<' '>'
zstyle ':fzf-tab:complete:cd:*' fzf-preview 'eza -1 --color=always --icons $realpath'
zstyle ':fzf-tab:complete:z:*' fzf-preview 'eza -1 --color=always --icons $realpath'
zstyle ':fzf-tab:complete:(nvim|vim|bat|cat|less):*' fzf-preview 'bat --color=always --style=numbers --line-range=:200 $realpath 2>/dev/null || eza -1 --color=always --icons $realpath'
zstyle ':fzf-tab:complete:systemctl-*:*' fzf-preview 'SYSTEMD_COLORS=1 systemctl status $word'

_plug /usr/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh
ZSH_AUTOSUGGEST_STRATEGY=(history completion)
ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE='fg=8'
ZSH_AUTOSUGGEST_BUFFER_MAX_SIZE=40

# Syntax highlighting uses terminal colors 0-15, which follow the wallpaper
typeset -A ZSH_HIGHLIGHT_STYLES
ZSH_HIGHLIGHT_HIGHLIGHTERS=(main brackets)
ZSH_HIGHLIGHT_STYLES[command]='fg=4,bold'
ZSH_HIGHLIGHT_STYLES[builtin]='fg=4'
ZSH_HIGHLIGHT_STYLES[alias]='fg=5,bold'
ZSH_HIGHLIGHT_STYLES[function]='fg=5'
ZSH_HIGHLIGHT_STYLES[precommand]='fg=6,italic'
ZSH_HIGHLIGHT_STYLES[unknown-token]='fg=1,bold'
ZSH_HIGHLIGHT_STYLES[path]='fg=12,underline'
ZSH_HIGHLIGHT_STYLES[single-quoted-argument]='fg=2'
ZSH_HIGHLIGHT_STYLES[double-quoted-argument]='fg=2'
ZSH_HIGHLIGHT_STYLES[dollar-quoted-argument]='fg=2'
ZSH_HIGHLIGHT_STYLES[single-hyphen-option]='fg=13'
ZSH_HIGHLIGHT_STYLES[double-hyphen-option]='fg=13'
ZSH_HIGHLIGHT_STYLES[comment]='fg=8,italic'
ZSH_HIGHLIGHT_STYLES[redirection]='fg=3'
ZSH_HIGHLIGHT_STYLES[commandseparator]='fg=3'
_plug /usr/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh

# Must come after syntax highlighting
_plug /usr/share/zsh/plugins/zsh-history-substring-search/zsh-history-substring-search.zsh
HISTORY_SUBSTRING_SEARCH_HIGHLIGHT_FOUND='fg=4,bold,underline'
HISTORY_SUBSTRING_SEARCH_HIGHLIGHT_NOT_FOUND='fg=1,bold'
HISTORY_SUBSTRING_SEARCH_ENSURE_UNIQUE=1

# ── Keys ────────────────────────────────────────────────────
bindkey -e
bindkey '^[[A' history-substring-search-up       # ↑ search history by what you typed
bindkey '^[[B' history-substring-search-down     # ↓
bindkey '^[OA' history-substring-search-up
bindkey '^[OB' history-substring-search-down
bindkey '^[[1;5C' forward-word                   # Ctrl+→
bindkey '^[[1;5D' backward-word                  # Ctrl+←
bindkey '^[[H' beginning-of-line                 # Home
bindkey '^[[F' end-of-line                       # End
bindkey '^[[3~' delete-char                      # Delete
bindkey '^H' backward-kill-word                  # Ctrl+Backspace
bindkey '^[[3;5~' kill-word                      # Ctrl+Delete
bindkey '^ ' autosuggest-accept                  # Ctrl+Space accepts suggestion

# Ctrl+E: edit the current command in $EDITOR
autoload -Uz edit-command-line; zle -N edit-command-line; bindkey '^E' edit-command-line

# ── Tools ───────────────────────────────────────────────────
export EDITOR="${EDITOR:-nvim}"
command -v nvim >/dev/null || export EDITOR=nano
export PAGER="less"
export LESS="-R --mouse"
export MANPAGER="sh -c 'col -bx | bat -l man -p'"
export BAT_THEME="base16"

[[ -r "$HOME/.cache/hyprisland/fzf-colors.zsh" ]] && source "$HOME/.cache/hyprisland/fzf-colors.zsh"
command -v fzf >/dev/null && source <(fzf --zsh)              # Ctrl+R history, Ctrl+T files, Alt+C cd
command -v zoxide >/dev/null && eval "$(zoxide init zsh)"     # z <dir>, zi = interactive
command -v starship >/dev/null && eval "$(starship init zsh)"

# ── Aliases ─────────────────────────────────────────────────
if command -v eza >/dev/null; then
    alias ls='eza --icons=auto --group-directories-first'
    alias ll='eza -l --icons=auto --group-directories-first --git --time-style=relative'
    alias la='eza -la --icons=auto --group-directories-first --git --time-style=relative'
    alias lt='eza --tree --level=2 --icons=auto'
fi
command -v bat >/dev/null && alias cat='bat --paging=never --style=plain'
alias grep='grep --color=auto'
alias cp='cp -iv' mv='mv -iv' rm='rm -Iv' mkdir='mkdir -pv'
# copy / move with a progress bar in the island
alias cpv='~/.config/hypr/scripts/copy.sh' mvv='~/.config/hypr/scripts/copy.sh -m'
alias ..='cd ..' ...='cd ../..' ....='cd ../../..'
alias c='clear'
alias q='exit'
alias ff='fastfetch'
alias reload='exec zsh'
alias zshrc='$EDITOR ~/.zshrc'

# Arch
alias update='~/.config/hypr/scripts/update.sh'
alias install='sudo pacman -S'
alias remove='sudo pacman -Rns'
alias search='pacman -Ss'
alias orphans='pacman -Qdtq'
alias cleanup='sudo pacman -Rns $(pacman -Qdtq) 2>/dev/null; sudo paccache -rk2 2>/dev/null; echo "✓ cleaned"'
alias mirrors='sudo reflector --latest 20 --protocol https --sort rate --save /etc/pacman.d/mirrorlist'

# hyprisland
alias wall='~/.config/hypr/scripts/wallpaper.sh'
alias theme='~/.config/hypr/scripts/theme.sh'
alias fonts='~/.config/hypr/scripts/fonts.sh'
alias keys='~/.config/hypr/scripts/keybinds.sh'
alias hyprerr='hyprctl configerrors'
alias island='pkill -x qs; qs -c island'

# ── Functions ───────────────────────────────────────────────
mkcd() { mkdir -p "$1" && cd "$1"; }

# extract anything: x file.tar.gz
x() {
    [[ -f "$1" ]] || { echo "x: '$1' is not a file"; return 1; }
    case "$1" in
        *.tar.bz2|*.tbz2) tar xjf "$1" ;;
        *.tar.gz|*.tgz)   tar xzf "$1" ;;
        *.tar.xz|*.txz)   tar xJf "$1" ;;
        *.tar.zst)        tar --zstd -xf "$1" ;;
        *.tar)            tar xf "$1" ;;
        *.bz2)            bunzip2 "$1" ;;
        *.gz)             gunzip "$1" ;;
        *.zip)            unzip "$1" ;;
        *.rar)            unrar x "$1" ;;
        *.7z)             7z x "$1" ;;
        *.zst)            unzstd "$1" ;;
        *)                echo "x: don't know how to extract '$1'" ;;
    esac
}

# Fuzzy-open a file in $EDITOR
fe() { local f; f=$(fzf --preview 'bat --color=always --style=numbers {}') && $EDITOR "$f"; }

# Fuzzy kill a process
fkill() { ps -eo pid,comm,%cpu,%mem --sort=-%cpu | fzf --header-lines=1 -m | awk '{print $1}' | xargs -r kill -${1:-15}; }

# ── Local overrides ─────────────────────────────────────────
[[ -r "$HOME/.zshrc.local" ]] && source "$HOME/.zshrc.local"
unset -f _plug
