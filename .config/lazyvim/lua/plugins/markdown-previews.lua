return {
  -- o extra lang.markdown traz o iamcco/markdown-preview.nvim; o preview usado é o mdkite
  { "iamcco/markdown-preview.nvim", enabled = false },
  {
    "selimacerbas/mdkite.nvim",
    dependencies = { "selimacerbas/kitehost.nvim" },
    cmd = "MdKite",
    keys = { { "<leader>cp", "<cmd>MdKite toggle<cr>", ft = "markdown", desc = "Markdown Preview" } },
    config = function()
      require("mdkite").setup({
        instance_mode = "takeover",
        port = 0,
        open_browser = true,
        -- browser = nil,
        browser = "qutebrowser",
        content_name = "content.md",
        index_name = "index.html",
        workspace_dir = nil,
        overwrite_index_on_start = true,
        auto_refresh = true,
        auto_refresh_events = {
          "InsertLeave",
          "TextChanged",
          "TextChangedI",
          "BufWritePost",
        },
        debounce_ms = 300,
        notify_on_refresh = false,
        mermaid_renderer = "mmdr",
        scroll_sync = true,
        bottom_padding = 1.0,
      })
    end,
  },
}
