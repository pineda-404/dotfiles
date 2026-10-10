-- Configuración de temas en LazyVim
-- Tema por defecto y filtro exclusivo para tus temas locales en colors/
return {
  -- 1. Tema por defecto: obsidian-minimal
  {
    "LazyVim/LazyVim",
    opts = function(_, opts)
      opts.colorscheme = function()
        dofile(vim.fn.stdpath("config") .. "/colors/obsidian-minimal.lua")
      end
    end,
  },

  -- 2. Desactivar el tema por defecto de LazyVim (tokyonight)
  {
    "folke/tokyonight.nvim",
    enabled = false,
  },

  -- 3. Filtrar el selector de temas (<leader>uC) para que SOLO muestre tus temas locales
  -- Elimina los 50+ temas prehistóricos de Neovim (habamax, desert, peachpuff, etc.)
  {
    "folke/snacks.nvim",
    opts = {
      picker = {
        sources = {
          colorschemes = {
            transform = function(item)
              local config_colors = vim.fn.stdpath("config") .. "/colors"
              if not (item.file and item.file:find(config_colors, 1, true)) then
                return false
              end
            end,
          },
        },
      },
    },
  },
}
