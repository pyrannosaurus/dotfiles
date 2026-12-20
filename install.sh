#!/bin/bash
# The folder this script is in, so it works from anywhere
DOTFILES_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
BACKUP_DIR="$HOME/.bkp_configs/$TIMESTAMP"
echo "Starting setup..."
# Function to backup and symlink
safe_link() {
    local src=$1
    local dest=$2
    if [ -f "$dest" ] || [ -L "$dest" ] || [ -d "$dest" ]; then
        if [ ! -d "$BACKUP_DIR" ]; then
            echo "Creating backup directory at $BACKUP_DIR"
            mkdir -p "$BACKUP_DIR"
        fi
        echo "Backing up $dest to $BACKUP_DIR"
        mv "$dest" "$BACKUP_DIR/"
    fi
    ln -sf "$src" "$dest"
}

# Ensure Neovim config directory exists
mkdir -p ~/.config/nvim

echo "Creating symlinks and backing up old configs..."
safe_link "$DOTFILES_DIR/.bashrc" "$HOME/.bashrc"
safe_link "$DOTFILES_DIR/.zshrc" "$HOME/.zshrc"
safe_link "$DOTFILES_DIR/.tmux.conf" "$HOME/.tmux.conf"
safe_link "$DOTFILES_DIR/vim/vimrc.vim" "$HOME/.vimrc"
safe_link "$DOTFILES_DIR/vim/init.lua" "$HOME/.config/nvim/init.lua"
safe_link "$DOTFILES_DIR/vim/vimrc.vim" "$HOME/.config/nvim/vimrc.vim"
safe_link "$DOTFILES_DIR/vim/lua" "$HOME/.config/nvim/lua"
# Hammerspoon is macOS only
if [ "$(uname)" = "Darwin" ]; then
    safe_link "$DOTFILES_DIR/.hammerspoon" "$HOME/.hammerspoon"

    # Spoons are downloaded rather than kept in the repo
    SPOONS_DIR="$DOTFILES_DIR/.hammerspoon/Spoons"
    if [ ! -d "$SPOONS_DIR/KSheet.spoon" ]; then
        echo "Installing KSheet for Hammerspoon..."
        mkdir -p "$SPOONS_DIR"
        curl -fsSL -o "$SPOONS_DIR/KSheet.spoon.zip" \
            https://github.com/Hammerspoon/Spoons/raw/master/Spoons/KSheet.spoon.zip \
            && unzip -q "$SPOONS_DIR/KSheet.spoon.zip" -d "$SPOONS_DIR"
        rm -f "$SPOONS_DIR/KSheet.spoon.zip"
    fi
fi

# Bootstrap vim-plug for Neovim if not present
if [ ! -f ~/.local/share/nvim/site/autoload/plug.vim ]; then
    echo "Installing vim-plug for Neovim..."
    curl -fsSLo ~/.local/share/nvim/site/autoload/plug.vim --create-dirs \
        https://raw.githubusercontent.com/junegunn/vim-plug/master/plug.vim
fi

# tmux plugin manager and the plugins listed in .tmux.conf
for plugin in tpm tmux-resurrect; do
    if [ ! -d ~/.tmux/plugins/$plugin ]; then
        echo "Installing $plugin for tmux..."
        git clone -q --recursive https://github.com/tmux-plugins/$plugin ~/.tmux/plugins/$plugin
    fi
done

echo "-----------------------------------------------"
echo "Setup complete!"
if [ -d "$BACKUP_DIR" ]; then
    echo "Your old configurations were moved to: $BACKUP_DIR"
fi
echo "Next steps: Open nvim and run :PlugInstall"

# Optional tools the Neovim config and shell aliases use
check_tool() {
    command -v "$1" >/dev/null || echo "Missing $1. Install with: $2"
}
check_tool tree "brew install tree (or your package manager)"
check_tool fzf "brew install fzf (or your package manager)"
check_tool rg "brew install ripgrep (or your package manager)"
check_tool lua-language-server "brew install lua-language-server"
check_tool pyright "npm install -g pyright"
check_tool typescript-language-server "npm install -g typescript typescript-language-server (on Node 18: typescript@5 typescript-language-server@4)"
check_tool prettier "npm install -g prettier"
check_tool gh "brew install gh, then gh auth login (lists PRs for Space g r)"
check_tool sqlfluff "pip install sqlfluff"
check_tool sqlfmt "pip install 'shandy-sqlfmt[jinjafmt]'"
