local M = {}

--- Build picker entries from first-parent log and branch reference output.
--- @param log_lines string[] `git log --format=%H%x09%h %s%d` output, newest first.
--- @param branch_lines string[] `git for-each-ref` output with hash, full ref name, and subject.
--- @return table[] Commit entries by depth, then branch entries, then the reset entry.
function M.items(log_lines, branch_lines)
    local items = {}
    local known = {}
    for depth, line in ipairs(log_lines) do
        local hash, text = line:match('^(%x+)\t(.*)$')
        if hash then
            known[hash] = true
            items[#items + 1] = { text = ('HEAD~%d  %s'):format(depth - 1, text), ref = hash }
        end
    end
    for _, line in ipairs(branch_lines) do
        local hash, full_ref, text = line:match('^(%x+)\t(%S+) (.*)$')
        if hash and not known[hash] then
            local ref = full_ref:gsub('^refs/heads/', ''):gsub('^refs/remotes/', '')
            items[#items + 1] = { text = ('%-20s %s'):format(ref, text), ref = ref }
        end
    end
    items[#items + 1] = { text = '(clear review base)', reset = true }
    return items
end

--- Clear the review base for all buffers.
function M.reset()
    require('gitsigns').reset_base(true)
end

--- Pick a review base, pin Gitsigns to it, and open the hunk diff picker.
function M.pick()
    local log = vim.fn.systemlist({ 'git', 'log', '--first-parent', '-n', '100', '--format=%H%x09%h %s%d' })
    if vim.v.shell_error ~= 0 then
        vim.notify('Review base: not a Git repository', vim.log.levels.ERROR)
        return
    end
    local branches = vim.fn.systemlist({
        'git',
        'for-each-ref',
        '--format=%(objectname)%09%(refname) %(objectname:short) %(subject)',
        'refs/heads',
        'refs/remotes',
    })
    Snacks.picker.pick({
        title = 'Review base',
        items = M.items(log, branches),
        format = 'text',
        confirm = function(picker, item)
            picker:close()
            if not item then
                return
            end
            if item.reset then
                M.reset()
                return
            end
            require('gitsigns').change_base(item.ref, true)
            Snacks.picker.git_diff({ base = item.ref })
        end,
    })
end

--- Pick files changed against the remote default branch (fallback: `main`).
function M.pick_changed_files()
    local base = vim.trim(vim.fn.system({ 'git', 'symbolic-ref', '--short', 'refs/remotes/origin/HEAD' }))
    if vim.v.shell_error ~= 0 or base == '' then
        base = 'main'
    end
    local files = vim.fn.systemlist({ 'git', 'diff', '--name-only', base .. '...HEAD' })
    if vim.v.shell_error ~= 0 then
        vim.notify('Failed to list git changes against ' .. base, vim.log.levels.WARN)
        return
    end
    local items = {}
    for _, file in ipairs(files) do
        items[#items + 1] = { text = file, file = file }
    end
    Snacks.picker.pick({
        title = 'Git changed files from ' .. base,
        items = items,
        format = 'file',
    })
end

return M
