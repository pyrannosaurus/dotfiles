# Shared by .bashrc and .zshrc, so keep it to syntax both understand

export PATH="$HOME/.opencode/bin:$PATH"
export PATH="$HOME/.local/bin:$PATH"

# -G means color on macOS, but "hide the group" on Linux
if [ "$(uname)" = "Darwin" ]; then
    alias ls='ls -G'
else
    alias ls='ls --color=auto'
fi
alias ll='ls -lh'
alias la='ls -lAh'
alias lt='ls -lArth'
# Two levels deep; add -L 3 to go further
alias t2='tree -L 2 -C --dirsfirst -I "node_modules|.git|__pycache__|venv"'
# fzf lists files with ripgrep: faster, includes dotfiles, skips .git and what
# .gitignore lists. Used by Ctrl-T in the shell and :Files in Vim
if command -v rg >/dev/null; then
    export FZF_DEFAULT_COMMAND='rg --files --hidden --glob "!.git"'
    export FZF_CTRL_T_COMMAND="$FZF_DEFAULT_COMMAND"
fi
alias grepdev='grep --color=auto --exclude-dir={.git,node_modules,venv,env,__pycache__,site-packages,dist,build,.next,.perl-libs}'

# Machine-specific settings and secrets (not in git). Last, so they win
if [ -f "$HOME/.local_config" ]; then
    . "$HOME/.local_config"
fi
