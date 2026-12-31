vim.treesitter.language.register('tsx', 'typescriptreact')

vim.api.nvim_create_autocmd('FileType', {
    group = vim.api.nvim_create_augroup('native_treesitter', { clear = true }),
    pattern = '*',
    callback = function(args)
        pcall(vim.treesitter.start, args.buf)
    end,
})

vim.api.nvim_create_autocmd('TextYankPost', {
    desc = 'Highlight when yanking (copying) text',
    group = vim.api.nvim_create_augroup('highlight-yank', { clear = true }),
    callback = function()
        vim.hl.on_yank()
    end,
})
