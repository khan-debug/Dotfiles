##### PATH #####
typeset -U path                                  # no duplicate PATH entries
path=("$HOME/.local/bin" $path)

##### ENVIRONMENT VARIABLES #####
export EDITOR=nvim
export VISUAL=nvim
export SUDO_EDITOR=nvim
export FCEDIT=nvim
export TERMINAL=alacritty
export BROWSER=com.brave.Browser

if (( $+commands[bat] )); then
  export MANPAGER="sh -c 'col -bx | bat -l man -p'"
  export PAGER=bat
fi

if (( $+commands[fzf] )); then
  export FZF_DEFAULT_OPTS="$FZF_DEFAULT_OPTS \
    --info=inline-right \
    --ansi \
    --layout=reverse \
    --border=rounded \
    --color=border:#27a1b9 \
    --color=fg:#c0caf5 \
    --color=gutter:#16161e \
    --color=header:#ff9e64 \
    --color=hl+:#2ac3de \
    --color=hl:#2ac3de \
    --color=info:#545c7e \
    --color=marker:#ff007c \
    --color=pointer:#ff007c \
    --color=prompt:#2ac3de \
    --color=query:#c0caf5:regular \
    --color=scrollbar:#27a1b9 \
    --color=separator:#ff9e64 \
    --color=spinner:#ff007c \
  "
fi

##### HISTORY #####
HISTFILE=~/.zsh_history
HISTSIZE=50000
SAVEHIST=$HISTSIZE
HISTDUP=erase
setopt APPEND_HISTORY
setopt SHARE_HISTORY
setopt HIST_IGNORE_SPACE
setopt HIST_IGNORE_DUPS
setopt HIST_IGNORE_ALL_DUPS
setopt HIST_SAVE_NO_DUPS
setopt HIST_FIND_NO_DUPS

##### ZSH OPTIONS #####
setopt AUTOCD
setopt CORRECT
setopt INTERACTIVE_COMMENTS
setopt MAGIC_EQUAL_SUBST
setopt NONOMATCH
setopt NOTIFY
setopt NUMERIC_GLOB_SORT
setopt PROMPT_SUBST

##### ZINIT BOOTSTRAP #####
if [[ ! -f $HOME/.local/share/zinit/zinit.git/zinit.zsh ]]; then
  print -P "%F{33} %F{220}Installing %F{33}ZDHARMA-CONTINUUM%F{220} Initiative Plugin Manager (%F{33}zdharma-continuum/zinit%F{33})…%f"
  command mkdir -p "$HOME/.local/share/zinit" && command chmod g-rwX "$HOME/.local/share/zinit"
  command git clone https://github.com/zdharma-continuum/zinit "$HOME/.local/share/zinit/zinit.git" && \
      print -P "%F{33} %F{34}Installation successful.%f%b" || \
      print -P "%F{160} The clone has failed.%f%b"
fi

source "$HOME/.local/share/zinit/zinit.git/zinit.zsh"
autoload -Uz _zinit
(( ${+_comps} )) && _comps[zinit]=_zinit

##### COMPLETION STYLING & INIT #####
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Za-z}'
zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"
zstyle ':completion:*' menu no
zstyle ':fzf-tab:complete:cd:*' fzf-preview 'ls --color $realpath'
zstyle ':fzf-tab:complete:__zoxide_z:*' fzf-preview 'ls --color $realpath'
zstyle ':completion:*:*:docker:*' option-stacking yes
zstyle ':completion:*:*:docker-*:*' option-stacking yes

zinit light zsh-users/zsh-completions            # before compinit, so it is picked up
autoload -Uz compinit && compinit
zinit cdreplay -q

##### ZINIT PLUGINS (syntax highlighting stays last) #####
# zsh-vi-mode resets key bindings when it starts, so load fzf's after it
load_fzf_keys() {
  (( $+commands[fzf] )) || return 0
  if fzf --zsh &>/dev/null; then source <(fzf --zsh)
  else   # older distro fzf has no --zsh
    for f in /usr/share/doc/fzf/examples/key-bindings.zsh(N); do source $f; done
  fi
}
zvm_after_init_commands+=(load_fzf_keys)

zinit light jeffreytse/zsh-vi-mode
zinit light Aloxaf/fzf-tab
zinit light zsh-users/zsh-autosuggestions
zinit light zsh-users/zsh-syntax-highlighting

##### PROMPT #####
(( $+commands[starship] )) && eval "$(starship init zsh)"

##### ALIASES #####
alias ..='cd ..'
alias c='clear'
alias cp='cp -iv'
alias egrep='egrep --color=auto'
alias fgrep='fgrep --color=auto'
alias grep='grep --color=auto'
alias lg='lazygit'
alias mkdir='mkdir -pv'
alias mv='mv -iv'
alias q='exit'
alias rm='rm -iv'
alias rmdir='rmdir -v'

if (( $+commands[eza] )); then
  alias ls='eza -lh --icons' lss='eza -lha --icons'
fi
