" --- General Settings ---
set number
set relativenumber
set tabstop=4
set shiftwidth=4
set expandtab
set clipboard=unnamedplus
set incsearch
set ignorecase
set smartcase
if has('termguicolors')
    set termguicolors
endif
set backspace=indent,eol,start
set splitbelow
set splitright
set updatetime=400
set scrolloff=8
" Always show the sign column so text doesn't shift when a mark appears
if exists('+signcolumn')
    set signcolumn=yes
endif

" Keep undo history after closing a file. Neovim has its own folder for this;
" Vim would otherwise leave undo files next to the originals
if has('persistent_undo')
    if !has('nvim')
        let &undodir = expand('~/.vim/undo')
        call mkdir(&undodir, 'p', 0700)
    endif
    set undofile
endif

let g:python3_host_prog = '/usr/bin/python3'
