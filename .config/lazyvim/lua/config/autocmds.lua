-- Autocmds are automatically loaded on the VeryLazy event
-- Default autocmds that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/autocmds.lua
--
-- Add any additional autocmds here
-- with `vim.api.nvim_create_autocmd`
--
-- Or remove existing autocmds by their group name (which is prefixed with `lazyvim_` for the defaults)
-- e.g. vim.api.nvim_del_augroup_by_name("lazyvim_wrap_spell")

-- Desabilita spell check e diagnostico do LSP em arquivos markdown
vim.api.nvim_create_autocmd("FileType", {
  group = vim.api.nvim_create_augroup("disable_markdown_checks", { clear = true }),
  pattern = { "markdown" },
  callback = function(event)
    vim.opt_local.spell = false
    vim.diagnostic.enable(false, { bufnr = event.buf })
  end,
})
