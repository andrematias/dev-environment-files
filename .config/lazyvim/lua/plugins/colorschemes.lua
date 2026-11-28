return {
  -- INFO: gruvbox
  { "ellisonleao/gruvbox.nvim", lazy = true },

  -- INFO: vscode (mesmo tema do Konsole: VS Code Light/Dark)
  {
    "Mofiqul/vscode.nvim",
    lazy = true,
    init = function()
      -- segue o claro/escuro do KDE: lê o esquema de cores do sistema e ajusta 'background'
      -- (o vscode usa a variante clara ou escura conforme 'background'). Atualiza ao iniciar,
      -- ao ganhar foco e ao receber SIGUSR1 (enviado pelo kde-tile-theme-watch).
      local function sync_background()
        if vim.fn.executable("kreadconfig6") == 0 then
          return
        end
        local scheme = vim.fn.system({ "kreadconfig6", "--file", "kdeglobals", "--group", "General", "--key", "ColorScheme" })
        local bg = scheme:lower():find("dark") and "dark" or "light"
        if vim.o.background ~= bg then
          vim.o.background = bg
        end
      end
      local group = vim.api.nvim_create_augroup("kde_system_theme", { clear = true })
      vim.api.nvim_create_autocmd({ "VimEnter", "FocusGained" }, { group = group, callback = sync_background })
      vim.api.nvim_create_autocmd("Signal", {
        group = group,
        pattern = "SIGUSR1",
        callback = function()
          vim.schedule(sync_background)
        end,
      })
    end,
  },

  -- temas que o LazyVim traz por padrão e não são usados
  { "folke/tokyonight.nvim", enabled = false },
  { "catppuccin/nvim", name = "catppuccin", enabled = false },

  -- INFO: apply theme with lazyvim
  {
    "LazyVim/LazyVim",
    opts = {
      colorscheme = "vscode",
    },
  },
}
