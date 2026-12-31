return {
    {
        'WhoIsSethDaniel/mason-tool-installer.nvim',
        opts = {
            ensure_installed = {
                { 'biome', version = '2.5.14' },
                { 'blade-formatter', version = '1.44.4' },
                { 'black', version = '26.5.1' },
                { 'ktfmt', version = 'v0.64' },
                { 'prettier', version = '3.9.5' },
                { 'prettierd', version = '0.29.0' },
                { 'prettypst', version = '2.0.0' },
                { 'ruff', version = '0.15.22' },
                { 'stylua', version = 'v2.5.2' },
            },
            auto_update = false,
            run_on_start = false,
        },
    },
    {
        'stevearc/conform.nvim',
        lazy = false,
        keys = {
            {
                '<leader>cf',
                function()
                    require('conform').format({ async = true })
                end,
                mode = '',
                desc = '[C]ode [F]ormat buffer',
            },
            {
                '<leader>uf',
                function()
                    vim.g.autoformat = not vim.g.autoformat
                    vim.notify('Autoformat on save: ' .. tostring(vim.g.autoformat))
                end,
                mode = '',
                desc = 'Toggle Auto[f]ormat on Save',
            },
        },
        opts = {
            notify_on_error = false,
            default_format_opts = { lsp_format = 'fallback' },
            format_on_save = function()
                if not vim.g.autoformat then
                    return
                end
                return { timeout_ms = 500 }
            end,
            formatters_by_ft = {
                lua = { 'stylua' },
                markdown = { 'prettierd', 'prettier', stop_after_first = true },
                yaml = { 'prettierd', 'prettier', stop_after_first = true },
                json = { 'biome', 'prettierd', 'prettier', stop_after_first = true },
                python = { 'black', 'ruff_fix' },
                kotlin = { 'ktfmt' },
                javascript = { 'biome', 'prettierd', 'prettier', stop_after_first = true },
                typescript = { 'biome', 'prettierd', 'prettier', stop_after_first = true },
                blade = { 'blade-formatter' },
                typst = { 'prettypst' },
            },
        },
    },
}
