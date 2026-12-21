-- Translate buffer text. The text is sent to an external translation service:
-- a shared Google Apps Script endpoint run by the author of translate.nvim.

local BATCH_SIZE = 50
local MAX_ATTEMPTS = 4
local RETRY_DELAY_MS = 3000
local TIMEOUT_MS = 60000

local function notify(message, level) vim.notify(message, level, { title = "translate.nvim" }) end

local function request(lines, attempt, on_done)
  local cmd, args = require("translate.preset.command.google").cmd(lines, { target = "JA" })
  vim.system(
    vim.list_extend({ cmd }, args),
    { text = true, timeout = TIMEOUT_MS },
    vim.schedule_wrap(function(result)
      local ok, translated = pcall(vim.json.decode, result.stdout)
      if result.code == 0 and ok and type(translated) == "table" and #translated == #lines then
        on_done(translated)
      elseif attempt < MAX_ATTEMPTS then
        vim.defer_fn(function() request(lines, attempt + 1, on_done) end, RETRY_DELAY_MS * attempt)
      else
        local reason = result.code ~= 0 and "curl exit code " .. result.code or "rate limit or invalid response"
        notify("Translation failed: " .. reason, vim.log.levels.ERROR)
      end
    end)
  )
end

local function show(translated, source)
  local positions = { _lines = source }
  for row, line in ipairs(source) do
    positions[row] = { row = row, col = { 1, #line } }
  end
  require("translate.preset.output.split").cmd(translated, positions)
end

-- `:Translate` ignores ranges such as `%`, and the endpoint calls the translation API once per line,
-- so a long buffer hits its rate limit. Send non-blank lines in sequential batches instead.
-- One output line per source line keeps the document structure.
local function translate_buffer()
  local source = vim.api.nvim_buf_get_lines(0, 0, -1, false)
  local rows = vim.tbl_filter(function(row) return source[row]:find "%S" ~= nil end, vim.fn.range(1, #source))
  if #rows == 0 then return notify("Nothing to translate", vim.log.levels.WARN) end

  local function run(first, output)
    if first > #rows then return show(output, source) end
    local batch = vim.list_slice(rows, first, first + BATCH_SIZE - 1)
    request(vim.tbl_map(function(row) return source[row] end, batch), 1, function(translated)
      local by_row = {}
      for i, row in ipairs(batch) do
        by_row[row] = translated[i]
      end
      local merged = {}
      for row, line in ipairs(output) do
        merged[row] = by_row[row] or line
      end
      run(first + BATCH_SIZE, merged)
    end)
  end

  notify("Translating " .. #rows .. " lines...", vim.log.levels.INFO)
  run(1, source)
end

---@type LazySpec
return {
  "uga-rosa/translate.nvim",
  cmd = "Translate",
  keys = {
    { "<Leader>Ta", translate_buffer, desc = "Translate buffer to Japanese" },
    { "<Leader>Tr", ":Translate JA<CR>", mode = "x", silent = true, desc = "Translate selection to Japanese" },
  },
}
