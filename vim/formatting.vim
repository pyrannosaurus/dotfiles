" --- Autoformat Config ---
let g:formatdef_prettier = '"prettier --stdin-filepath ".expand("%")'
let g:formatters_javascript = ['prettier']
let g:formatters_typescript = ['prettier']
let g:formatdef_sqlfluff = '"sqlfluff fix --dialect tsql --disable-progress-bar - - < <(cat)"'
let g:formatters_sql = ['sqlfluff']

" Only format on save if the formatter exists; otherwise vim-autoformat falls
" back to re-indenting the file with Vim's own rules
function! s:FormatOnSave(formatter)
    if exists(':Autoformat') && executable(a:formatter)
        Autoformat
    endif
endfunction

augroup AutoFormatting
    autocmd!
    autocmd BufWritePre *.js,*.jsx,*.ts,*.tsx call s:FormatOnSave('prettier')
    autocmd BufWritePre *.sql call s:FormatOnSave('sqlfluff')
augroup END

command! -range=% Sqlfmt <line1>,<line2>!sqlfmt - 2>/dev/null
