" --- Plugins ---
" Skipped if vim-plug isn't installed, so this file works on a bare machine
if !empty(globpath(&runtimepath, 'autoload/plug.vim'))
    call plug#begin('~/.config/nvim/plugged')
        Plug 'andymass/vim-matchup'
        Plug 'sbdchd/neoformat'
        Plug 'morhetz/gruvbox'
        Plug 'tpope/vim-fugitive'
        Plug 'junegunn/fzf'
        Plug 'junegunn/fzf.vim'
        Plug 'christoomey/vim-tmux-navigator'
        Plug 'mbbill/undotree'
        Plug 'preservim/nerdtree'
        if has('nvim')
            Plug 'neovim/nvim-lspconfig'
            " The default branch (main) is a rewrite without nvim-treesitter.configs
            Plug 'nvim-treesitter/nvim-treesitter', {'branch': 'master', 'do': ':TSUpdate'}
            Plug 'navarasu/onedark.nvim'
            Plug 'kylechui/nvim-surround'
            Plug 'lewis6991/gitsigns.nvim'
            " Maintained version of sindrets/diffview.nvim; set up in lua/config/review/init.lua
            Plug 'dlyongemallo/diffview-plus.nvim'
            " noice needs nui
            Plug 'MunifTanjim/nui.nvim'
            Plug 'folke/noice.nvim'
            Plug 'folke/which-key.nvim'
        endif
    call plug#end()
else
    " plug#end normally turns these on
    filetype plugin indent on
    syntax enable
endif
