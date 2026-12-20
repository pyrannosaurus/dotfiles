" --- Keybindings ---
" The first letter says which mode a map works in:
"   nnoremap, nmap = normal mode
"   vnoremap       = visual mode (text selected)
"   xnoremap       = visual mode too, but not select mode, where typing replaces the text
" "nore" means the keys on the right keep their built-in meaning, ignoring other maps.
" Maps without it (nmap) follow other maps
let mapleader = " "
" Space is only the leader, so it does nothing by itself
nnoremap <Space> <Nop>
xnoremap <Space> <Nop>
" Wait as long as it takes for the rest of a shortcut (Esc cancels)
set notimeout ttimeout ttimeoutlen=50

nnoremap <leader>fm :Neoformat<CR>
vnoremap <leader>fm :Neoformat<CR>
" Clear search highlights
nnoremap <leader>/ :nohlsearch<CR>

" Shared keys: if you change these, update the table in README.md and the other configs
" Splits, using the same keys as tmux and Hammerspoon's window mode
" Focus. vim-tmux-navigator replaces the Ctrl maps with ones that also cross into
" tmux panes; nmap makes the leader maps follow whichever is active
nnoremap <C-h> <C-w>h
nnoremap <C-j> <C-w>j
nnoremap <C-k> <C-w>k
nnoremap <C-l> <C-w>l
nmap <leader>h <C-h>
nmap <leader>j <C-j>
nmap <leader>k <C-k>
nmap <leader>l <C-l>
" Move the split to that side
nnoremap <leader>H <C-w>H
nnoremap <leader>J <C-w>J
nnoremap <leader>K <C-w>K
nnoremap <leader>L <C-w>L
" Maximize, and even the sizes out again
nnoremap <leader>F <C-w>_<C-w><Bar>
nnoremap <leader>= <C-w>=
" New split: side by side, stacked
nnoremap <leader><Bar> :vsplit<CR>
nnoremap <leader>- :split<CR>
" Tabs, using the same keys as tmux windows: new, next, previous
nnoremap <leader>c :tabnew<CR>
nnoremap <leader>n gt
nnoremap <leader>N gT
" Go to tab 1 to 9, like Prefix 1 to 9 in tmux
for s:n in range(1, 9)
    execute 'nnoremap <leader>' . s:n . ' ' . s:n . 'gt'
endfor

" Find files, text in files (needs ripgrep), and open buffers
nnoremap <leader>ff :Files<CR>
nnoremap <leader>fg :Rg<CR>
nnoremap <leader>fb :Buffers<CR>
" Places you've jumped from (the Ctrl-o/Ctrl-i list), and recently opened files
nnoremap <leader>fj :Jumps<CR>
nnoremap <leader>fh :History<CR>
" Hide the block of text above the file list (I shows it)
let g:netrw_banner = 0
" Browse the current file's folder, or go back to the file if already browsing
nnoremap <expr> <silent> <leader>t &filetype ==# 'netrw' ? ':Rexplore<CR>' : ':Explore<CR>'
" Show or hide the file tree on the side, starting at the current file
nnoremap <expr> <silent> <leader>T
    \ exists('g:NERDTree') && g:NERDTree.IsOpen() ? ':NERDTreeClose<CR>' :
    \ filereadable(expand('%')) ? ':NERDTreeFind<CR>' : ':NERDTree<CR>'
" Its own Ctrl-j/k (next/previous sibling) would block moving between splits
let g:NERDTreeMapJumpNextSibling = ''
let g:NERDTreeMapJumpPrevSibling = ''
" Open files in splits with the same keys as everywhere else, instead of s and i.
" With g in front (g| and g-), the cursor stays in the tree
let g:NERDTreeMapOpenVSplit = '<Bar>'
let g:NERDTreeMapOpenSplit = '-'
" g also works with Enter and t (instead of go and T). In the tree, gt opens a
" tab in the background rather than going to the next tab; Space n still does that
let g:NERDTreeMapPreview = 'g<CR>'
let g:NERDTreeMapOpenInTabSilent = 'gt'
" Show files starting with a dot (I in the tree toggles them)
let g:NERDTreeShowHidden = 1
" Key hints at the top of the tree, in place of its 'Press ? for help' line. The
" split keys are the ones set above, so update both. NERDTree loads after this
" file, so this waits until it has
let s:tree_hints = [
    \ 'open/new tab : [Enter]/[t]',
    \ 'split vert/horiz : [|]/[-]',
    \ 'stay in tree : prepend [g]',
    \ 'file menu : [m]',
    \ 'tree up/down : [u]/[C]',
    \ 'toggle dot files : [I]',
    \ 'help/close : [?]/[Space T]',
    \ ]
function! s:AddTreeHints() abort
    if !exists('g:NERDTreeUI')
        return
    endif
    let g:NERDTreeUI._dumpHelpOriginal = g:NERDTreeUI._dumpHelp
    function! g:NERDTreeUI._dumpHelp() abort
        if self.getShowHelp() || self.isMinimal()
            return self._dumpHelpOriginal()
        endif
        " NERDTree shows lines starting with " as help. Built first, since a " in
        " the :put line would start a comment
        let l:lines = map(copy(s:tree_hints), {_, hint -> '" ' . hint})
        silent put =l:lines
    endfunction
endfunction
augroup TreeHints
    autocmd!
    autocmd VimEnter * call s:AddTreeHints()
augroup END
" Leave :Explore alone, and keep our status line
let g:NERDTreeHijackNetrw = 0
let g:NERDTreeStatusline = -1
" Quit if the tree is the only thing left, ignoring popups like the : box
function! s:QuitIfOnlyTree() abort
    let l:wins = filter(range(1, winnr('$')), {_, w -> win_gettype(w) !=# 'popup'})
    if tabpagenr('$') == 1 && len(l:wins) == 1 && exists('b:NERDTree') && b:NERDTree.isTabTree()
        call feedkeys(":quit\<CR>", 'n')
    endif
endfunction
augroup NERDTreeQuit
    autocmd!
    autocmd BufEnter * call s:QuitIfOnlyTree()
augroup END

" Undo history, including branches that Ctrl-r can't reach
nnoremap <leader>u :UndotreeToggle<CR>
" Move into the panel when it opens
let g:undotree_SetFocusWhenToggle = 1

" Git Bindings
nnoremap <leader>gs :Git<CR>
nnoremap <leader>ga :Git add %<CR>
nnoremap <leader>gc :Git commit<CR>
nnoremap <leader>gp :if confirm('Push to remote?', "&Yes\n&No", 2) == 1 <Bar> execute 'Git push' <Bar> endif<CR>
nnoremap <leader>gb :Git blame<CR>
nnoremap <leader>gd :Gvdiffsplit<CR>
if has('nvim')
    " Review a PR or branch, or your own changes, like GitHub shows them (lua/config/review.lua)
    nnoremap <leader>gr <Cmd>Review<CR>
    nnoremap <leader>gm <Cmd>ReviewMine<CR>
    nnoremap <leader>go <Cmd>lua require('config.review').open_in_browser()<CR>
    nnoremap <leader>gq <Cmd>lua require('config.review').close()<CR>
endif
