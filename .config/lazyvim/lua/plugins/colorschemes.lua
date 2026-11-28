return {
  -- INFO: gruvbox
  {
    "ellisonleao/gruvbox.nvim",
    lazy = true,
  },

  -- INFO: onedark
  {
    "navarasu/onedark.nvim",
    priority = 1000,
    config = function()
      require("onedark").setup({
        style = "darker",
      })
      -- require("onedark").load()
    end,
  },

  -- INFO: darkplus
  { "martinsione/darkplus.nvim" },

  --INFO: catppuccin
  {
    "catppuccin/nvim",
    init = function()
      -- segue o claro/escuro do KDE: lê o esquema de cores do sistema e ajusta 'background'
      -- (o catppuccin com flavour "auto" troca entre latte e mocha). Atualiza ao iniciar,
      -- ao ganhar foco e ao receber SIGUSR1 (enviado pelo kde-like-i3-theme-watch).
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
    config = function()
      require("catppuccin").setup({
        flavour = "auto", -- segue 'background': light = latte, dark = mocha
        background = {
          light = "latte",
          dark = "mocha",
        },
        transparent_background = false, -- disables setting the background color.
        float = {
          transparent = false, -- enable transparent floating windows
          solid = false, -- use solid styling for floating windows, see |winborder|
        },
        term_colors = false, -- sets terminal colors (e.g. `g:terminal_color_0`)
        dim_inactive = {
          enabled = false, -- dims the background color of inactive window
          shade = "dark",
          percentage = 0.15, -- percentage of the shade to apply to the inactive window
        },
        no_italic = false, -- Force no italic
        no_bold = false, -- Force no bold
        no_underline = false, -- Force no underline
        styles = { -- Handles the styles of general hi groups (see `:h highlight-args`):
          comments = { "italic" }, -- Change the style of comments
          conditionals = { "italic" },
          loops = {},
          functions = {},
          keywords = {},
          strings = {},
          variables = {},
          numbers = {},
          booleans = {},
          properties = {},
          types = {},
          operators = {},
          -- miscs = {}, -- Uncomment to turn off hard-coded styles
        },
        lsp_styles = {
          virtual_text = {
            errors = { "italic" },
            hints = { "italic" },
            warnings = { "italic" },
            information = { "italic" },
            ok = { "italic" },
          },
          underlines = {
            errors = { "underline" },
            hints = { "underline" },
            warnings = { "underline" },
            information = { "underline" },
            ok = { "underline" },
          },
          inlay_hints = {
            background = true,
          },
        },
        color_overrides = {},
        custom_highlights = {},
        default_integrations = true,
        auto_integrations = false,
        integrations = {
          cmp = true,
          gitsigns = true,
          nvimtree = true,
          notify = false,
          mini = {
            enabled = true,
            indentscope_color = "",
          },
        },
      })
    end,
  },
  -- INFO: apply theme with lazyvim
  {
    "LazyVim/LazyVim",
    opts = {
      colorscheme = "catppuccin-nvim",
    },
  },
}
