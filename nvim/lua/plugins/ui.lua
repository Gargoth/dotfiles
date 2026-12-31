return {
    {
        'catppuccin/nvim',
        name = 'catppuccin',
        priority = 1000,
        opts = {
            transparent_background = true,
            integrations = {
                dropbar = { enabled = true, color_mode = true },
                fidget = true,
                grug_far = true,
                harpoon = true,
                lsp_trouble = true,
                mason = true,
                snacks = { enabled = true },
                which_key = true,
            },
        },
    },
    {
        'ellisonleao/gruvbox.nvim',
        priority = 1000,
        opts = {},
    },
    {
        'nvim-tree/nvim-web-devicons',
        enabled = vim.g.have_nerd_font,
    },
    {
        'folke/which-key.nvim',
        event = 'VimEnter',
        opts = {
            spec = {
                { '<leader>L', group = '[L]SP' },
                { '<leader>b', group = '[B]uffer' },
                { '<leader>c', group = '[C]ode' },
                { '<leader>s', group = '[S]earch' },
                { '<leader>sg', group = '[G]it' },
                { '<leader>u', group = '[U]I' },
                { '<leader>x', group = '[x] Trouble' },
                { '<leader>h', group = 'Git [H]unk', mode = { 'v' } },
            },
        },
    },
    {
        'Bekaboo/dropbar.nvim',
        event = 'VeryLazy',
        keys = {
            {
                '[;',
                function()
                    require('dropbar.api').goto_context_start()
                end,
                desc = 'Go to start of current context',
            },
            {
                '];',
                function()
                    require('dropbar.api').select_next_context()
                end,
                desc = 'Select next context',
            },
        },
    },
    {
        'j-hui/fidget.nvim',
        opts = {
            notification = {
                window = { winblend = 0 },
            },
        },
    },
    {
        'folke/trouble.nvim',
        cmd = 'Trouble',
        opts = {
            modes = {
                lsp = {
                    win = { type = 'split', relative = 'win', position = 'right', size = 0.25 },
                },
                symbols = {
                    win = { type = 'split', relative = 'win', position = 'right', size = 0.25 },
                },
            },
        },
        keys = {
            { '<leader>xx', '<cmd>Trouble diagnostics toggle<cr>', desc = 'Diagnostics (Trouble)' },
            { '<leader>xX', '<cmd>Trouble diagnostics toggle filter.buf=0<cr>', desc = 'Buffer Diagnostics (Trouble)' },
            { '<leader>cs', '<cmd>Trouble symbols toggle focus=false<cr>', desc = 'Symbols (Trouble)' },
            { '<leader>cl', '<cmd>Trouble lsp toggle focus=false win.position=right<cr>', desc = 'LSP Definitions / references / ... (Trouble)' },
            { '<leader>xL', '<cmd>Trouble loclist toggle<cr>', desc = 'Location List (Trouble)' },
            { '<leader>xQ', '<cmd>Trouble qflist toggle<cr>', desc = 'Quickfix List (Trouble)' },
        },
    },
    {
        'vyfor/cord.nvim',
    },
}
