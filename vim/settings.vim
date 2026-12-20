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

let g:python3_host_prog = '/usr/bin/python3'
let g:hubdir = getenv('hub')
