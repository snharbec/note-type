local M = {}

function M.insert_link_to_note_type(sub_element)
  local cfg = require("note-type").config
  local cwd = cfg.notes_dir .. "/" .. sub_element
  Snacks.picker.files({
    cwd = cwd,
    title = "Search " .. sub_element,
    cmd = cfg.find_command,
    args = { "--max-depth", "1" },
    matcher = {
      fuzzy = true,
      frecency = true,
      history_bonus = true,
      ignore_case = true,
    },
    file = {
      filename_first = true,
      git_status = false,
      truncate = "center",
    },
    actions = {
      confirm = function(picker, item)
        picker:close()
        local element = item.file
        local row, col = unpack(vim.api.nvim_win_get_cursor(0))
        local text = "[[" .. element .. "]]"
        vim.api.nvim_buf_set_text(0, row - 1, col, row - 1, col, { text .. "  " })
        vim.api.nvim_win_set_cursor(0, { row, col + #text + 5 })
        vim.schedule(function()
          vim.cmd("startinsert")
        end)
      end,
    },
  })
end

function M.insert_link_to_file()
  local cfg = require("note-type").config
  local abs_path = cfg.abs_path
  if abs_path and #abs_path > 0 then
    local name = vim.fn.fnamemodify(abs_path, ":t")
    local row, col = unpack(vim.api.nvim_win_get_cursor(0))
    local text = "[" .. name .. "](" .. abs_path .. ")"
    vim.api.nvim_buf_set_text(0, row - 1, col, row - 1, col, { text .. "  " })
    vim.api.nvim_win_set_cursor(0, { row, col + #text + 5 })
    vim.cmd("startinsert")
  end
end

M.insert_selection = function()
  local cfg = require("note-type").config
  if cfg.selected and #cfg.selected > 0 then
    local row, col = unpack(vim.api.nvim_win_get_cursor(0))
    row = row - 1
    local text = { "```" .. cfg.file_type }
    text = vim.list_extend(text, cfg.selected)
    table.insert(text, "```")
    table.insert(text, "")
    vim.api.nvim_buf_set_text(0, row, col, row, col, text)
    vim.api.nvim_win_set_cursor(0, { row, col + #text + 5 })
  else
    print("No selection")
  end
  vim.cmd("startinsert")
end

local imap = function(lhs, rhs, desc)
  local cfg = require("note-type").config
  vim.keymap.set("i", cfg.insert_group .. lhs, rhs, { desc = desc, buffer = true })
end

function M.register_smart_inserter()
  imap("p", "<C-o>:NoteTypeInsertLink project<CR>")
  imap("e", "<C-o>:NoteTypeInsertLink person<CR>")
  imap("c", "<C-o>:NoteTypeInsertLink company<CR>")
  imap("d", "<C-o>:NoteTypeInsertLink department<CR>")
  imap("t", "<C-o>:NoteTypeInsertLink daily<CR>")
  imap("f", "<C-o>:NoteTypeInsertFile<CR>")
  imap("b", "<C-o>:NoteTypeInsertBlock<CR>")
end

return M
