return {
    'romus204/tree-sitter-manager.nvim',
    config = function()
        require('tree-sitter-manager').setup({
            ensure_installed = {}, -- Install explicitly with :TSInstallSync; revisions are pinned by the plugin lockfile.
            auto_install = false,
        })
    end,
    keys = {
        {
            '<leader>ct',
            '<cmd>TSManager<cr>',
            desc = 'Toggle tree-sitter manager',
        },
    },
}
