" Shared by Vim and Neovim. Vim loads this directly as ~/.vimrc; Neovim starts
" at init.lua, which loads this first. The rest lives in vimscript/ next to this file;
" resolve() follows the symlink back to the repo
let s:dir = fnamemodify(resolve(expand('<sfile>:p')), ':h') . '/vimscript/'

" Loaded in this order: appearance needs the plugins' color schemes
for s:name in ['settings', 'plugins', 'formatting', 'appearance', 'keymaps', 'splitmode']
    execute 'source' fnameescape(s:dir . s:name . '.vim')
endfor
