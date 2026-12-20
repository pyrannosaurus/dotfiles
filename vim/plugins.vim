" --- Plugins ---
" Skipped if vim-plug isn't installed, so this file works on a bare machine
if !empty(globpath(&runtimepath, 'autoload/plug.vim'))
    call plug#begin('~/.config/nvim/plugged')
        Plug 'andymass/vim-matchup'
        Plug 'Chiel92/vim-autoformat'
        Plug 'morhetz/gruvbox'
        Plug 'tpope/vim-fugitive'
        Plug 'junegunn/fzf'
        Plug 'junegunn/fzf.vim'
        Plug 'christoomey/vim-tmux-navigator'
        if has('nvim')
            Plug 'neovim/nvim-lspconfig'
            " The default branch (main) is a rewrite without nvim-treesitter.configs
            Plug 'nvim-treesitter/nvim-treesitter', {'branch': 'master', 'do': ':TSUpdate'}
            Plug 'navarasu/onedark.nvim'
            Plug 'kylechui/nvim-surround'
            Plug 'lewis6991/gitsigns.nvim'
        endif
    call plug#end()
else
    " plug#end normally turns these on
    filetype plugin indent on
    syntax enable
endif
