return {
  { "shaunsingh/nord.nvim" },
  {
    "LazyVim/LazyVim",
    opts = {
      colorscheme = "nord",
    },
  },
  {
    "LazyVim/LazyVim",
    init = function()
      vim.api.nvim_create_autocmd("ColorScheme", {
        callback = function()
          local groups = {
            "Normal",
            "NormalNC",
            "NormalFloat",
            "SignColumn",
            "StatusLine",
            "StatusLineNC",
            "EndOfBuffer",
            "LineNr",
            "CursorLineNr",
            "FoldColumn",
            "FloatBorder",
            "NvimTreeNormal",
          }
          for _, g in ipairs(groups) do
            vim.api.nvim_set_hl(0, g, { bg = "NONE", ctermbg = "NONE" })
          end
        end,
      })
    end,
  },
}
