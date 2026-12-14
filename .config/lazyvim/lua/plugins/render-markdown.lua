local fts = { "markdown", "norg", "rmd", "org", "codecompanion" }

-- no modo leitura j/k rolam a tela uma linha visível por vez. Linhas de tabela quebradas ficam ocultas
-- (altura 0) e o render aparece como linhas virtuais acima da próxima linha visível; o cursor não para
-- nelas, então mover o cursor ou o <C-e>/<C-y> puro pulam o bloco inteiro ou travam.

local function height(lnum)
  local h = vim.api.nvim_win_text_height(0, { start_row = lnum - 1, end_row = lnum - 1 })
  return h.all - h.fill, h.fill
end

local function down()
  -- <C-e> passa pelas linhas virtuais uma a uma; só falta pular as linhas ocultas
  for _ = 1, vim.fn.line("$") do
    local before = vim.fn.winsaveview()
    -- cursor na borda de baixo: se o <C-e> o empurrar para uma linha oculta, o nvim recalcula a tela
    vim.cmd("normal! L" .. vim.keycode("<C-e>"))
    local v = vim.fn.winsaveview()
    if v.topline == before.topline and v.topfill == before.topfill and v.skipcol == before.skipcol then
      return -- fim do arquivo
    end
    if v.topfill > 0 or height(v.topline) > 0 then
      return
    end
  end
end

local function up()
  -- <C-y> pula todas as linhas virtuais de uma vez quando há linhas ocultas antes delas: sobe à mão
  local v = vim.fn.winsaveview()
  local _, fill = height(v.topline)
  if v.skipcol == 0 and v.topfill < fill then
    vim.fn.winrestview({ topline = v.topline, topfill = v.topfill + 1, skipcol = 0 })
    return
  end
  local prev = v.topline - 1
  while prev > 1 and height(prev) == 0 do
    prev = prev - 1
  end
  local _, prev_fill = height(prev)
  if v.skipcol > 0 or (prev == v.topline - 1 and prev_fill == 0) then
    vim.cmd("normal! H" .. vim.keycode("<C-y>")) -- sem linhas ocultas ou virtuais no caminho, o nativo resolve
  elseif prev >= 1 then
    vim.fn.winrestview({ topline = prev, topfill = 0, skipcol = 0 })
  end
end

-- no modo leitura o cursor fica escondido (o cursor não para nas linhas virtuais e seus saltos fazem perder
-- o ponto de leitura). 'guicursor' é global: esconde só no modo normal e só na janela do buffer em leitura.
local saved_guicursor
local function cursor(hide)
  if hide and not saved_guicursor then
    vim.api.nvim_set_hl(0, "RenderMarkdownLeituraCursor", { blend = 100, nocombine = true })
    saved_guicursor = vim.o.guicursor
    vim.o.guicursor = saved_guicursor .. ",n:block-RenderMarkdownLeituraCursor"
  elseif not hide and saved_guicursor then
    vim.o.guicursor = saved_guicursor
    saved_guicursor = nil
  end
end

local function rendered(buf)
  return require("render-markdown").get(buf or vim.api.nvim_get_current_buf())
end

local function scroll(step, native)
  return function()
    cursor(rendered())
    -- render desligado pelo <leader>um: j/k normais (como o LazyVim: gj/gk sem contagem)
    if not rendered() then
      vim.cmd("normal! " .. (vim.v.count == 0 and "g" .. native or vim.v.count .. native))
      return
    end
    local so = vim.wo.scrolloff
    vim.wo.scrolloff = 0
    for _ = 1, vim.v.count1 do
      step()
    end
    vim.cmd("normal! M") -- cursor (escondido) numa linha visível no meio da tela, para quando sair da leitura
    vim.wo.scrolloff = so
  end
end

local keys = { j = scroll(down, "j"), k = scroll(up, "k"), ["<Down>"] = scroll(down, "j"), ["<Up>"] = scroll(up, "k") }

local function reading_keys(buf, on)
  for lhs, rhs in pairs(keys) do
    if on then
      vim.keymap.set("n", lhs, rhs, { buffer = buf, desc = "Rolar (modo leitura)" })
    else
      pcall(vim.keymap.del, "n", lhs, { buffer = buf })
    end
  end
  local group = vim.api.nvim_create_augroup("render_markdown_leitura_" .. buf, { clear = true })
  if on then
    vim.api.nvim_create_autocmd({ "BufEnter", "WinEnter" }, {
      group = group,
      buffer = buf,
      callback = function()
        cursor(rendered(buf))
      end,
    })
    vim.api.nvim_create_autocmd({ "BufLeave", "WinLeave" }, {
      group = group,
      buffer = buf,
      callback = function()
        cursor(false)
      end,
    })
  else
    vim.api.nvim_del_augroup_by_id(group)
  end
  cursor(on)
end

return {
  {
    "MeanderingProgrammer/render-markdown.nvim",
    -- fork (branch leitura): modo leitura não desrenderiza linhas de tabela quebradas
    url = "https://github.com/andrematias/render-markdown.nvim",
    branch = "leitura",
    opts = {
      -- linha horizontal entre cada linha do corpo da tabela
      pipe_table = { grid = true },
    },
    keys = {
      {
        "<leader>uM",
        function()
          -- modo leitura neste buffer: anti-conceal desligado (render fica na linha do cursor) e j/k rolam a
          -- tela; desligado volta ao render original. O <leader>um continua ligando/desligando o render.
          local buf = vim.api.nvim_get_current_buf()
          local config = require("render-markdown.state").get_config(buf)
          if not config then
            return
          end
          config.anti_conceal.enabled = not config.anti_conceal.enabled
          reading_keys(buf, not config.anti_conceal.enabled)
          if not config.anti_conceal.enabled and not config.enabled then
            require("render-markdown").buf_enable() -- entrar na leitura liga o render
          end
          require("render-markdown").render({ buf = buf })
          vim.notify("Markdown modo leitura: " .. (config.anti_conceal.enabled and "off" or "on"))
        end,
        ft = fts,
        desc = "Render Markdown modo leitura",
      },
    },
  },
}
