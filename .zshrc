#
# Executes commands at the start of an interactive session.
#

typeset -U path fpath

# Resolve Homebrew prefix without spawning `brew --prefix`
_brew_prefix="${HOMEBREW_PREFIX:-}"
if [[ -z "$_brew_prefix" ]]; then
  if [[ -x /opt/homebrew/bin/brew ]]; then
    _brew_prefix="/opt/homebrew"
  elif [[ -x /usr/local/bin/brew ]]; then
    _brew_prefix="/usr/local"
  elif (( $+commands[brew] )); then
    _brew_prefix="$(brew --prefix)"
  fi
fi

if [[ -n "$_brew_prefix" ]]; then
  path=("$_brew_prefix/bin" "$_brew_prefix/sbin" $path)
  fpath=("$_brew_prefix/share/zsh/site-functions" $fpath)
fi

# Try to correct the spelling of commands
setopt correct

# Smartcase tab completion
zstyle ':completion:*' matcher-list 'm:{[:lower:]}={[:upper:]}'

# Enable the default zsh completions
autoload -Uz compinit && compinit

# Enable colorized output for `ls` command
alias ls="ls -G"

# Set default editor
export EDITOR="code --wait"

# Starship (https://github.com/starship/starship)
if command -v starship &>/dev/null; then
  eval "$(starship init zsh)"
fi

# 1Password CLI completions (Homebrew installs these automatically on macOS)
if (( ! $+_comps[op] )) && command -v op &>/dev/null; then
  eval "$(op completion zsh)"; compdef _op op
fi

# zoxide (https://github.com/ajeetdsouza/zoxide)
if command -v zoxide &>/dev/null; then
  eval "$(zoxide init zsh)"
fi

# Interactive plugins (zsh-syntax-highlighting must load last)
case "$OSTYPE" in
  darwin*) _plugin_prefix="${_brew_prefix:-/opt/homebrew}" ;;
  linux*) _plugin_prefix="/usr" ;;
  *) _plugin_prefix="" ;;
esac

if [[ -n "$_plugin_prefix" ]]; then
  # zsh-autosuggestions (https://github.com/zsh-users/zsh-autosuggestions)
  if [[ -f "$_plugin_prefix/share/zsh-autosuggestions/zsh-autosuggestions.zsh" ]]; then
    source "$_plugin_prefix/share/zsh-autosuggestions/zsh-autosuggestions.zsh"
    ZSH_AUTOSUGGEST_BUFFER_MAX_SIZE=20
    ZSH_AUTOSUGGEST_HISTORY_IGNORE="git *|cd *"
  fi

  # zsh-syntax-highlighting (https://github.com/zsh-users/zsh-syntax-highlighting)
  if [[ -f "$_plugin_prefix/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh" ]]; then
    source "$_plugin_prefix/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh"
  fi
fi
unset _brew_prefix _plugin_prefix
