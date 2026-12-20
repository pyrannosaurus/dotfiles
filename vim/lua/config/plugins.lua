-- Plugin Configurations (Wrapped to prevent errors if not yet installed)
local ts_status, treesitter = pcall(require, 'nvim-treesitter.configs')
if ts_status then
    treesitter.setup {
        ensure_installed = { "python", "javascript", "typescript", "tsx" },
        highlight = { enable = true },
        matchup = { enable = true }
    }
else
    print("Treesitter not found. Run :PlugInstall then restart.")
end

-- Surround Setup
local surround_status, surround = pcall(require, 'nvim-surround')
if surround_status then
    surround.setup()
end

-- Git change marks in the sign column
local gitsigns_status, gitsigns = pcall(require, 'gitsigns')
if gitsigns_status then
    gitsigns.setup()
end

-- Floating box for the : command line. Searches stay at the bottom so the box
-- doesn't cover the matches. Everything else noice can restyle is off
local noice_status, noice = pcall(require, 'noice')
if noice_status then
    noice.setup({
        cmdline = {
            -- Plain characters, since noice's own icons need a Nerd Font
            format = {
                cmdline = { icon = ':' },
                search_down = { view = 'cmdline', icon = '/' },
                search_up = { view = 'cmdline', icon = '?' },
                lua = { icon = ':' },
                help = { icon = '?' },
                calculator = { icon = '=' },
                input = { icon = '>' },
            },
        },
        messages = { enabled = false },
        popupmenu = { enabled = false },
        notify = { enabled = false },
        lsp = {
            progress = { enabled = false },
            hover = { enabled = false },
            signature = { enabled = false },
            message = { enabled = false },
        },
    })

    -- List : completions under the box. Noice's own setting for this also takes over
    -- the insert mode menu, which loses the documentation popup next to it
    local menu_status, menu = pcall(require, 'noice.ui.popupmenu')
    if menu_status then
        local ns = vim.api.nvim_create_namespace('cmdline_completion')
        local group = vim.api.nvim_create_augroup('CmdlineCompletion', {})
        local handlers = {
            popupmenu_show = menu.on_show,
            popupmenu_select = menu.on_select,
            popupmenu_hide = menu.on_hide,
        }
        vim.api.nvim_create_autocmd('CmdlineEnter', {
            group = group,
            callback = function()
                vim.ui_attach(ns, { ext_popupmenu = true }, function(event, ...)
                    local handler, args = handlers[event], vim.F.pack_len(...)
                    if handler then
                        vim.schedule(function() handler(event, vim.F.unpack_len(args)) end)
                        return true
                    end
                end)
            end,
        })
        vim.api.nvim_create_autocmd('CmdlineLeave', {
            group = group,
            callback = function()
                vim.ui_detach(ns)
                menu.on_hide()
            end,
        })
    end
end

-- List the Space shortcuts after a short pause. The shortcuts themselves are in
-- vimscript/keymaps.vim; these are only their names, so update both
local wk_status, wk = pcall(require, 'which-key')
if wk_status then
    wk.setup({
        delay = 500,
        -- Hide diffview's internal fold maps
        filter = function(mapping) return mapping.desc ~= 'diffview_ignore' end,
        -- Only Space, not every key that starts a longer shortcut
        triggers = { { '<leader>', mode = { 'n', 'v' } } },
        plugins = { marks = false, registers = false, spelling = { enabled = false } },
        -- Plain characters, since the default icons need a Nerd Font
        icons = {
            mappings = false,
            breadcrumb = '>',
            separator = ' ',
            group = '+',
            ellipsis = '...',
            keys = { Space = 'Space', Esc = 'Esc', BS = 'Backspace', C = 'Ctrl-' },
        },
    })

    -- It reads the keys after Space itself, so Vim doesn't know what's been typed.
    -- Pass that on to TypedKeys() in vimscript/appearance.vim
    local state_status, state = pcall(require, 'which-key.state')
    if state_status and state.step then
        local step = state.step
        state.step = function(current, ...)
            vim.g.which_key_typed = current.node and current.node.keys or ''
            vim.cmd.redrawstatus()
            local result = vim.F.pack_len(step(current, ...))
            vim.g.which_key_typed = ''
            vim.schedule(vim.cmd.redrawstatus)
            return vim.F.unpack_len(result)
        end
    end

    wk.add({
        { '<leader>f', group = 'find / format' },
        { '<leader>ff', desc = 'Find files' },
        { '<leader>fg', desc = 'Search text in files' },
        { '<leader>fb', desc = 'Open buffers' },
        { '<leader>fj', desc = 'Jump list' },
        { '<leader>fh', desc = 'Recent files' },
        { '<leader>fm', desc = 'Format', mode = { 'n', 'v' } },
        { '<leader>g', group = 'git' },
        { '<leader>gs', desc = 'Status' },
        { '<leader>ga', desc = 'Add this file' },
        { '<leader>gc', desc = 'Commit' },
        { '<leader>gp', desc = 'Push' },
        { '<leader>gb', desc = 'Blame' },
        { '<leader>gd', desc = 'Diff' },
        { '<leader>gr', desc = 'Review a PR or branch' },
        { '<leader>gm', desc = 'Review my changes' },
        { '<leader>go', desc = 'Open the PR in the browser' },
        { '<leader>gq', desc = 'Close the review' },
        { '<leader>h', desc = 'Focus left' },
        { '<leader>j', desc = 'Focus down' },
        { '<leader>k', desc = 'Focus up' },
        { '<leader>l', desc = 'Focus right' },
        { '<leader>H', desc = 'Move split left' },
        { '<leader>J', desc = 'Move split down' },
        { '<leader>K', desc = 'Move split up' },
        { '<leader>L', desc = 'Move split right' },
        { '<leader>F', desc = 'Maximize split' },
        { '<leader>=', desc = 'Even out splits' },
        { '<leader>|', desc = 'Split side by side' },
        { '<leader>-', desc = 'Split stacked' },
        { '<leader>w', desc = 'Split mode' },
        { '<leader>c', desc = 'New tab' },
        { '<leader>n', desc = 'Next tab' },
        { '<leader>N', desc = 'Previous tab' },
        { '<leader>t', desc = 'Browse folder / back' },
        { '<leader>T', desc = 'File tree' },
        { '<leader>u', desc = 'Undo tree' },
        { '<leader>/', desc = 'Clear search highlight' },
    })
    for n = 1, 9 do
        wk.add({ { '<leader>' .. n, desc = 'Tab ' .. n } })
    end
end
