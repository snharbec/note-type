local M = {}

local function get_backlinks(name)
  local cfg = require("note-type").config
  local result = {}
  local handles = io.popen(cfg.find_command .. " -g '*' " .. cfg.notes_dir .. " | head -100")
  if handles then
    for file in handles:lines() do
      local f = io.open(file, "r")
      if f then
        for line in f:lines() do
          if string.find(line, "[\\[]" .. name .. "[\\]]") then
            table.insert(result, file)
            break
          end
        end
        f:close()
      end
    end
    handles:close()
  end
  return result
end

function M.search_notes(opts)
  opts = opts or {}
  local cfg = require("note-type").config
  local search_term = opts.search_body or ""
  Snacks.picker.files({
    cwd = cfg.notes_dir,
    title = "Search: " .. search_term,
    cmd = cfg.find_command,
    args = { "--max-depth", "10" },
    matcher = { fuzzy = true, ignore_case = true },
  })
end

function M.interactive_search()
  local cfg = require("note-type").config
  local search_term = vim.fn.input("Search for attributes in notes: ")
  if #search_term > 0 then
    M.search_notes({ search_body = search_term })
    M.last_search = search_term
  end
end

function M.repeat_interactive_search()
  local term = M.last_search or ""
  if #term == 0 then
    M.interactive_search()
  else
    M.search_notes({ search_body = term })
  end
end

function M.search_by_tag()
  local tag = vim.fn.input("Search by tag: ")
  if #tag > 0 then
    M.search_notes({ search_body = "[" .. tag .. "]" })
  end
end

function M.live_search()
  local cfg = require("note-type").config
  Snacks.picker.files({
    cwd = cfg.notes_dir,
    title = "Live Search",
    cmd = cfg.find_command,
    args = { "--max-depth", "10" },
    matcher = { fuzzy = true, ignore_case = true },
  })
end

function M.interactive_todo()
  local cfg = require("note-type").config
  local todo_type = vim.fn.input("Search todo type (e.g., TODO, DONE): ")
  if #todo_type > 0 then
    M.search_notes({ search_body = "[" .. todo_type .. "]" })
  end
end

M.get_backlinks = get_backlinks

return M
