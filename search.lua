local M = {}

--- Configuration for the note_search picker
M.config = {
  -- Path to the note_search binary
  note_search_cmd = "note_search",
  -- Database path (optional, uses env var or default if not set)
  database_path = nil,
  -- Note directory path (optional, uses env var or default if not set)
  note_dir = nil,
}

--- State to store last interactive search for repeating
M.last_search = {
  attribute = nil,
  value = nil,
  text = nil,
}

--- Setup function to configure the picker
function M.setup(opts)
  M.config = vim.tbl_deep_extend("force", M.config, opts or {})
end

--- Execute note_search command and return results
local function execute_note_search(args)
  local cmd = M.config.note_search_cmd
  if M.config.database_path then
    cmd = cmd .. " -d " .. vim.fn.shellescape(M.config.database_path)
  end
  cmd = cmd .. " " .. args

  local output = vim.fn.system(cmd)
  if vim.v.shell_error ~= 0 then
    vim.notify("note_search failed: " .. output, vim.log.levels.ERROR)
    return nil
  end

  local results = {}
  for line in output:gmatch("[^\r\n]+") do
    table.insert(results, line)
  end
  return results
end

--- Search notes with filters and open in Snacks picker
function M.search_notes(opts)
  opts = opts or {}

  -- Build command arguments
  local args = "notes"

  if opts.tags then
    args = args .. " --tags " .. vim.fn.shellescape(opts.tags)
  end

  if opts.links then
    args = args .. " --links " .. vim.fn.shellescape(opts.links)
  end

  if opts.attributes then
    args = args .. " --attributes " .. vim.fn.shellescape(opts.attributes)
  end

  if opts.text then
    args = args .. " --text " .. vim.fn.shellescape(opts.text)
  end

  if opts.search_body then
    args = args .. " --search-body " .. vim.fn.shellescape(opts.search_body)
  end

  if opts.date_range then
    args = args .. " --date-range " .. vim.fn.shellescape(opts.date_range)
  end

  if opts.start_date then
    args = args .. " --start-date " .. vim.fn.shellescape(opts.start_date)
  end

  if opts.end_date then
    args = args .. " --end-date " .. vim.fn.shellescape(opts.end_date)
  end

  -- Always use absolute paths for better editor integration
  args = args .. " --absolute-path"
  args = args .. " --sort created"

  -- Get results
  local results = execute_note_search(args)
  if not results or #results == 0 then
    vim.notify("No notes found", vim.log.levels.INFO)
    return
  end

  -- Open Snacks picker
  Snacks.picker.pick({
    title = "Note Search",
    items = vim.tbl_map(function(line)
      -- Parse line format for notes: "/path/file.md [X todos, Y links]"
      -- Parse line format for todos: ""/path/file.md":LINENUM text"
      local filename, line_num, text

      -- Try todo format first (quoted filename with line number)
      filename, line_num, text = line:match('^"([^"]+)":(%d+)%s+(.*)$')

      if not filename then
        -- Try note format (filename followed by bracket info)
        -- Pattern: match everything up to " [N todos, M links]"
        filename = line:match("^(.+)%s+%[%d+%s+todos")
        if not filename then
          -- Alternative pattern for bracket format
          filename = line:match("^(.+)%s+%[")
        end
        if filename then
          line_num = 1
          text = filename
        else
          -- Fallback: use whole line as filename
          filename = line
          line_num = 1
          text = line
        end
      end

      return {
        text = text or filename,
        file = filename,
        pos = { tonumber(line_num) or 1, 0 },
      }
    end, results),
    format = "file",
    preview = "file",
    confirm = function(picker, item)
      picker:close()
      if item then
        vim.cmd("edit " .. vim.fn.fnameescape(item.file))
        if item.pos then
          vim.api.nvim_win_set_cursor(0, { item.pos[1], item.pos[2] })
        end
      end
    end,
  })
end

--- Get list of all tags
function M.get_tags()
  local results = execute_note_search("values tag")
  if not results then
    return {}
  end

  -- Skip header line "Unique values for 'tag':"
  local tags = {}
  for i, line in ipairs(results) do
    if i > 1 and line:match("^%s+") then
      table.insert(tags, line:match("^%s+(.+)$"))
    end
  end
  return tags
end

--- Get list of all links
function M.get_links()
  local results = execute_note_search("values link")
  if not results then
    return {}
  end

  local links = {}
  for i, line in ipairs(results) do
    if i > 1 and line:match("^%s+") then
      table.insert(links, line:match("^%s+(.+)$"))
    end
  end
  return links
end

