" --- Look & Feel ---
let g:python_highlight_all = 1
set background=dark
" Use the first color scheme that's available
for s:scheme in (has('nvim') ? ['onedark'] : ['gruvbox']) + ['habamax', 'desert']
    try
        execute 'colorscheme' s:scheme
        break
    catch /E185/
    endtry
endfor
if has('nvim')
    highlight @variable guifg=#96e3e2
    highlight LspReferenceRead cterm=bold ctermbg=239 guibg=#393939
    highlight LspReferenceText cterm=bold ctermbg=238 guibg=#444444
    highlight LspReferenceWrite cterm=bold ctermbg=237 guibg=#404060
endif

" --- Tab Line ---
" Each tab shows its number, for Space 1 to 9 (like tmux's window list), then its
" file name, and + if a file in it has unsaved changes
function! TabLine() abort
    let l:line = ''
    for l:tab in range(1, tabpagenr('$'))
        let l:bufs = tabpagebuflist(l:tab)
        let l:current = l:bufs[tabpagewinnr(l:tab) - 1]
        " The file tree, a review's file list and the like aren't useful names, so
        " use the first real file in the tab instead
        let l:files = filter(copy(l:bufs), {_, b -> getbufvar(b, '&buftype') ==# ''})
        let l:buf = getbufvar(l:current, '&buftype') ==# '' || empty(l:files) ? l:current : l:files[0]
        let l:name = fnamemodify(bufname(l:buf), ':t')
        let l:modified = !empty(filter(copy(l:bufs), {_, b -> getbufvar(b, '&modified')}))
        let l:line .= (l:tab == tabpagenr() ? '%#TabLineSel#' : '%#TabLine#')
        " %NT makes the tab clickable
        let l:line .= '%' . l:tab . 'T ' . l:tab . ' '
            \ . escape(empty(l:name) ? '[No Name]' : l:name, '%')
            \ . (l:modified ? ' +' : '') . ' '
    endfor
    return l:line . '%#TabLineFill#%T'
endfunction
set tabline=%!TabLine()

" --- Typed Keys ---
" Show a half-typed command (like 2d or <leader>f) as a bright badge in the middle
" of the status line, instead of as plain text in the bottom right corner
set showcmd
if exists('+showcmdloc')
    set showcmdloc=statusline laststatus=2
    highlight TypedKeys cterm=bold ctermfg=235 ctermbg=180 gui=bold guifg=#282c34 guibg=#e5c07b
    " Vim writes the space key as <20>. Only Neovim can read the keys to reword that
    function! TypedKeys() abort
        " The command line already shows what's typed there
        if mode() ==# 'c'
            return ''
        endif
        " Set while which-key is waiting for a key (lua/config/plugins.lua)
        let l:typed = get(g:, 'which_key_typed', '')
        if !empty(l:typed)
            return substitute(l:typed, '<Space>', 'SPC ', 'g')
        endif
        let l:typed = nvim_eval_statusline('%S', {}).str
        " Shortcuts that run a : command can leave the : behind
        return l:typed ==# ':' ? '' : substitute(l:typed, '<20>', 'SPC ', 'g')
    endfunction
    let s:keys = has('nvim') ? '%{TypedKeys()}' : '%S'
    " Only the active window gets the badge, not every split
    let s:badge = '%{%win_getid() == g:actual_curwin ? "%(%#TypedKeys# ' . s:keys . ' %*%)" : ""%}'
    let s:file = '%<%f %h%w%m%r'
    let s:position = '%-14.(%l,%c%V%) %P'
    if has('nvim')
        " One status line across the bottom, so the badge is always in the same spot.
        " Each split has its file name at the top instead, bright in the active one
        set laststatus=3
        " The file tree and the review's file list say how to close them, since their names
        " aren't useful. The diffs in a review have their own (lua/config/review.lua)
        let &winbar = ' %{%&filetype ==# "nerdtree" ? "Space T to close" : &filetype ==# "DiffviewFiles" ? "Changed files (Space T hides)" : "' . s:file . '"%}'
        let &statusline = '%=' . s:badge . '%=' . s:position
        highlight WinBar cterm=bold ctermfg=180 ctermbg=237 gui=bold guifg=#e5c07b guibg=#393f4a
        highlight WinBarNC cterm=NONE ctermfg=245 ctermbg=236 gui=NONE guifg=#848b98 guibg=#31353f
    else
        " Vim can't do that, so every split keeps its own status line
        let &statusline = s:file . '%=' . s:badge . '%=' . s:position
    endif
endif
