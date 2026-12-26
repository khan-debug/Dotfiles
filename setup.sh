#!/usr/bin/env bash
# One-shot workstation setup: Fedora / Debian / Ubuntu / Arch. Safe to re-run.
set -euo pipefail

[[ $EUID -ne 0 ]] || { echo "Run as your normal user, not root." >&2; exit 1; }

. /etc/os-release
case " $ID ${ID_LIKE:-} " in
  *fedora*)            OS=fedora ;;
  *debian*|*ubuntu*)   OS=debian ;;
  *arch*)              OS=arch ;;
  *) echo "Unsupported distro: $ID" >&2; exit 1 ;;
esac

case $(uname -m) in
  x86_64)        NVIM_ARCH=x86_64 ;;
  aarch64|arm64) NVIM_ARCH=arm64 ;;
  *) echo "Unsupported CPU: $(uname -m)" >&2; exit 1 ;;
esac

CONF="$HOME/.config"
KEY="$HOME/.ssh/id_ed25519"
DOTFILES="$HOME/Dotfiles"
DEFAULT_DOTFILES="https://github.com/khan-debug/Dotfiles.git"
ZINIT_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/zinit/zinit.git"

say()  { printf '\n\033[1;36m==> %s\033[0m\n' "$*"; }
warn() { printf '\033[1;33m!! %s\033[0m\n' "$*" >&2; }
has()  { command -v "$1" >/dev/null 2>&1; }
ask()  { local a; read -rp "$1 [Y/n] " a; [[ ! $a =~ ^[Nn] ]]; }

pkg() {
  case $OS in
    fedora) sudo dnf install -y "$@" ;;
    debian) sudo apt-get install -y "$@" ;;
    arch)   sudo pacman -S --needed --noconfirm "$@" ;;
  esac
}

# ---------- questions (all up front) ----------
ask "Set up Git + GitHub SSH signing?"      && DO_GIT=1  || DO_GIT=0
ask "Install lazygit (native)?"             && DO_LG=1   || DO_LG=0
ask "Install JetBrainsMono Nerd Font (needed for prompt icons)?" && DO_FONT=1 || DO_FONT=0
read -rp "Dotfiles git URL [Enter = $DEFAULT_DOTFILES | 'none' = built-in zshrc]: " DOTFILES_REPO
DOTFILES_REPO=${DOTFILES_REPO:-$DEFAULT_DOTFILES}
read -rp "CLI tools [Enter = bat eza | 'none' | your own list]: " reply
CLI_PKGS=()
[[ $reply == none ]] || read -ra CLI_PKGS <<<"${reply:-bat eza}"

if (( DO_GIT )); then
  old_name=$(git config --global user.name 2>/dev/null || true)
  old_mail=$(git config --global user.email 2>/dev/null || true)
  read -rp "Git name [${old_name}]: " GIT_NAME;  GIT_NAME=${GIT_NAME:-$old_name}
  read -rp "Git email [${old_mail}]: " GIT_MAIL; GIT_MAIL=${GIT_MAIL:-$old_mail}
  [[ -n $GIT_NAME && -n $GIT_MAIL ]] || { echo "Name and email required." >&2; exit 1; }
fi

# ---------- steps ----------
install_core() {
  say "Core packages ($OS)"
  local common=(zsh git curl tar unzip fontconfig file stow)
  case $OS in
    fedora) sudo dnf upgrade -y --refresh
            pkg "${common[@]}" xz gh openssh-clients gcc make procps-ng neovim ;;
    arch)   sudo pacman -Syu --noconfirm
            pkg "${common[@]}" xz github-cli openssh base-devel neovim ;;
    debian)
      sudo apt-get update
      pkg "${common[@]}" xz-utils openssh-client build-essential procps
      # distro gh is often too old for signing keys, so use GitHub's repo
      sudo mkdir -p -m 755 /etc/apt/keyrings
      curl -fsSL https://cli.github.com/packages/githubcli-archive-keyring.gpg |
        sudo tee /etc/apt/keyrings/githubcli-archive-keyring.gpg >/dev/null
      sudo chmod go+r /etc/apt/keyrings/githubcli-archive-keyring.gpg
      echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main" |
        sudo tee /etc/apt/sources.list.d/github-cli.list >/dev/null
      sudo apt-get update
      pkg gh ;;
  esac
}

install_neovim() {   # the nvim config needs >= 0.11.2; many distros ship older
  local min=0.11.2 cur=0
  has nvim && cur=$(nvim --version | sed -n '1s/^NVIM v//p')
  [[ $(printf '%s\n' "$min" "$cur" | sort -V | head -n1) == "$min" ]] && return 0
  say "Installing latest Neovim release"
  local tmp; tmp=$(mktemp -d)
  curl -fL "https://github.com/neovim/neovim/releases/latest/download/nvim-linux-$NVIM_ARCH.tar.gz" -o "$tmp/nvim.tgz"
  sudo rm -rf "/opt/nvim-linux-$NVIM_ARCH"
  sudo tar -xzf "$tmp/nvim.tgz" -C /opt
  sudo ln -sf "/opt/nvim-linux-$NVIM_ARCH/bin/nvim" /usr/local/bin/nvim
  rm -rf "$tmp"
  hash -r
}

