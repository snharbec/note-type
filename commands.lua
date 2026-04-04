local M = {}

function M.setup(cfg)
  local types_mod = require("note-type.types")
  local linker = require("note-type.linker")
  local expander = require("note-type.expander")
  local search = require("note-type.search")

  vim.api.nvim_create_user_command("NoteType", function(opts)
    local args = vim.split(opts.args, " ", { plain = false })
    local type_name = args[1]
    types_mod.create_type(type_name)
  end, { nargs = "+" })

  vim.api.nvim_create_user_command("NoteTypeNote", function(opts)
    local args = vim.split(opts.args, " ", { plain = false })
    local type_name = args[1]
    local subtype_name = args[2]
    types_mod.note(type_name, subtype_name)
  end, { nargs = "*" })

  vim.api.nvim_create_user_command("NoteTypeInsertLink", function(opts)
    local args = vim.split(opts.args, " ", { plain = false })
    local type_name = args[1]
    expander.insert_link_to_note_type(type_name)
  end, { nargs = "+" })

  vim.api.nvim_create_user_command("NoteTypeInsertFile", function()
    expander.insert_link_to_file()
  end, {})

  vim.api.nvim_create_user_command("NoteTypeInsertBlock", function()
    expander.insert_selection()
  end, {})

  vim.api.nvim_create_user_command("NoteBacklinks", function()
    local name = vim.fn.expand("%:t:r")
    local links = linker.get_backlinks(name)
    if #links == 0 then
      return vim.notify("No backlinks found")
    end
    vim.fn.setqflist({}, "r", {
      title = "Backlinks: " .. name,
      items = vim.tbl_map(function(f)
        return { filename = f, text = f }
      end, links),
    })
    vim.cmd("copen")
  end, {})

  local function is_mapped(mode, lhs)
    return vim.fn.maparg(lhs, mode) ~= ""
  end
  if is_mapped("n", cfg.keymap_group) then
    vim.keymap.del("n", cfg.keymap_group)
  end
  local function nmap(key, command, desc)
    vim.keymap.set({ "n", "v" }, cfg.keymap_group .. key, command, { desc = desc })
  end
  nmap("t", function()
    types_mod.note("daily")
  end, "Daily note")
  nmap("n", function()
    Snacks.picker.files({ cwd = cfg.notes_dir })
  end, "Open note")
  nmap("Nc", function()
    Snacks.picker.files({ cwd = cfg.notes_dir .. "/" .. cfg.types.company.dir })
  end, "Open company note")
  nmap("Np", function()
    Snacks.picker.files({ cwd = cfg.notes_dir .. "/" .. cfg.types.project.dir })
  end, "Open project note")
  nmap("Ne", function()
    Snacks.picker.files({ cwd = cfg.notes_dir .. "/" .. cfg.types.person.dir })
  end, "Open person note")
  nmap("Nd", function()
    Snacks.picker.files({ cwd = cfg.notes_dir .. "/" .. cfg.types.department.dir })
  end, "Open department note")
  nmap("Nt", function()
    Snacks.picker.files({ cwd = cfg.notes_dir .. "/" .. cfg.types.daily.dir })
  end, "Open daily note")
  nmap("P", function()
    types_mod.create_type("project")
  end, "Project Search / Create ")
  nmap("E", function()
    types_mod.create_type("person")
  end, "Person Search / Create")
  nmap("C", function()
    types_mod.create_type("company")
  end, "Company Search / Create")
  nmap("A", function()
    types_mod.create_type("department")
  end, "Department Search / Create")
  nmap("e", function()
    types_mod.note("person")
  end, "Person note")
  nmap("p", function()
    types_mod.note("project")
  end, "Project note")
  nmap("c", function()
    types_mod.note("company")
  end, "Company note")
  nmap("a", function()
    types_mod.note("department")
  end, "Department note")
  nmap("ss", function()
    search.interactive_search()
  end, "Search for attributes in notes")
  nmap("s.", function()
    search.repeat_interactive_search()
  end, "Repeat last search")
  nmap("st", function()
    search.search_by_tag()
  end, "Note Search by Tag")
  nmap("sl", function()
    search.live_search()
  end, "Note Search (Live)")
  nmap("sb", function()
    search.search_notes({ search_body = vim.fn.input("Search in body: ") })
  end, "Search in body")
  nmap("sx", function()
    search.interactive_todo()
  end, "Search in todos")
end

return M