--- Get list of all attribute names
function M.get_attribute_names()
  local results = execute_note_search("attributes")
  if not results then
    return {}
  end

  local attributes = {}
  for i, line in ipairs(results) do
    if i > 1 and line:match("^%s+") then
      table.insert(attributes, line:match("^%s+(.+)$"))
    end
  end
  return attributes
end

--- Get values for a specific attribute
function M.get_attribute_values(attr_name)
  local results = execute_note_search("values attr:" .. attr_name)
  if not results then
    return {}
  end

  local values = {}
  for i, line in ipairs(results) do
    if i > 1 and line:match("^%s+") then
      table.insert(values, line:match("^%s+(.+)$"))
    end
  end
  return values
end

--- Interactive picker: Select attribute first, then value, then search
function M.interactive_search()
  -- Step 1: Select attribute
  local attributes = M.get_attribute_names()
  if #attributes == 0 then
    vim.notify("No attributes found in database", vim.log.levels.WARN)
    return
  end

  Snacks.picker.select(attributes, {
    prompt = "Select Attribute",
  }, function(attr)
    if not attr then
      return
    end

    -- Step 2: Select value for the attribute
    local values = M.get_attribute_values(attr)
    if #values == 0 then
      vim.notify("No values found for attribute: " .. attr, vim.log.levels.WARN)
      return
    end

    Snacks.picker.select(values, {
      prompt = "Select Value for " .. attr,
    }, function(val)
      if not val then
        return
      end

      -- Step 3: Input text to search within results
      vim.ui.input({
        prompt = "Search text (optional, press Enter to skip): ",
        default = "",
      }, function(input)
        -- Step 4: Save search parameters for repeat functionality
        M.last_search.attribute = attr
        M.last_search.value = val
        M.last_search.text = input

        -- Step 5: Perform the search
        local search_opts = {
          attributes = attr .. "=" .. val,
        }
        if input and input ~= "" then
          search_opts.text = input
        end
        M.search_notes(search_opts)
      end)
    end)
  end)
end

--- Interactive picker: Select attribute first, then value, then todo
function M.interactive_todo()
  -- Step 1: Select attribute
  local attributes = M.get_attribute_names()
  if #attributes == 0 then
    vim.notify("No attributes found in database", vim.log.levels.WARN)
    return
  end

  Snacks.picker.select(attributes, {
    prompt = "Select Attribute",
  }, function(attr)
    if not attr then
      return
    end

    -- Step 2: Select value for the attribute
    local values = M.get_attribute_values(attr)
    if #values == 0 then
      vim.notify("No values found for attribute: " .. attr, vim.log.levels.WARN)
      return
    end

    Snacks.picker.select(values, {
      prompt = "Select Value for " .. attr,
    }, function(val)
      if not val then
        return
      end

      -- Step 3: Input text to search within results
      vim.ui.input({
        prompt = "Search text (optional, press Enter to skip): ",
        default = "",
      }, function(input)
        -- Step 4: Save search parameters for repeat functionality
        M.last_search.attribute = attr
        M.last_search.value = val
        M.last_search.text = input

        -- Step 5: Perform the search
        local search_opts = {
          attributes = attr .. "=" .. val,
        }
        if input and input ~= "" then
          search_opts.text = input
        end
        search_opts.open = true
        M.search_todos(search_opts)
      end)
    end)
  end)
end

--- Repeat the last interactive search with same parameters
function M.repeat_interactive_search()
  if not M.last_search.attribute or not M.last_search.value then
    vim.notify("No previous interactive search to repeat", vim.log.levels.WARN)
    return
  end

  -- Reconstruct the search options
  local search_opts = {
    attributes = M.last_search.attribute .. "=" .. M.last_search.value,
  }

  if M.last_search.text and M.last_search.text ~= "" then
    search_opts.text = M.last_search.text
  end

  -- Show what we're searching
  local msg = "Repeating search: " .. M.last_search.attribute .. "=" .. M.last_search.value
  if M.last_search.text and M.last_search.text ~= "" then
    msg = msg .. " (text: " .. M.last_search.text .. ")"
  end
  vim.notify(msg, vim.log.levels.INFO)

  -- Perform the search
  M.search_notes(search_opts)
end

--- Quick search by tag
function M.search_by_tag()
  local tags = M.get_tags()
  if #tags == 0 then
    vim.notify("No tags found in database", vim.log.levels.WARN)
    return
  end

  Snacks.picker.select(tags, {
    prompt = "Select Tag",
  }, function(tag)
    if tag then
      M.search_notes({ tags = tag })
    end
  end)
end

