-- Options are automatically loaded before lazy.nvim startup
-- Default options that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/options.lua
-- Add any additional options here
vim.opt.spelllang = { "en", "es" }

-- Título inteligente y dinámico para las pestañas de Ghostty / Terminal
-- Resuelve el problema de pestañas con título 'v': detecta el proyecto y el archivo abierto
vim.opt.title = true
function _G.custom_tab_title()
  local root = vim.fs.root(0, { ".git" })
  local project = root and vim.fs.basename(root) or vim.fn.fnamemodify(vim.fn.getcwd(), ":t")
  local file = vim.fn.expand("%:t")
  local ft = vim.bo.filetype
  local mod = vim.bo.modified and " [+]" or ""

  if file ~= "" then
    return project .. " — " .. file .. mod
  elseif ft ~= "" then
    return project .. " — [" .. ft .. "]"
  else
    return project .. " [nvim]"
  end
end
vim.opt.titlestring = "%{v:lua.custom_tab_title()}"
