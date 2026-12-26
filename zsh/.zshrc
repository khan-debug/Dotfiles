##### PATH & HOMEBREW #####
[[ -x /home/linuxbrew/.linuxbrew/bin/brew ]] && eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv)"
export PNPM_HOME="$HOME/.local/share/pnpm"
typeset -U path                                  # no duplicate PATH entries
path=("$HOME/.local/bin" "$PNPM_HOME" $path)

##### SHELL #####
HISTFILE=~/.zsh_history HISTSIZE=50000 SAVEHIST=50000
setopt SHARE_HISTORY HIST_IGNORE_ALL_DUPS CORRECT
autoload -Uz compinit && compinit

##### ALIASES #####
if (( $+commands[eza] )); then
  alias ls='eza -lh --icons' lss='eza -lha --icons'
fi
alias lg='lazygit'

# pick files with fzf, open in the given editor (does nothing if cancelled)
fo() {
  local f=("${(@f)$(fzf -m --preview='bat --color=always {}')}")
  [[ -n $f[1] ]] && "$1" "${f[@]}"
}
alias invim='fo nvim' inano='fo nano' ivim='fo vim' icode='fo code'

##### DEV TOOLS (load only if installed) #####
export NVM_DIR="$HOME/.nvm"
[[ -s $NVM_DIR/nvm.sh ]] && source "$NVM_DIR/nvm.sh"
[[ -x $HOME/miniconda3/bin/conda ]] && eval "$("$HOME/miniconda3/bin/conda" shell.zsh hook)"

##### PROMPT & PLUGINS (syntax highlighting stays last) #####
(( $+commands[fzf] ))      && source <(fzf --zsh 2>/dev/null)
(( $+commands[starship] )) && eval "$(starship init zsh)"
for p in zsh-autosuggestions zsh-syntax-highlighting; do
  [[ -f ~/.zsh/$p/$p.zsh ]] && source ~/.zsh/$p/$p.zsh
done
