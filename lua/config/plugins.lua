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
