" --- Split Mode ---
" <leader>w enters, Esc exits. The split and tab keys from keymaps.vim work without the
" leader, like Hammerspoon's window mode. Vim has no custom modes, so this reads
" keys in a loop
" Shared keys: if you change these, update the table in README.md and the other configs
let s:split_keys = {
    \ 'h': 'h', 'j': 'j', 'k': 'k', 'l': 'l',
    \ 'H': 'H', 'J': 'J', 'K': 'K', 'L': 'L',
    \ 'F': '_|', '=': '=', '|': 'v', '-': 's',
    \ }
let s:tab_keys = {'c': 'tabnew', 'n': 'tabnext', 'N': 'tabprevious'}
let s:hint = '-- SPLIT MODE --  hjkl: focus | c: new tab | n: next | N: prev | Esc: exit'

function! s:SplitMode() abort
    while 1
        redraw
        " Cut to the window's width, since a longer message would ask for Enter
        echohl ModeMsg | echo strcharpart(s:hint, 0, &columns - 1) | echohl None
        let l:char = getchar()
        " Special keys like arrows come back as strings, others as numbers
        let l:key = type(l:char) == type(0) ? nr2char(l:char) : l:char
        if l:key ==# "\<Esc>"
            break
        endif
        for l:cmd in split(get(s:split_keys, l:key, ''), '\zs')
            execute "normal! \<C-w>" . l:cmd
        endfor
        execute get(s:tab_keys, l:key, '')
    endwhile
    redraw
    echo ''
endfunction

nnoremap <silent> <leader>w :call <SID>SplitMode()<CR>
