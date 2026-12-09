-- Fuzzy Finder (files, lsp, etc)

return {
    'nvim-telescope/telescope.nvim',
    event = 'VimEnter',
    dependencies = {
        require('plugins.plenary-nvim'),
        require('plugins.telescope-fzf-native-nvim'),
        require('plugins.telescope-ui-select-nvim'),
        require('plugins.nvim-web-devicons'),
    },
    config = function()
        require('telescope').setup({
            extensions = {
                ['ui-select'] = {
                    require('telescope.themes').get_dropdown(),
                },
            },
        })

        -- Enable Telescope extensions if they are installed
        pcall(require('telescope').load_extension, 'fzf')
        pcall(require('telescope').load_extension, 'ui-select')

        -- See `:help telescope.builtin`
        local builtin = require('telescope.builtin')
        -- NOTE: Most are disabled in favor of snacks
        vim.keymap.set('n', '<leader>ss', builtin.treesitter, { desc = '[S]earch Treesitter [S]ymbols' })

        -- New picker for git changed files
        local pickers = require('telescope.pickers')
        local finders = require('telescope.finders')
        local conf = require('telescope.config').values
        local git_changed_picker = function(opts)
            opts = opts or require('telescope.themes').get_dropdown({
                prompt_title = 'Git changed files from main',
            })
            pickers
                .new(opts, {
                    prompt_title = 'git_changed',
                    finder = finders.new_table({
                        results = vim.fn.systemlist('git diff --name-only main...HEAD'),
                    }),
                    sorter = conf.generic_sorter(opts),
                })
                :find()
        end
        vim.keymap.set('n', '<leader>sgc', git_changed_picker, { desc = '[S]earch [G]it [C]hanged files' })

        -- Fuzzy find in buffer
        vim.keymap.set('n', '<leader>/', function()
            builtin.current_buffer_fuzzy_find(require('telescope.themes').get_dropdown({
                winblend = 10,
                previewer = false,
            }))
        end, { desc = '[/] Fuzzily search in current buffer' })
    end,
}
