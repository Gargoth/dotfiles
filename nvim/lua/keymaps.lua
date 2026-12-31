vim.keymap.set('n', '<Esc>', '<cmd>nohlsearch<CR>')
vim.keymap.set('n', '<leader>`', '<C-6>', { desc = 'Go to previous (alternate) buffer' })
vim.keymap.set('n', '<leader>yy', ':%y+<CR>', { desc = 'Yank entire buffer to unnamed clipboard' })

-- Copy `path:first-last` of the visual selection, path relative to cwd
vim.keymap.set('x', '<leader>cr', function()
    local first, last = vim.fn.line('v'), vim.fn.line('.')
    if first > last then
        first, last = last, first
    end
    local ref = vim.fn.expand('%:.') .. ':' .. first .. (first == last and '' or '-' .. last)
    vim.fn.setreg('+', ref)
    vim.notify('Copied ' .. ref)
    vim.api.nvim_feedkeys(vim.keycode('<Esc>'), 'n', false)
end, { desc = '[C]ode [R]eference: copy path:lines to clipboard' })

vim.keymap.set('n', '<leader>ce', vim.diagnostic.open_float, { desc = 'Show [C]ode diagnostic [E]rror messages' })
vim.keymap.set('n', '<leader>cq', vim.diagnostic.setloclist, { desc = 'Open [C]ode diagnostic [Q]uickfix list' })

vim.keymap.set('n', '<leader>q', function()
    for _, win in ipairs(vim.fn.getwininfo()) do
        if win.quickfix == 1 and win.loclist == 0 then
            vim.cmd.cclose()
            return
        end
    end
    vim.cmd.copen()
end, { desc = 'Toggle [q]uickfix list' })

-- Split navigation
vim.keymap.set('n', '<C-h>', '<C-w><C-h>', { desc = 'Move focus to the left window' })
vim.keymap.set('n', '<C-l>', '<C-w><C-l>', { desc = 'Move focus to the right window' })
vim.keymap.set('n', '<C-j>', '<C-w><C-j>', { desc = 'Move focus to the lower window' })
vim.keymap.set('n', '<C-k>', '<C-w><C-k>', { desc = 'Move focus to the upper window' })

-- Split resizing
vim.keymap.set('n', '<M-k>', ':resize -2<CR>', { silent = true })
vim.keymap.set('n', '<M-j>', ':resize +2<CR>', { silent = true })
vim.keymap.set('n', '<M-h>', ':vertical resize -2<CR>', { silent = true })
vim.keymap.set('n', '<M-l>', ':vertical resize +2<CR>', { silent = true })

-- LSP commands
vim.keymap.set('n', '<leader>LI', ':checkhealth vim.lsp<CR>', { desc = '[L]sp [I]nfo' })
vim.keymap.set('n', '<leader>LR', ':lsp restart<CR>', { desc = '[L]sp [R]estart' })
vim.keymap.set('n', '<leader>LS', ':lsp stop<CR>', { desc = '[L]sp [S]top' })
vim.keymap.set('n', '<leader>LL', ':lua vim.cmd.edit(vim.lsp.get_log_path())<CR>', { desc = '[L]sp [L]og' })

-- UI toggles
vim.keymap.set('n', '<leader>uc', function()
    vim.o.conceallevel = vim.o.conceallevel == 0 and 2 or 0
    vim.notify('Conceal level: ' .. vim.o.conceallevel)
end, { desc = 'Toggle [C]onceal between 0 and 2' })

vim.keymap.set('n', '<leader>uw', function()
    local enable = not vim.o.wrap
    vim.o.wrap = enable
    vim.o.linebreak = enable
    vim.notify('Text wrap: ' .. tostring(enable))
end, { desc = 'Toggle [W]rap and Linebreak' })

vim.keymap.set('n', '<leader>md', ':set ft=markdown<CR>', { desc = 'Set filetype to [m]arkd[d]own' })
vim.keymap.set('n', '<leader>l', '<cmd>Lazy<CR>', { desc = 'Open [L]azy' })
