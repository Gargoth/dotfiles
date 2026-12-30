-- Let vtsls resolve Svelte imports and references through the Svelte server's bundled TypeScript plugin.
local svelte_plugin = vim.fs.joinpath(vim.fn.stdpath('data'), 'mason', 'packages', 'svelte-language-server', 'node_modules', 'typescript-svelte-plugin')

local settings = {}
if vim.fn.isdirectory(svelte_plugin) == 1 then
    settings.vtsls = {
        tsserver = {
            globalPlugins = {
                {
                    name = 'typescript-svelte-plugin',
                    location = svelte_plugin,
                    enableForWorkspaceTypeScriptVersions = true,
                },
            },
        },
    }
end

return {
    filetypes = {
        'javascript',
        'javascriptreact',
        'typescript',
        'typescriptreact',
    },
    settings = settings,
}
