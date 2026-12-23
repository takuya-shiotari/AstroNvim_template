-- ファイル全体の git blame を、GitHub の Blame 画面のように左側へ並べて表示する

local DATE_WIDTH = 14
local AUTHOR_WIDTH = 12
local SUMMARY_WIDTH = 36

-- 全角文字も表示幅で数えて、切り詰めと右側の空白埋めをする
local function fit(text, width) return vim.fn.printf("%-" .. width .. "." .. width .. "S", text) end

local function blame_formatter(_, info, context)
  local date = require("gitsigns.util").get_relative_time(info.author_time)
  local chunks = {
    { fit(date, DATE_WIDTH), context.hash_hl_group },
    { " " },
    { fit(info.author, AUTHOR_WIDTH), "Comment" },
    { " " },
    { fit(info.summary, SUMMARY_WIDTH) },
  }
  return chunks, false -- 1 行目にメッセージを出すので、2 行目の要約は出さない
end

local function toggle_blame()
  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    if vim.bo[vim.api.nvim_win_get_buf(win)].filetype == "gitsigns-blame" then
      vim.api.nvim_win_close(win, true)
      return
    end
  end
  require("gitsigns").blame()
end

---@type LazySpec
return {
  "lewis6991/gitsigns.nvim",
  keys = {
    { "<Leader>gB", toggle_blame, desc = "Toggle Git blame (whole file)" },
  },
  opts = { blame_formatter = blame_formatter },
}