install_lazygit() {
  has lazygit && return 0
  say "lazygit"
  case $OS in
    arch)   pkg lazygit ;;
    fedora) pkg dnf-plugins-core; sudo dnf copr enable -y dejan/lazygit; pkg lazygit ;;
    debian)
      pkg lazygit 2>/dev/null && return 0
      local tmp url; tmp=$(mktemp -d)
      url=$(curl -fsSL https://api.github.com/repos/jesseduffield/lazygit/releases/latest |
            grep -io "https://[^\"]*linux_${NVIM_ARCH}\.tar\.gz")
      curl -fL "$url" -o "$tmp/lg.tgz"
      tar -xzf "$tmp/lg.tgz" -C "$tmp" lazygit
      sudo install "$tmp/lazygit" /usr/local/bin/lazygit
      rm -rf "$tmp" ;;
  esac
}

install_cli() {   # one at a time, so a package the distro lacks doesn't abort the run
  (( ${#CLI_PKGS[@]} )) || return 0
  say "CLI tools"
  local p
  for p in "${CLI_PKGS[@]}"; do pkg "$p" || warn "Could not install $p"; done
  if has batcat && ! has bat; then   # Debian/Ubuntu name
    mkdir -p "$HOME/.local/bin"; ln -sf "$(command -v batcat)" "$HOME/.local/bin/bat"
  fi
}

backup_rc() {
  local rc="$HOME/.zshrc"
  [[ ! -e $rc && ! -L $rc ]] || mv "$rc" "$rc.bak-$(date +%Y%m%d-%H%M%S)"
}

default_zshrc() {
  local new; new=$(mktemp)
  cat >"$new" <<'EOF'
##### PATH #####
typeset -U path                                  # no duplicate PATH entries
path=("$HOME/.local/bin" $path)

##### SHELL #####
HISTFILE=~/.zsh_history HISTSIZE=50000 SAVEHIST=50000
setopt SHARE_HISTORY HIST_IGNORE_ALL_DUPS CORRECT
autoload -Uz compinit && compinit

##### ALIASES #####
if (( $+commands[eza] )); then
  alias ls='eza -lh --icons' lss='eza -lha --icons'
fi
alias lg='lazygit'

##### PROMPT & PLUGINS (syntax highlighting stays last) #####
if (( $+commands[fzf] )); then
  if fzf --zsh &>/dev/null; then source <(fzf --zsh)
  else   # older distro fzf has no --zsh
    for f in /usr/share/doc/fzf/examples/key-bindings.zsh(N); do source $f; done
  fi
fi
(( $+commands[starship] )) && eval "$(starship init zsh)"
ZINIT_HOME="${XDG_DATA_HOME:-$HOME/.local/share}/zinit/zinit.git"
if [[ -f $ZINIT_HOME/zinit.zsh ]]; then
  source "$ZINIT_HOME/zinit.zsh"
  zinit light zsh-users/zsh-autosuggestions
  zinit light zsh-users/zsh-syntax-highlighting
fi
EOF
  if cmp -s "$new" "$HOME/.zshrc"; then rm "$new"; else backup_rc; mv "$new" "$HOME/.zshrc"; fi
}

link_dotfile() {   # <stow package> <path inside package == path inside $HOME>
  local src="$DOTFILES/$1/$2" dst="$HOME/$2"
  [[ -e $src ]] || { warn "No $1/$2 in $DOTFILES, skipped"; return 0; }
  [[ $dst -ef $src ]] && return 0   # already linked
  [[ ! -e $dst && ! -L $dst ]] || mv "$dst" "$dst.bak-$(date +%Y%m%d-%H%M%S)"
  mkdir -p "$(dirname "$dst")"      # stops stow from symlinking all of ~/.config
  if has stow; then
    (cd "$DOTFILES" && stow "$1")   # target = parent of Dotfiles, i.e. $HOME
  else
    ln -s "$src" "$dst"
  fi
}

configure_dotfiles() {   # link zsh + neovim from dotfiles, or write the built-in zshrc
  [[ $DOTFILES_REPO != none ]] || { default_zshrc; return; }
  if [[ -d $DOTFILES/.git ]]; then
    git -C "$DOTFILES" pull --ff-only || warn "Dotfiles not updated (local changes?)"
  else
    git clone "$DOTFILES_REPO" "$DOTFILES"
  fi
  if [[ -f $DOTFILES/zsh/.zshrc ]]; then
    link_dotfile zsh .zshrc
    grep -q zinit "$DOTFILES/zsh/.zshrc" || warn "zsh/.zshrc doesn't load zinit, so no plugins"
  else
    warn "No zsh/.zshrc in $DOTFILES, using default"; default_zshrc
  fi
  link_dotfile neovim .config/nvim
}

install_zinit() {   # NO_EDIT: installer must not append to the symlinked .zshrc
  [[ -f $ZINIT_DIR/zinit.zsh ]] && return 0
  say "Zinit"
  local script
  script=$(curl --fail --show-error --silent --location https://raw.githubusercontent.com/zdharma-continuum/zinit/HEAD/scripts/install.sh)
  NO_EDIT=1 NO_TUTORIAL=1 bash -c "$script"
}

setup_shell() {
  say "Zsh + Starship"
  has starship || { curl -fsSL https://starship.rs/install.sh | sh -s -- -y; }
  mkdir -p "$CONF"
  [[ -f $CONF/starship.toml ]] || starship preset catppuccin-powerline -o "$CONF/starship.toml"
  install_zinit
  configure_dotfiles

  local zsh_path; zsh_path=$(command -v zsh)
  [[ $(getent passwd "$USER" | cut -d: -f7) == */zsh ]] || sudo usermod -s "$zsh_path" "$USER"
}

install_font() {
  local dir="$HOME/.local/share/fonts/JetBrainsMonoNF"
  [[ -d $dir ]] && return 0
  say "Nerd Font"
  local tmp; tmp=$(mktemp -d)
  curl -fL https://github.com/ryanoasis/nerd-fonts/releases/latest/download/JetBrainsMono.tar.xz -o "$tmp/font.txz"
  mkdir -p "$dir"
  tar -xJf "$tmp/font.txz" -C "$dir"
  fc-cache -f "$dir"
  rm -rf "$tmp"
}

setup_git() {
  say "Git identity, SSH key, signing"
  mkdir -p "$HOME/.ssh"; chmod 700 "$HOME/.ssh"
  if [[ ! -f $KEY ]]; then
    echo "Passphrase: empty = commits sign silently (key unprotected on disk); set one = you may be asked on each commit."
    ssh-keygen -t ed25519 -C "$GIT_MAIL" -f "$KEY"
  fi
  [[ -f $KEY.pub ]] || ssh-keygen -y -f "$KEY" >"$KEY.pub"

  local signers="$HOME/.ssh/allowed_signers" entry
  entry="$GIT_MAIL $(cut -d' ' -f1,2 "$KEY.pub")"
  grep -qxF "$entry" "$signers" 2>/dev/null || echo "$entry" >>"$signers"

  local k v
  while read -r k v; do git config --global "$k" "$v"; done <<EOF
user.name $GIT_NAME
user.email $GIT_MAIL
init.defaultBranch main
gpg.format ssh
user.signingkey $KEY.pub
gpg.ssh.allowedSignersFile $signers
commit.gpgsign true
tag.gpgsign true
push.autoSetupRemote true
url.git@github.com:.pushInsteadOf https://github.com/
EOF

  local scopes=admin:public_key,admin:ssh_signing_key
  if gh auth status -h github.com >/dev/null 2>&1; then
    gh auth refresh -h github.com -s "$scopes"
  else
    gh auth login -h github.com -p ssh -w --skip-ssh-key -s "$scopes"
  fi
  local type
  for type in authentication signing; do
    gh ssh-key add "$KEY.pub" --type "$type" --title "$HOSTNAME" || warn "Could not add $type key"
  done

  # trust GitHub's host keys (fetched over HTTPS), so first push doesn't prompt
  local hosts="$HOME/.ssh/known_hosts" keys
  keys=$(gh api meta --jq '.ssh_keys[] | "github.com " + .')
  touch "$hosts"
  while read -r k; do grep -qxF "$k" "$hosts" || echo "$k" >>"$hosts"; done <<<"$keys"

  # prove signing + verification work
  local t; t=$(mktemp -d)
  git -C "$t" init -q
  if git -C "$t" commit -q --allow-empty -m test && git -C "$t" verify-commit HEAD 2>/dev/null; then
    echo "Signed commit verified locally."
  else
    warn "Signing test failed"
  fi
  rm -rf "$t"
}

install_nvim_deps() {   # tools the nvim config calls
  say "Neovim dependencies"
  case $OS in
    debian) pkg ripgrep fd-find fzf nodejs npm
            has tree-sitter || sudo npm install -g tree-sitter-cli ;;
    fedora) pkg ripgrep fd-find fzf tree-sitter-cli ;;
    arch)   pkg ripgrep fd fzf tree-sitter-cli ;;
  esac
  if has fdfind && ! has fd; then
    mkdir -p "$HOME/.local/bin"; ln -sf "$(command -v fdfind)" "$HOME/.local/bin/fd"
  fi
}

# ---------- run ----------
sudo -v
install_core
install_neovim          # check/upgrade before its config gets linked
install_nvim_deps
if (( DO_LG ));   then install_lazygit; fi
install_cli
setup_shell
if (( DO_FONT )); then install_font; fi
if (( DO_GIT ));  then setup_git; fi

say "Done. Log out and back in to start in zsh."
if (( DO_FONT )); then echo "Set your terminal font to 'JetBrainsMono Nerd Font'."; fi