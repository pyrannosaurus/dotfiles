# Only in interactive shells: any output here breaks scp and rsync
[[ $- == *i* ]] && echo "loading from .bashrc"
set -o vi

# \[ and \] tell bash the codes take up no space, so long commands wrap correctly
cyan='\[\e[36m\]'
yellow='\[\e[33m\]'
red='\[\e[31m\]'
magenta='\[\e[35m\]'
reset='\[\e[m\]'

for file in \
    "/usr/share/git-core/contrib/completion/git-prompt.sh" \
    "$HOME/dotfiles/git-prompt.sh"
do
    if [ -f "$file" ]; then
        source "$file"
        break
    fi
done

export GIT_PS1_SHOWDIRTYSTATE=true
export GIT_PS1_SHOWUNTRACKEDFILES=true
export GIT_PS1_SHOWSTASHSTATE=true
export GIT_PS1_SHOWUPSTREAM="auto"

PS1="${cyan}\u${reset}@${red}\H ${yellow}\w${magenta}\$(__git_ps1 ' (%s)')${reset} \$ "

file="/usr/share/bash-completion/completions/git"
[ -f "$file" ] && . "$file"
PROMPT_COMMAND="history -a; history -c; history -r; $PROMPT_COMMAND"

# Aliases, PATH and .local_config, shared by bash and zsh
[ -f "$HOME/dotfiles/shell_common.sh" ] && . "$HOME/dotfiles/shell_common.sh"

# Fuzzy finder keys: Ctrl-R history, Ctrl-T files, Alt-C cd, **<Tab> completion.
# Interactive shells only, since it would print errors for scp and rsync
[[ $- == *i* ]] && command -v fzf >/dev/null && eval "$(fzf --bash)"
