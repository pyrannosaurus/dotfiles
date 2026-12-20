# Dotfiles

A portable configuration for Neovim (v0.11+), Vim, Tmux, and Zsh/Bash.

## Structure
- `vim/`: Vim and Neovim.
  - `vimrc.vim`: Shared Vim/Neovim settings, and the entry point for plain Vim. Loads the files in `vimscript/` (Plugins, Keybinds, etc.).
  - `init.lua`: Neovim entry point. Loads `vimrc.vim`, then `lua/config/` (LSP, Treesitter, reviews).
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
| Leader | Ctrl-Cmd (held) | Ctrl-Space | Space |
| Enter mode (after leader) | w | w | w |
| Focus | hjkl | hjkl | hjkl |
| Move to that side | HJKL | HJKL | HJKL |
| Maximize | F | F | F |
| New split | | `\|` and `-` | `\|` and `-` |
| Resize | | arrows | `=` evens out |
| New tab/window | | c | c |
| Next / previous tab/window | | n / N | n / N |
| Go to tab/window 1 to 9 | | 1-9 | 1-9 |

In tmux and Vim, these also work outside the mode, after the leader.

## Backups
The install.sh script is non-destructive. If it detects existing configuration files, it will move them to a timestamped backup folder in your home directory (e.g., ~/.bkp_configs/20260102_123005) before creating the new symlinks.

## Dependencies
This config expects the following tools to be installed on your system:

| Tool | Purpose | Install Command (MacOS) |
| :--- | :--- | :--- |
| tree | Folder listing (t2 alias) | brew install tree |
| fzf | Fuzzy finder (`<leader>ff`, `fg`, `fb`, `fj`, `fh`) | brew install fzf |
| ripgrep | Text search in fzf (`<leader>fg`) | brew install ripgrep |
| lua-language-server | Lua LSP | brew install lua-language-server |
| Pyright | Python LSP | npm install -g pyright |
| TypeScript LS | JS/TS LSP | npm install -g typescript typescript-language-server (on Node 18: typescript@5 typescript-language-server@4) |
| Prettier | JS/TS Formatter | npm install -g prettier |
| Sqlfluff | SQL Formatter | pip install sqlfluff |
| sqlfmt | SQL Formatter (:Sqlfmt) | pip install 'shandy-sqlfmt[jinjafmt]' |
| Node.js | Required for LSPs | brew install node |
| gh | List PRs to review (`<leader>gr`); then run `gh auth login` once | brew install gh |

## Reviewing changes
Neovim shows changes the way a GitHub PR does: a list of changed files, old and new side by side, and unchanged code collapsed.

- `Space g m`: your current branch compared with the default branch, including uncommitted changes and new files. These are your real files, so you can fix things as you go. `:ReviewMine develop` compares with another branch.
- `Space g r`: pick an open PR, or another branch. It opens in its own git worktree under `~/.local/share/nvim/reviews`, so your checkout is never touched. `:Review 123` opens a PR by number; `:Review branch base` compares any two branches.

The right side is the real file, so `gd`, `grr` and the rest work; they open in a new tab, and `Space g q` comes back. `node_modules` and virtualenvs are linked from your checkout, so the PR uses your installed versions.

| In a review | Keys |
| :--- | :--- |
| Expand / collapse unchanged code | `za` (`zR` all, `zM` collapse again) |
| Next / previous change | `]c` / `[c` |
| Next / previous file | `]f` / `[f` |
| Mark the file viewed and go to the next | `Space g v` |
| Hide viewed files (in the file list) | `H` |
| Show or hide the file list | `Space T` |
| Side by side / one column | `g Ctrl-x` |
| Open the PR on GitHub | `Space g o` |
| Help with every key | `g?` |
| Close | `Space g q` |

Viewed marks are kept until the file changes. Closing a PR review removes its worktree, unless you edited, added or committed something there; then it's kept and reopens as you left it (files git ignores aren't counted). A PR's git hooks never run.

## Note on Tmux
`.tmux.conf` loads `.tmux.mac.conf` or `.tmux.linux.conf` depending on the OS, and expects them in ~/dotfiles. It also loads `~/.tmux.private` if it exists, for anything that should not be in source control.

tmux-resurrect saves all sessions with Ctrl-Space Ctrl-s and restores them with Ctrl-Space Ctrl-r, e.g. after a reboot.

## NVIM version
nvim version 0.11 seems to be necessary in order to define plugins in vimrc instead of lua AND use treesitter.  The "linux" section here https://github.com/neovim/neovim/blob/master/INSTALL.md#install-from-package seems to be the most straightforward instructions in the event that installing via package manager isn't allowing up to version 0.11

## Node
If Node comes from nvm, add this to `~/.local_config`, which both shells load:

    export NVM_DIR="$HOME/.nvm"
    [ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"
