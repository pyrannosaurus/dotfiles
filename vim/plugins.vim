" --- Plugins ---
" Skipped if vim-plug isn't installed, so this file works on a bare machine
if !empty(globpath(&runtimepath, 'autoload/plug.vim'))
    call plug#begin('~/.config/nvim/plugged')
        Plug 'https://github.com/andymass/vim-matchup.git'
        Plug 'https://github.com/Chiel92/vim-autoformat.git'
        Plug 'https://github.com/morhetz/gruvbox.git'
        Plug 'https://github.com/tpope/vim-fugitive.git'
        Plug 'https://github.com/junegunn/fzf.git'
        Plug 'https://github.com/junegunn/fzf.vim.git'
        if has('nvim')
            Plug 'https://github.com/neovim/nvim-lspconfig.git'
            " The default branch (main) is a rewrite without nvim-treesitter.configs
            Plug 'https://github.com/nvim-treesitter/nvim-treesitter', {'branch': 'master', 'do': ':TSUpdate'}
            Plug 'https://github.com/navarasu/onedark.nvim.git'
            Plug 'https://github.com/kylechui/nvim-surround.git'
            Plug 'https://github.com/lewis6991/gitsigns.nvim.git'
        endif
    call plug#end()
else
    " plug#end normally turns these on
    filetype plugin indent on
    syntax enable
endif
