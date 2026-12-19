##### ALIASES #####
alias invim='nvim $(fzf -m --preview="bat --color=always {}")'
alias inano='nano $(fzf -m --preview="bat --color=always {}")'
alias ivim='vim $(fzf -m --preview="bat --color=always {}")'
alias icode='code $(fzf -m --preview="bat --color=always {}")'
alias lss='ls -a'
alias ls='eza -lh --icons'
alias setupstarship='chsh -s $(which zsh) && curl -sS https://starship.rs/install.sh | sh && starship preset catppuccin-powerline -o ~/.config/starship.toml && git clone https://github.com/zsh-users/zsh-autosuggestions ~/.zsh/zsh-autosuggestions && git clone https://github.com/zsh-users/zsh-syntax-highlighting.git ~/.zsh/zsh-syntax-highlighting'
alias setupgit='brew install git gh git-lfs'
alias setupbrew='/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"'
alias lg='lazygit'
##### PATH & HOMEBREW #####
export PATH="$HOME/.local/bin:$PATH"

if [ -d "/home/linuxbrew/.linuxbrew" ]; then
  eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv)"
fi

##### FZF & STARSHIP #####
command -v fzf >/dev/null 2>&1 && source <(fzf --zsh)
command -v starship >/dev/null 2>&1 && eval "$(starship init zsh)"

##### NVM & PNPM #####
export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"

export PNPM_HOME="$HOME/.local/share/pnpm"
case ":$PATH:" in
  *":$PNPM_HOME:"*) ;;
  *) export PATH="$PNPM_HOME:$PATH" ;;
esac

# >>> conda initialize >>>
__conda_setup="$("$HOME/miniconda3/bin/conda" 'shell.zsh' 'hook' 2> /dev/null)"
if [ $? -eq 0 ]; then
    eval "$__conda_setup"
else
    if [ -f "$HOME/miniconda3/etc/profile.d/conda.sh" ]; then
        . "$HOME/miniconda3/etc/profile.d/conda.sh"
    else
        export PATH="$HOME/miniconda3/bin:$PATH"
    fi
fi
unset __conda_setup
# <<< conda initialize <<<

##### ZSH PLUGINS (Syntax highlighting must remain last) #####
ZSH_CUSTOM="$HOME/.zsh"
[ -f "$ZSH_CUSTOM/zsh-autosuggestions/zsh-autosuggestions.zsh" ] && source "$ZSH_CUSTOM/zsh-autosuggestions/zsh-autosuggestions.zsh"
[ -f "$ZSH_CUSTOM/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh" ] && source "$ZSH_CUSTOM/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh"
