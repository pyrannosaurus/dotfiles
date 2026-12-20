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
