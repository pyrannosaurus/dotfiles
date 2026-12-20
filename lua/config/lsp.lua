-- Native LSP Configuration (Neovim 0.11+)
if vim.lsp.enable then
    vim.lsp.enable('pyright')
    vim.lsp.enable('ts_ls')
    -- Set up for Neovim's Lua; .hammerspoon/.luarc.json overrides this for Hammerspoon
    vim.lsp.config('lua_ls', {
        settings = {
            Lua = {
                runtime = { version = 'LuaJIT' },
                workspace = {
                    checkThirdParty = false,
                    library = { vim.env.VIMRUNTIME },
                    ignoreDir = { '.hammerspoon' },
                },
            },
        },
    })
    vim.lsp.enable('lua_ls')
    -- vim.lsp.config('perlls', {
    --     cmd = {"/usr/bin/perl", "-MPerl::LanguageServer", "-e", "Perl::LanguageServer::run"}
    -- })
    -- vim.lsp.enable('perlls')
end

-- Show error messages next to the code (off by default since 0.11)
vim.diagnostic.config({ virtual_text = true })

-- Show the completion menu without picking anything until you choose
vim.opt.completeopt = { 'menuone', 'noselect', 'popup' }

-- LSP Keybindings & Behavior
-- This only attaches these maps when an LSP is actually active in a buffer
-- References is Neovim's built-in grr (a gr map would wait on grr, grn, etc.)
vim.api.nvim_create_autocmd('LspAttach', {
    group = vim.api.nvim_create_augroup('UserLspConfig', {}),
    callback = function(ev)
        local opts = { buffer = ev.buf, silent = true }
        local maps = {
            gd = vim.lsp.buf.definition,
            gD = vim.lsp.buf.declaration,
            gi = vim.lsp.buf.implementation,
            K = vim.lsp.buf.hover,
            ['<leader>e'] = vim.diagnostic.open_float,
            ['[d'] = function() vim.diagnostic.jump({ count = -1, float = true }) end,
            [']d'] = function() vim.diagnostic.jump({ count = 1, float = true }) end,
        }
        for lhs, fn in pairs(maps) do
            vim.keymap.set('n', lhs, fn, opts)
        end

        -- Completion pops up on trigger characters like "."; Ctrl-Space asks for it
        local client = vim.lsp.get_client_by_id(ev.data.client_id)
        if client and client:supports_method('textDocument/completion') then
            vim.lsp.completion.enable(true, client.id, ev.buf, { autotrigger = true })
            vim.keymap.set('i', '<C-Space>', vim.lsp.completion.get, opts)
        end
    end,
})

-- LSP Document Highlighting (Cursor Hold)
vim.api.nvim_create_augroup("LspDocumentHighlight", { clear = true })
vim.api.nvim_create_autocmd({"CursorHold", "CursorHoldI"}, {
    group = "LspDocumentHighlight",
    callback = function()
        local bufnr = vim.api.nvim_get_current_buf()
        for _, client in ipairs(vim.lsp.get_clients({bufnr = bufnr})) do
            local caps = client.server_capabilities
            if caps and caps.documentHighlightProvider then
                vim.lsp.buf.document_highlight()
                return
            end
        end
    end,
})
vim.api.nvim_create_autocmd({"CursorMoved", "CursorMovedI"}, {
    group = "LspDocumentHighlight",
    callback = vim.lsp.buf.clear_references,
})
