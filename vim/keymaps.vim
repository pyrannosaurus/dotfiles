" --- Keybindings ---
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

" Find files, text in files (needs ripgrep), and open buffers
nnoremap <leader>ff :Files<CR>
nnoremap <leader>fg :Rg<CR>
nnoremap <leader>fb :Buffers<CR>

" Git Bindings
nnoremap <leader>gs :Git<CR>
nnoremap <leader>ga :Git add %<CR>
nnoremap <leader>gc :Git commit<CR>
nnoremap <leader>gp :if confirm('Push to remote?', "&Yes\n&No", 2) == 1 <Bar> execute 'Git push' <Bar> endif<CR>
nnoremap <leader>gb :Git blame<CR>
nnoremap <leader>gd :Gvdiffsplit<CR>
