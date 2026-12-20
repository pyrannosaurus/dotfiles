" --- Keybindings ---
let mapleader = " "
nnoremap <leader>fm :Autoformat<CR>
vnoremap <leader>fm :Autoformat<CR>
" Clear search highlights
nnoremap <leader>h :nohlsearch<CR>
nnoremap <C-h> <C-w>h
nnoremap <C-j> <C-w>j
nnoremap <C-k> <C-w>k
nnoremap <C-l> <C-w>l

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
