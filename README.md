# Dotfiles

A portable configuration for Neovim (v0.11+), Vim, Tmux, and Zsh/Bash.

## Structure
- `init.lua`: Neovim entry point. Loads `vimrc.vim`, then `lua/config/` (LSP, Treesitter).
- `vimrc.vim`: Shared Vim/Neovim settings, and the entry point for plain Vim. Loads the files in `vim/` (Plugins, Keybinds, etc.).
- `.tmux.conf`: Terminal multiplexer config.
- `.zshrc` / `.bashrc`: Shell-specific configuration (prompt, vi mode, history).
- `shell_common.sh`: Aliases and PATH shared by both shells. Expects the repo to be in ~/dotfiles.
- `.hammerspoon/`: Window management and app shortcuts (macOS only).
- `.local_config`: Should live in home directory, for anything machine-specific that should not be in source control

## Installation

1. **Clone the repo:**
   git clone <your-repo-url> ~/dotfiles
   cd ~/dotfiles

2. **Run the setup script:**
   chmod +x install.sh
   ./install.sh

3. **Install Plugins:**
   Open nvim and run:
   - :PlugInstall
   - :TSUpdate

## Split and window keys
Hammerspoon windows, tmux panes and Vim splits share the same keys. Enter a mode to use them without a prefix; Esc exits.

| | Hammerspoon | tmux | Vim |
| :--- | :--- | :--- | :--- |
| Enter mode | Ctrl-Cmd-w | Ctrl-Space w | Space w |
| Focus | hjkl | hjkl | hjkl |
| Move to that side | HJKL | HJKL | HJKL |
| Maximize | F | F | F |
| New split | | `\|` and `-` | `\|` and `-` |
| Resize | | arrows | `=` evens out |

tmux windows and Vim tabs also share keys. These work in the modes too, without the prefix or leader:

| | tmux | Vim |
| :--- | :--- | :--- |
| New | Ctrl-Space c | Space c |
| Next | Ctrl-Space n | Space n |
| Previous | Ctrl-Space N | Space N |

## Backups
The install.sh script is non-destructive. If it detects existing configuration files, it will move them to a timestamped backup folder in your home directory (e.g., ~/.bkp_configs/20260102_123005) before creating the new symlinks.

## Dependencies
This config expects the following tools to be installed on your system:

| Tool | Purpose | Install Command (MacOS) |
| :--- | :--- | :--- |
| tree | Folder listing (t2 alias) | brew install tree |
| fzf | Fuzzy finder (`<leader>ff`, `fg`, `fb`) | brew install fzf |
| ripgrep | Text search in fzf (`<leader>fg`) | brew install ripgrep |
| lua-language-server | Lua LSP | brew install lua-language-server |
| Pyright | Python LSP | npm install -g pyright |
| TypeScript LS | JS/TS LSP | npm install -g typescript typescript-language-server |
| Prettier | JS/TS Formatter | npm install -g prettier |
| Sqlfluff | SQL Formatter | pip install sqlfluff |
| sqlfmt | SQL Formatter (:Sqlfmt) | pip install 'shandy-sqlfmt[jinjafmt]' |
| Node.js | Required for LSPs | brew install node |

## Note on Tmux
`.tmux.conf` loads `.tmux.mac.conf` or `.tmux.linux.conf` depending on the OS, and expects them in ~/dotfiles. It also loads `~/.tmux.private` if it exists, for anything that should not be in source control.

tmux-resurrect saves all sessions with Ctrl-Space Ctrl-s and restores them with Ctrl-Space Ctrl-r, e.g. after a reboot.

## NVIM version
nvim version 0.11 seems to be necessary in order to define plugins in vimrc instead of lua AND use treesitter.  The "linux" section here https://github.com/neovim/neovim/blob/master/INSTALL.md#install-from-package seems to be the most straightforward instructions in the event that installing via package manager isn't allowing up to version 0.11

## Node
If Node comes from nvm, add this to `~/.local_config`, which both shells load:

    export NVM_DIR="$HOME/.nvm"
    [ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"
