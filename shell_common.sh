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
alias grepdev='grep --color=auto --exclude-dir={.git,node_modules,venv,env,__pycache__,site-packages,dist,build,.next,.perl-libs}'

# Machine-specific settings and secrets (not in git). Last, so they win
if [ -f "$HOME/.local_config" ]; then
    . "$HOME/.local_config"
fi
