# Dotfiles + one-shot Linux setup

Sets up a fresh **Fedora, Ubuntu/Debian or Arch** machine with one command.

## Run it

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/khan-debug/Dotfiles/main/setup.sh)
```

No `curl`?

```bash
bash <(wget -qO- https://raw.githubusercontent.com/khan-debug/Dotfiles/main/setup.sh)
```

- Run as your normal user, not root. It asks for `sudo` when needed.
- Don't use `curl ... | bash`: the questions can't read your answers.
- This runs code from the internet. [Read `setup.sh`](setup.sh) first.

## What it does

| Always | Asks first |
|---|---|
| zsh (default shell), git, gh, stow | Git + GitHub SSH commit signing |
| Neovim | lazygit |
| Starship prompt | LazyVim |
| zsh autosuggestions, syntax highlighting, autocorrect | JetBrainsMono Nerd Font |
| | Homebrew + packages (ripgrep, fzf, bat, eza) |

At the **dotfiles URL** question:

- **Press Enter:** you get a clean default `~/.zshrc`. Best for most people.
- **Enter a repo URL:** it is cloned to `~/Dotfiles` and `zsh/.zshrc` is linked to `~/.zshrc`.

An existing `~/.zshrc` is backed up as `~/.zshrc.bak-<date>`.

For the **Verified** badge, your git email must be verified on your GitHub account.

## Make it your own

First run the setup above (answer **yes** to Git, press **Enter** at the dotfiles question). That installs `git` and `gh` and signs you in.

### 1. Get a copy

```bash
git clone https://github.com/khan-debug/Dotfiles.git ~/Dotfiles
cd ~/Dotfiles
```

### 2. Remove the original history

```bash
rm -rf .git
```

Run this only inside your copy.

### 3. Remove the author's personal files

```bash
rm -rf gitconfig claude opencode
```

Also delete any other folder you don't want (`hyprland`, `sublime-text`, `vim`, `neovim`), and edit `zsh/.zshrc` to your taste.

### 4. Replace the GitHub URL

In this `README.md`, replace `khan-debug` with **your GitHub username** in:

- both commands under **Run it**
- the `git clone` command in step 1

`setup.sh` needs **no edit**: it asks for the dotfiles URL when it runs.

### 5. Push to your own repo

```bash
git init
git add .
git commit -m "my dotfiles"
gh repo create Dotfiles --public --source=. --push
```

Use `--private` to keep it to yourself. The remote run command only works with a public repo.

### 6. Link it

Run the setup again and enter your URL:

```
https://github.com/YOUR-USERNAME/Dotfiles.git
```

## Keep it backed up

Only `zsh` is linked automatically. To link more folders:

```bash
cd ~/Dotfiles
stow -t ~ vim neovim
```

`stow` stops if a real file is already there. Rename that file and run it again.

Linked edits are saved in `~/Dotfiles`, but reach GitHub only after you push:

```bash
cd ~/Dotfiles
git add -u          # new files: git add <file>
git commit -m "update"
git push
```

Never commit API keys, tokens or private SSH keys.