" --- Formatting (neoformat) ---
let g:neoformat_enabled_javascript = ['prettier']
let g:neoformat_enabled_javascriptreact = ['prettier']
let g:neoformat_enabled_typescript = ['prettier']
let g:neoformat_enabled_typescriptreact = ['prettier']
" format rather than fix: fix reports failure if any lint problem can't be fixed
let g:neoformat_sql_sqlfluff = {
    \ 'exe': 'sqlfluff',
    \ 'args': ['format', '--dialect', 'tsql', '--disable-progress-bar', '-'],
    \ 'stdin': 1,
    \ }
let g:neoformat_enabled_sql = ['sqlfluff']

" Does nothing if the plugin or formatter is missing. If the formatter fails, the
" file is saved as typed, and a message replaces Vim's own 'written' one
function! s:FormatOnSave(formatter) abort
    let b:format_failed = ''
    if exists(':Neoformat') && executable(a:formatter)
        silent Neoformat
        if v:shell_error
            let b:format_failed = a:formatter
        endif
    endif
endfunction

function! s:ReportFailure() abort
    if !empty(get(b:, 'format_failed', ''))
        redraw
        echohl WarningMsg | echo b:format_failed . ' failed, saved without formatting' | echohl None
    endif
endfunction

augroup AutoFormatting
    autocmd!
    autocmd BufWritePre *.js,*.jsx,*.ts,*.tsx call s:FormatOnSave('prettier')
    autocmd BufWritePre *.sql call s:FormatOnSave('sqlfluff')
    autocmd BufWritePost *.js,*.jsx,*.ts,*.tsx,*.sql call s:ReportFailure()
augroup END

command! -range=% Sqlfmt <line1>,<line2>!sqlfmt - 2>/dev/null
