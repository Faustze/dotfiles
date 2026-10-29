# ~/.zshrc

# --- PATH ----------------------------------------------------------------
# Собирается первым делом: starship и остальное из ~/.local/bin должны быть
# в PATH уже к моменту `starship init` ниже. На десктопе это спасал
# ~/.profile (его читает графический логин), в WSL его не читает никто —
# /etc/zsh/zprofile пуст, а zsh ~/.profile не смотрит вообще.
#
# typeset -U держит записи уникальными: без него вложенный zsh (tmux,
# :terminal в nvim) дублирует весь блок на каждом уровне.
typeset -U path PATH

# .NET: snap-установка на десктопе, обычная в WSL. DOTNET_ROOT нужен
# сторонним .NET-тулам из Mason (csharpier, netcoredbg) — без него они не
# находят рантайм.
for _root in /var/snap/dotnet/common/dotnet /usr/local/share/dotnet "$HOME/.dotnet"; do
  if [ -x "$_root/dotnet" ]; then
    export DOTNET_ROOT="$_root"
    break
  fi
done
unset _root

# Репозиторий один на все машины, поэтому каждый каталог добавляется только
# если он существует: go стоит в ~/.local/go на десктопе и системный в WSL,
# kimi-code и dotnet tools есть не везде. Порядок в списке = приоритет.
_extra_path=()
for _dir in \
  "$HOME/.local/bin" \
  "$HOME/.local/go/bin" \
  "$HOME/go/bin" \
  "$HOME/.kimi-code/bin" \
  "$HOME/.dotnet/tools" \
  "$DOTNET_ROOT"
do
  [ -n "$_dir" ] && [ -d "$_dir" ] && _extra_path+=("$_dir")
done
path=($_extra_path $path)
unset _dir _extra_path
export PATH

# --- History -----------------------------------------------------------
HISTFILE="$HOME/.zsh_history"
HISTSIZE=50000
SAVEHIST=50000
setopt EXTENDED_HISTORY
setopt HIST_EXPIRE_DUPS_FIRST
setopt HIST_IGNORE_DUPS
setopt HIST_IGNORE_SPACE
setopt HIST_VERIFY
setopt SHARE_HISTORY
setopt APPEND_HISTORY
setopt INC_APPEND_HISTORY

# --- General shell behavior --------------------------------------------
setopt AUTO_CD
setopt CORRECT
setopt INTERACTIVE_COMMENTS
setopt NO_BEEP

# --- Completion ----------------------------------------------------------
# Каталог создаётся здесь, а не только в install.sh: без него compinit молча
# (rc=0, без единого сообщения) не пишет дамп и пересобирает весь кэш
# completion на каждом старте шелла.
ZSH_CACHE_DIR="$HOME/.cache/zsh"
[ -d "$ZSH_CACHE_DIR" ] || mkdir -p "$ZSH_CACHE_DIR"
autoload -Uz compinit
compinit -d "$ZSH_CACHE_DIR/zcompdump-$ZSH_VERSION"
zstyle ':completion:*' menu select
zstyle ':completion:*' matcher-list 'm:{a-zA-Z}={A-Za-z}'
zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"

# --- Aliases -------------------------------------------------------------
# Shared with bash — see the `shell` package. Zsh-only aliases go below the
# source line, not in that file.
[ -f "$HOME/.config/shell/aliases.sh" ] && source "$HOME/.config/shell/aliases.sh"

# --- Key bindings ----------------------------------------------------------
bindkey -e
bindkey '^[[A' up-line-or-search
bindkey '^[[B' down-line-or-search

# push-line moved off its default ^[q: tmux binds M-q to pane cycling and
# grabs the key before the shell ever sees it. ^[Q is no better — tmux takes
# M-Q too, for the reverse cycle. ^[v was free on both sides.
bindkey '^[v' push-line

# --- Plugins (cloned by install.sh into .zsh/plugins, not vendored here) ---
ZSH_PLUGIN_DIR="$HOME/.zsh/plugins"