--- Build the base note_search command and args
local function build_note_search_cmd()
  local cmd = M.config.note_search_cmd
  local args = {}
  if M.config.database_path then
    table.insert(args, "-d")
    table.insert(args, M.config.database_path)
  end
  return cmd, args
end

--- Parse a note_search output line and extract the filename
local function parse_note_line(line)
  -- Try todo format: "/path/file.md":LINENUM text
  local filename, line_num = line:match('^"([^"]+)":(%d+)')
  if filename then
    return filename, tonumber(line_num)
  end

  -- Try note format: /path/file.md [N todos, M links]
  filename = line:match("^(.+)%s+%[%d+%s+todos")
  if not filename then
    filename = line:match("^(.+)%s+%[")
  end
  if filename then
    return filename, 1
  end

  -- Fallback
  return line, 1
end

--- Search with live input using Snacks proc finder
function M.live_search()
  local base_cmd, base_args = build_note_search_cmd()

  Snacks.picker({
    title = "Note Search",
    live = true,
    supports_live = true,
    finder = function(opts, ctx)
      -- Build args: notes --absolute-path --list [--text <search>]
      local args = vim.list_extend({}, base_args)
      vim.list_extend(args, { "notes", "--absolute-path", "--list" })

      local search = ctx.filter.search
      if search and search ~= "" then
        vim.list_extend(args, { "--text", search })
      end

      return require("snacks.picker.source.proc").proc({
        cmd = base_cmd,
        args = args,
        transform = function(item)
          local filename, line_num = parse_note_line(item.text)
          item.file = filename
          item.text = filename
          item.pos = { line_num, 0 }
        end,
      }, ctx)
    end,
    format = "file",
    preview = "file",
    confirm = function(picker, item)
      picker:close()
      if item and item.file and item.file ~= "" then
        vim.cmd("edit " .. vim.fn.fnameescape(item.file))
        if item.pos then
          vim.api.nvim_win_set_cursor(0, { item.pos[1], item.pos[2] })
        end
      end
    end,
  })
end

--- Search todos with filters
function M.search_todos(opts)
  opts = opts or {}

  local args = "todos"

  if opts.priority then
    args = args .. " --priority " .. vim.fn.shellescape(opts.priority)
  end

  if opts.due_date then
    args = args .. " --due-date " .. vim.fn.shellescape(opts.due_date)
  end

  if opts.open then
    args = args .. " --open"
  elseif opts.closed then
    args = args .. " --closed"
  end

  if opts.tags then
    args = args .. " --tags " .. vim.fn.shellescape(opts.tags)
  end

  if opts.text then
    args = args .. " --text " .. vim.fn.shellescape(opts.text)
  end

  if opts.attributes then
    args = args .. " --attributes " .. vim.fn.shellescape(opts.attributes)
  end

  -- Always use absolute paths for better editor integration
  args = args .. " --absolute-path"

  local results = execute_note_search(args)
  if not results or #results == 0 then
    vim.notify("No todos found", vim.log.levels.INFO)
    return
  end

  Snacks.picker.pick({
    title = "Todo Search",
    items = vim.tbl_map(function(line)
      -- Parse line format for todos: ""/path/file.md":LINENUM text"
      -- Parse line format for notes: "/path/file.md [X todos, Y links]"
      local filename, line_num, text

      -- Try todo format first (quoted filename with line number)
      filename, line_num, text = line:match('^"([^"]+)":(%d+)%s+(.*)$')

      if not filename then
        -- Try note format (filename followed by bracket info)
        -- Pattern: match everything up to " [N todos, M links]"
        filename = line:match("^(.+)%s+%[%d+%s+todos")
        if not filename then
          -- Alternative pattern for bracket format
          filename = line:match("^(.+)%s+%[")
        end
        if filename then
          line_num = 1
          text = filename
        else
          -- Fallback: use whole line as filename
          filename = line
          line_num = 1
          text = line
        end
      end

      return {
        text = text or filename,
        file = filename,
        pos = { tonumber(line_num) or 1, 0 },
      }
    end, results),
    format = "file",
    preview = "file",
    confirm = function(picker, item)
      picker:close()
      if item then
        vim.cmd("edit " .. vim.fn.fnameescape(item.file))
        if item.pos then
          vim.api.nvim_win_set_cursor(0, { item.pos[1], item.pos[2] })
        end
      end
    end,
  })
end

--- Command completion helpers
function M.complete_tags()
  return M.get_tags()
end

function M.complete_links()
  return M.get_links()
end

function M.complete_attributes()
  return M.get_attribute_names()
end

return M
