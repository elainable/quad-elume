vim.lsp.config("luau-lsp", {
    cmd = {
        "luau-lsp",
        "lsp",
        "--flag:LuauSolverV2=true"
    },
    filetypes = { "luau" },
})

vim.lsp.enable("luau-lsp")

