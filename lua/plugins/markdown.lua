-- Render Markdown inside the buffer while editing it.

---@type LazySpec
return {
  "MeanderingProgrammer/render-markdown.nvim",
  keys = {
    { "<Leader>um", "<Cmd>RenderMarkdown buf_toggle<CR>", ft = "markdown", desc = "Toggle Markdown rendering" },
  },
  opts = {
    -- Keep rendering in every mode, including insert.
    render_modes = true,
    -- Show the raw source only on the cursor line so it stays editable.
    anti_conceal = { enabled = true },
  },
}
