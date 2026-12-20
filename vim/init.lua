-- Source the Vimscript settings
local config_path = vim.fn.stdpath('config')
local vimrc_file = config_path .. '/vimrc.vim'
if vim.fn.filereadable(vimrc_file) == 1 then
    vim.cmd('source ' .. vimrc_file)
end
local vim_local = config_path .. '/.vim_local'
if vim.fn.filereadable(vim_local) == 1 then
    vim.cmd('source ' .. vim_local)
end

-- Neovim-only configuration, in lua/config/
require('config.lsp')
require('config.plugins')
require('config.review')
