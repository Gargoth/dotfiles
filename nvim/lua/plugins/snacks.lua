---@diagnostic disable: undefined-global
return {
    'folke/snacks.nvim',
    lazy = false,
    opts = {
        explorer = {},
        indent = {},
        picker = {
            sources = {
                explorer = { hidden = true },
                files = { hidden = true },
                grep = { hidden = true },
            },
        },
    },
    keys = {
        {
            '\\',
            function()
                Snacks.explorer()
            end,
            desc = 'Toggle snacks explorer',
        },
        {
            '<leader>/',
            function()
                Snacks.picker.lines()
            end,
            desc = '[/] Fuzzily search in current buffer',
        },
        {
            '<leader><leader>',
            function()
                Snacks.picker.buffers()
            end,
            desc = '[S]earch buffers',
        },
        {
            '<leader>sS',
            function()
                Snacks.picker()
            end,
            desc = '[S]earch [S]nacks pickers',
        },
        {
            '<leader>sf',
            function()
                Snacks.picker.files()
            end,
            desc = '[S]earch [F]iles',
        },
        {
            '<leader>ss',
            function()
                Snacks.picker.treesitter()
            end,
            desc = '[S]earch Treesitter [S]ymbols',
        },
        {
            '<leader>sgr',
            function()
                Snacks.picker.grep()
            end,
            desc = '[S]earch [G]rep',
        },
        {
            '<leader>sgs',
            function()
                Snacks.picker.git_status()
            end,
            desc = '[S]earch by [G]it [S]tatus',
        },
        {
            '<leader>sgc',
            function()
                require('utils.review').pick_changed_files()
            end,
            desc = '[S]earch [G]it [C]hanged files',
        },
        {
            '<leader>sgd',
            function()
                require('utils.review').pick()
            end,
            desc = '[S]earch [G]it [D]iff review base',
        },
        {
            '<leader>sgD',
            function()
                require('utils.review').reset()
            end,
            desc = '[S]earch [G]it [D]iff: clear review base',
        },
        {
            '<leader>sgb',
            function()
                Snacks.picker.git_branches()
            end,
            desc = '[S]earch by [G]it [B]ranches',
        },
        {
            '<leader>sdd',
            function()
                Snacks.picker.diagnostics()
            end,
            desc = '[S]earch [D]iagnostics',
        },
        {
            '<leader>sdb',
            function()
                Snacks.picker.diagnostics_buffer()
            end,
            desc = '[S]earch [D]iagnostics in [B]uffer',
        },
        {
            '<leader>sl',
            function()
                Snacks.picker.lazy()
            end,
            desc = '[S]earch [L]azy spec',
        },
        {
            '<leader>sr',
            function()
                Snacks.picker.resume()
            end,
            desc = '[R]esume previous search',
        },
        {
            '<leader>su',
            function()
                Snacks.picker.undo()
            end,
            desc = '[S]earch [u]ndos',
        },
        {
            '<leader>bdd',
            function()
                Snacks.bufdelete.delete()
            end,
            desc = '[B]uffer [D]elete current buffer',
        },
        {
            '<leader>bda',
            function()
                Snacks.bufdelete.all()
            end,
            desc = '[B]uffer [D]elete [A]ll',
        },
        {
            '<leader>bdo',
            function()
                Snacks.bufdelete.other()
            end,
            desc = '[B]uffer [D]elete [O]thers',
        },
    },
}