[ -f "$ZSH_PLUGIN_DIR/zsh-autosuggestions/zsh-autosuggestions.zsh" ] && \
  source "$ZSH_PLUGIN_DIR/zsh-autosuggestions/zsh-autosuggestions.zsh"

# syntax-highlighting must be sourced last
[ -f "$ZSH_PLUGIN_DIR/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh" ] && \
  source "$ZSH_PLUGIN_DIR/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh"

# --- fzf ---------------------------------------------------------------
if command -v fzf >/dev/null 2>&1; then
  [ -f /usr/share/doc/fzf/examples/key-bindings.zsh ] && \
    source /usr/share/doc/fzf/examples/key-bindings.zsh
  [ -f /usr/share/doc/fzf/examples/completion.zsh ] && \
    source /usr/share/doc/fzf/examples/completion.zsh
fi

# --- nvm ------------------------------------------------------------------
export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"
[ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"

# --- Prompt --------------------------------------------------------------
# PATH собран в самом начале файла, так что starship из ~/.local/bin уже
# виден. Проверка — на случай машины, где его ещё не поставили.
command -v starship >/dev/null 2>&1 && eval "$(starship init zsh)"

# --- Machine-local -------------------------------------------------------
# Всё, что живёт ровно на одной машине (conda, вендорские CLI, чужие PATH),
# идёт сюда, а не в репозиторий. Файл не версионируется и отсутствует на
# новой машине — это нормально.
[ -f "$HOME/.zshrc.local" ] && source "$HOME/.zshrc.local"

# opencode
export PATH=/home/faust/.opencode/bin:$PATH
export PATH="/opt/freerdp-nightly/bin:$PATH"
# --- Proxy ---------------------------------------------------------------
# Локальный mixed-прокси xray из v2rayN (HTTP + SOCKS5 на одном порту).
# TUN/VPN не нужен: приложения ходят сюда явно, остальной трафик — напрямую.
export PROXY_ADDR="127.0.0.1:10808"
export http_proxy="http://$PROXY_ADDR"
export https_proxy="http://$PROXY_ADDR"
export all_proxy="http://$PROXY_ADDR"
export HTTP_PROXY="$http_proxy"
export HTTPS_PROXY="$https_proxy"
export ALL_PROXY="$all_proxy"
export no_proxy="localhost,127.0.0.1,::1,*.local,10.0.0.0/8,172.16.0.0/12,192.168.0.0/16"
export NO_PROXY="$no_proxy"

proxyon() {
  export PROXY_ADDR="127.0.0.1:10808"
  export http_proxy="http://$PROXY_ADDR"
  export https_proxy="http://$PROXY_ADDR"
  export all_proxy="http://$PROXY_ADDR"
  export HTTP_PROXY="$http_proxy"
  export HTTPS_PROXY="$https_proxy"
  export ALL_PROXY="$all_proxy"
  export no_proxy="localhost,127.0.0.1,::1,*.local,10.0.0.0/8,172.16.0.0/12,192.168.0.0/16"
  export NO_PROXY="$no_proxy"
  echo "proxy env -> $PROXY_ADDR"
}

proxyoff() {
  unset PROXY_ADDR http_proxy https_proxy all_proxy HTTP_PROXY HTTPS_PROXY ALL_PROXY no_proxy NO_PROXY
  echo "proxy env off"
}

proxystatus() {
  local addr="${PROXY_ADDR:-127.0.0.1:10808}"
  printf 'env:    %s\n' "${http_proxy:-off}"
  printf 'gnome:  %s\n' "$(gsettings get org.gnome.system.proxy mode 2>/dev/null || echo n/a)"
  printf 'xray:   %s\n' "$(ss -tln 2>/dev/null | grep -q '127\.0\.0\.1:10808' && echo up || echo down)"
  printf 'public: %s\n' "$(curl -s -m 8 -x "http://$addr" https://api.ipify.org 2>/dev/null || echo fail)"
}

