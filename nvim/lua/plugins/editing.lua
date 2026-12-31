---@diagnostic disable: undefined-global
local harpoon_keys = {
    {
        '<leader>H',
        function()
            require('harpoon'):list():add()
        end,
        desc = 'Harpoon file',
    },
    {
        '<leader>h',
        function()
            local harpoon = require('harpoon')
            harpoon.ui:toggle_quick_menu(harpoon:list())
        end,
        desc = 'Harpoon quick menu',
    },
}
for i = 1, 9 do
    harpoon_keys[#harpoon_keys + 1] = {
        '<leader>' .. i,
        function()
            require('harpoon'):list():select(i)
        end,
        desc = 'Harpoon to file ' .. i,
    }
end

return {
    {
        'ThePrimeagen/harpoon',
        branch = 'harpoon2',
        dependencies = { 'nvim-lua/plenary.nvim' },
        opts = {
            settings = { save_on_toggle = true, sync_on_ui_close = true },
        },
        keys = harpoon_keys,
    },
    {
        'MagicDuck/grug-far.nvim',
        opts = {},
        keys = {
            { '<leader>S', ':GrugFar<CR>', desc = 'GrugFar Open' },
        },
    },
    {
        'folke/todo-comments.nvim',
        dependencies = { 'nvim-lua/plenary.nvim' },
        opts = {},
        keys = {
            {
                ']t',
                function()
                    require('todo-comments').jump_next()
                end,
                desc = 'Jump to next todo comment',
            },
            {
                '[t',
                function()
                    require('todo-comments').jump_prev()
                end,
                desc = 'Jump to previous todo comment',
            },
            {
                '<leader>st',
                function()
                    Snacks.picker.todo_comments()
                end,
                desc = 'Search todo comments',
            },
        },
    },
    {
        'numToStr/Comment.nvim',
        opts = {},
    },
    {
        'tpope/vim-sleuth',
    },
}
