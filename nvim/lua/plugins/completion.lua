local function download_native()
    require('blink.pairs').download():pwait(60000)
end

return {
    {
        'saghen/blink.cmp',
        version = '1.10.2',
        dependencies = { 'rafamadriz/friendly-snippets' },
        ---@module 'blink.cmp'
        ---@type blink.cmp.Config
        opts = {
            keymap = { preset = 'default' },
            appearance = { nerd_font_variant = 'mono' },
            completion = { documentation = { auto_show = true } },
            sources = { default = { 'lsp', 'path', 'snippets', 'buffer' } },
            fuzzy = { implementation = 'prefer_rust_with_warning' },
        },
        opts_extend = { 'sources.default' },
    },
    {
        'saghen/blink.pairs',
        version = '0.7.1',
        dependencies = 'saghen/blink.download',
        build = download_native,
        config = function(_, opts)
            local pairs = require('blink.pairs')
            -- Lazy only runs build on install/update, so fetch a missing library on load.
            if not pairs.library_available() then
                download_native()
            end
            pairs.setup(opts)
        end,
        ---@module 'blink.pairs'
        ---@type blink.pairs.Config
        opts = {
            mappings = { enabled = true, cmdline = true, disabled_filetypes = {}, pairs = {} },
            highlights = { enabled = false },
            debug = false,
        },
    },
}
