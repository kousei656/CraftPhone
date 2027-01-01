-- BASE: your item storage, power and the village shop
local phone = ...

local info, problem
local function ask(msg, seconds)
  local answer, err = phone.askComputer("base", msg, seconds or 6)
  if not answer then return nil, err end
  if answer.err then return nil, answer.err end
  return answer
end
local function short(n) -- 12345 to 12.3k
  if n >= 1000000 then return ("%.1fM"):format(n / 1000000) end
  if n >= 10000 then return ("%.1fk"):format(n / 1000) end
  return tostring(n)
end
local function line(text, colour, action, right, rightColour)
  local row = { { 2, (text .. (" "):rep(phone.width)):sub(1, phone.width - 1), colour, action } }
  if right then row[2] = { phone.width - #right, right, rightColour or colours.lightGrey, action } end
  return row
end

local WARN = { 0, 16, 64, 256, 1000, 10000 }
local function openItem(item)
  local wanted = 1
  phone.open({
    title = item.label:sub(1, 15),
    lines = function()
      local lines = {}
      for _, part in ipairs(phone.wrap(item.label, phone.width - 2)) do lines[#lines + 1] = { { 2, part, colours.yellow } } end
      lines[#lines + 1] = { { 2, item.count .. " in storage" } }
      lines[#lines + 1] = {}
      lines[#lines + 1] = { { 2, "Amount", colours.lightGrey }, { 9, " - ", colours.white, function() wanted = math.max(1, math.floor(wanted / 2)) end, colours.grey },
        { 13, tostring(wanted) }, { 19, " + ", colours.white, function() wanted = math.min(2048, wanted * 2) end, colours.grey } }
      lines[#lines + 1] = {}
      lines[#lines + 1] = line("Send to me", colours.lime, function()
        local ok, err = ask({ send = item.name, count = wanted }, 20)
        if not ok then return phone.notify(err) end
        if ok.sent then
          item.count = math.max(0, item.count - ok.sent)
          phone.notify(ok.note and ok.sent .. " sent. " .. ok.note or ok.sent .. " sent!")
        else
          phone.notify("Crafting, then sending")
        end
      end)
      if item.craft then
        lines[#lines + 1] = {}
        lines[#lines + 1] = line("Craft into storage", colours.cyan, function()
          local ok, err = ask({ craft = item.name, count = wanted }, 10)
          phone.notify(ok and "Crafting " .. wanted or err)
        end)
      else
        lines[#lines + 1] = { { 2, "No recipe in your system", colours.grey } }
      end
      lines[#lines + 1] = {}
      lines[#lines + 1] = line("Warn me below", colours.white, function()
        local nextOne = 1
        for i, n in ipairs(WARN) do if n == (item.warn or 0) then nextOne = i % #WARN + 1 end end
        local ok, err = ask({ warn = item.name, below = WARN[nextOne] })
        if ok then item.warn = WARN[nextOne] > 0 and WARN[nextOne] or nil else phone.notify(err) end
      end, item.warn and tostring(item.warn) or "off", colours.yellow)
      return lines
    end,
  })
end

local function openStorage()
  local wanted, result, err
  phone.open({
    title = "Storage",
    poll = function()
      if not wanted then return end
      local text = wanted
      local answer, trouble = ask({ search = text }, 10)
      if wanted == text then
        wanted, result, err = nil, answer and answer.items, trouble
      end
    end,
    lines = function()
      if wanted then return { { { 2, "Searching...", colours.grey } } } end
      if err then return { { { 2, err, colours.red } } } end
      if not result then return { { { 2, "Type an item, like iron" } } } end
      if #result == 0 then return { { { 2, "Nothing found", colours.grey } } } end
      local lines = {}
      for _, item in ipairs(result) do
        lines[#lines + 1] = line(item.label:sub(1, 16), item.count > 0 and colours.white or colours.grey,
          function() openItem(item) end, (item.craft and "+ " or "") .. short(item.count), item.craft and colours.lime or nil)
      end
      lines[#lines + 1] = {}
      lines[#lines + 1] = { { 2, "+ means you can craft it", colours.grey } }
      return lines
    end,
    input = { text = "", hint = "Search items", max = 40, submit = function(text)
      wanted, err = text, nil
      return true
    end },
  })
end

local function openShop()
  local list, err
  local function refresh()
    local answer, trouble = ask({ shop = true })
    list, err = answer and answer.items, trouble
  end
  local function openOrder(item)
    local count = math.min(16, item.count)
    phone.open({
      title = item.label:sub(1, 15),
      lines = function()
        return {
          { { 2, item.count .. " in the shop", colours.lightGrey } }, {},
          { { 2, "Amount", colours.lightGrey }, { 9, " - ", colours.white, function() count = math.max(1, count - (count > 8 and 8 or 1)) end, colours.grey },
            { 13, tostring(count) }, { 19, " + ", colours.white, function() count = math.min(64, item.count, count + (count >= 8 and 8 or 1)) end, colours.grey } }, {},
          line("Order", colours.lime, function()
            local x, y, z = gps.locate(2)
            if not x then return phone.notify("No GPS here") end
            local ok, trouble = ask({ order = item.name, count = count, where = { x = x, y = y, z = z } }, 8)
            phone.notify(ok and "A turtle is on the way!" or trouble)
            if ok then phone.back() refresh() end
          end), {},
          { { 2, "Stay where you are until", colours.grey } }, { { 2, "the turtle arrives.", colours.grey } },
        }
      end,
    })
  end
  phone.open({
    title = "Village Shop", colour = colours.green, poll = refresh,
    lines = function()
      if err then return { { { 2, err, colours.red } } } end
      if not list then return { { { 2, "Loading...", colours.grey } } } end
      if #list == 0 then return { { { 2, "Sold out", colours.grey } } } end
      local lines = {}
      for _, item in ipairs(list) do lines[#lines + 1] = line(item.label:sub(1, 18), colours.white, function() openOrder(item) end, short(item.count)) end
      return lines
    end,
  })
end

phone.open({
  title = "Base",
  poll = function()
    local answer, err = ask({ home = true })
    if answer then info, problem = answer, nil else problem = err end
  end,
  lines = function()
    if problem and not info then return { { { 2, problem, colours.red } } } end
    if not info then return { { { 2, "Connecting...", colours.grey } } } end
    local lines = { line("Village shop", colours.lime, openShop, info.shop and "open" or "closed"), {} }
    if not info.owner then
      lines[3] = { { 2, "The rest is for owners", colours.grey } }
      return lines
    end
    lines[3] = line("Item storage", colours.white, openStorage, info.storage and ">" or "not found")
    lines[4] = {}
    lines[5] = { { 2, "Power", colours.yellow } }
    for _, p in ipairs(info.power or {}) do
      local colour = p.percent < 15 and colours.red or p.percent < 40 and colours.orange or colours.lime
      lines[#lines + 1] = { { 2, p.name:sub(1, 18) }, { phone.width - #tostring(p.percent) - 1, p.percent .. "%", colour } }
    end
    if #(info.power or {}) == 0 then lines[#lines + 1] = { { 2, "No batteries connected", colours.grey } } end
    return lines
  end,
})
