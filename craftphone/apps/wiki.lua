-- WIKI: search Wikipedia
local phone = ...

local wanted, title, text, problem
local loading = false

-- The phone can only show simple letters
local function plain(s)
  s = s:gsub("\226\128[\147\148]", "-"):gsub("\226\128[\152\153]", "'"):gsub("\226\128[\156\157]", '"')
  s = s:gsub("\195([\128-\191])", function(c) return string.char(c:byte() + 64) end)
  return (s:gsub("\194([\160-\191])", "%1"):gsub("[\196-\244][\128-\191]+", "?"))
end

phone.open({
  title = "Wiki",
  poll = function()
    if not wanted then return end
    local search = wanted
    wanted, loading, title, text, problem = nil, true, nil, nil, nil
    local data = phone.getJSON("https://en.wikipedia.org/w/api.php?action=query&format=json"
      .. "&generator=search&gsrlimit=1&prop=extracts&exintro=1&explaintext=1&gsrsearch=" .. phone.encode(search))
    loading = false
    if not data then problem = "Could not reach Wikipedia" return end
    for _, page in pairs(data.query and data.query.pages or {}) do
      title, text = plain(page.title), plain(page.extract or "")
    end
    if not title then problem = "Nothing found" end
  end,
  lines = function()
    if loading or wanted then return { { { 2, "Searching...", colours.grey } } } end
    if problem then return { { { 2, problem, colours.red } } } end
    if not title then return { { { 2, "What do you want to know?" } } } end
    local lines = {}
    for _, part in ipairs(phone.wrap(title, phone.width - 2)) do
      lines[#lines + 1] = { { 2, part, colours.yellow } }
    end
    lines[#lines + 1] = {}
    for _, part in ipairs(phone.wrap(text, phone.width - 2)) do lines[#lines + 1] = { { 2, part } } end
    lines[#lines + 1] = {}
    lines[#lines + 1] = { { 2, "From Wikipedia, CC BY-SA", colours.grey } }
    return lines
  end,
  input = { text = "", hint = "Search", max = 60, submit = function(search)
    wanted = search
    return true
  end },
})
