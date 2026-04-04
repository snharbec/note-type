local M = {}

local en_month_short = { "Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec" }
local en_month_full = { "January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December" }

local function os_date_en(fmt, time)
  time = time or os.time()
  local month_num = tonumber(os.date("%m", time))
  fmt = fmt:gsub("%%B", en_month_full[month_num]):gsub("%%b", en_month_short[month_num])
  return os.date(fmt, time)
end

function M.render(filepath, patterns)
  patterns = patterns or {}
  local content
  local f = io.open(filepath, "r")
  if f then
    content = f:read("*a")
    f:close()
  else
    return nil, "Template not found: " .. filepath
  end
  local date = os_date_en("%A, %B %d, %Y")
  local time = os.date("%H:%M:%S")
  local today = os_date_en("%Y-%m-%d")
  local month = os_date_en("%B")
  local year = os.date("%Y")
  content = content:gsub("{{date}}", date)
    :gsub("{{time}}", time)
    :gsub("{{today}}", today)
    :gsub("{{month}}", month)
    :gsub("{{year}}", year)
    :gsub("{{title}}", patterns.title or "")
    :gsub("{{name}}", patterns.name or "")
    :gsub("{{type}}", patterns.type or "")
    :gsub("{{ref}}", patterns.ref or "")
    :gsub("{{refname}}", patterns.refname or "")
  return content
end

return M
