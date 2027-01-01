-- CRAFTPHONE: the phone itself
-- Change this file on GitHub and every phone offers the update.
-- Keep the very last line of this file: phones use it to check that
-- the whole file arrived.

-- SETTINGS ---------------------------------------------------
local PROTOCOL = "mydc"   -- must be the same on every computer
local HOSTNAME = "main"
local PHONE_NAME = "CraftPhone"
---------------------------------------------------------------

local SEEN_FILE = "/.phone_seen"
local NOTES_DIR = "/notes"
local SYSTEM = "/phone_os"
local MAIN_FILE, OLD_FILE = SYSTEM .. "/main.lua", SYSTEM .. "/old.lua"
local NEW_FLAG, BAD_FILE = SYSTEM .. "/new", SYSTEM .. "/bad.lua"
local RESTART_FLAG = SYSTEM .. "/restart"
local APP_DIR, APP_LIST = SYSTEM .. "/apps", SYSTEM .. "/apps.txt"
local DATA_DIR = SYSTEM .. "/data"

peripheral.find("modem", rednet.open)
if not rednet.isOpen() then error("This phone needs a modem", 0) end
for _, dir in ipairs({ NOTES_DIR, SYSTEM, APP_DIR, DATA_DIR }) do
  if not fs.exists(dir) then fs.makeDir(dir) end
end

local screen = term.current()
local W, H = term.getSize()
local win = window.create(screen, 1, 1, W, H)

local server, online, myName = nil, false, nil
local toast, toastUntil = nil, 0
local stack = {}      -- open apps, the last one is on screen
local buttons = {}    -- what can be tapped right now
local running = true

local function notify(text)
  toast, toastUntil = text, os.clock() + 3
end

-- Network ------------------------------------------------------
local function request(msg)
  if not server then return { ok = false, err = "No connection" } end
  local target = server
  msg.rid = math.random(1, 1000000000)
  rednet.send(target, msg, PROTOCOL)
  local deadline = os.clock() + 3
  while true do
    local left = deadline - os.clock()
    if left <= 0 then
      online, server = false, nil
      return { ok = false, err = "No connection" }
    end
    local id, reply = rednet.receive(PROTOCOL, left)
    if id == target and type(reply) == "table" and reply.rid == msg.rid then
      online = true
      return reply
    end
  end
end

-- Do something on the server and show the problem if it fails
local function try(msg)
  local reply = request(msg)
  if not reply.ok then notify(reply.err) end
  return reply.ok, reply
end

-- Files --------------------------------------------------------
local function readFile(path)
  if not fs.exists(path) then return nil end
  local f = fs.open(path, "rb")
  local data = f.readAll() or ""
  f.close()
  return data
end

local function writeFile(path, data)
  local f, err = fs.open(path, "wb")
  if not f then return notify(tostring(err)) end
  f.write(data)
  f.close()
  return true
end

-- Photos: rows of { text, front, back }; the text is moved by 80 so that it
-- can be stored as normal letters
local pictures, wantPictures = {}, {}
local function putPicture(x, y, r)
  win.setCursorPos(x, y)
  win.blit(r[1]:gsub(".", function(c) return string.char(c:byte() + 80) end), r[2], r[3])
end

-- A photo brings its own 16 colours. nil = back to normal
local currentPalette = nil
local function usePalette(pal)
  if pal == currentPalette then return end
  currentPalette = pal
  for i = 0, 15 do
    local c = 2 ^ i
    if pal then win.setPaletteColour(c, pal[i + 1]) else win.setPaletteColour(c, term.nativePaletteColour(c)) end
  end
end

-- Drawing ------------------------------------------------------
local function put(x, y, text, fg, bg)
  win.setCursorPos(x, y)
  win.setTextColour(fg or colours.white)
  win.setBackgroundColour(bg or colours.black)
  win.write(text)
end

local function button(x1, y1, x2, y2, action)
  buttons[#buttons + 1] = { x1, y1, x2, y2, action }
end

local function wrap(text, width)
  local lines, line = {}, ""
  for found in text:gmatch("%S+") do
    local word = found
    while #word > width do
      if line ~= "" then lines[#lines + 1] = line line = "" end
      lines[#lines + 1] = word:sub(1, width)
      word = word:sub(width + 1)
    end
    if line == "" then line = word
    elseif #line + 1 + #word <= width then line = line .. " " .. word
    else lines[#lines + 1] = line line = word end
  end
  if line ~= "" or #lines == 0 then lines[#lines + 1] = line end
  return lines
end

local function ago(now, at)
  local minutes = math.max(0, math.floor((now - at) / 60000))
  if minutes < 1 then return "now" end
  if minutes < 60 then return minutes .. "m" end
  if minutes < 1440 then return math.floor(minutes / 60) .. "h" end
  return math.floor(minutes / 1440) .. "d"
end

-- Apps ---------------------------------------------------------
-- app.lines() gives rows made of pieces: { x, text, colour, tapAction, background }
-- app.input   = text box at the bottom, app.footer = button at the bottom
local function open(app)
  app.scroll = 0
  stack[#stack + 1] = app
end

local function back()
  if #stack > 1 then stack[#stack] = nil end
end

local function drawApp(app)
  usePalette(app.palette)
  win.setBackgroundColour(app.palette and colours.white or colours.black) -- white = darkest in a photo
  win.clear()
  buttons = {}
  if app.full then -- the app draws the whole screen
    app.draw(app)
    if toast and os.clock() < toastUntil then
      put(1, 1, (" " .. toast .. (" "):rep(W)):sub(1, W), app.palette and colours.white or colours.black,
        app.palette and colours.black or colours.yellow)
    end
    return
  end
  local bar = app.colour or colours.blue
  put(1, 1, (" "):rep(W), nil, bar)
  if #stack > 1 then
    put(1, 1, " < ", colours.white, bar)
    button(1, 1, 4, 1, back)
  end
  put(#stack > 1 and 4 or 2, 1, app.title, colours.white, bar)
  put(W - 5, 1, os.date("%H:%M"), colours.white, bar)
  put(W, 1, online and " " or "!", colours.white, online and bar or colours.red)

  if app.draw then app.draw(app) end

  local top, bottom = 3, H
  if app.input then
    bottom = H - 2
    local input = app.input
    put(1, H - 1, ("\140"):rep(W), colours.grey)
    local shown = input.text:sub(-(W - 3))
    if input.text == "" then
      put(1, H, "> ", colours.yellow)
      put(3, H, input.hint, colours.grey)
    else
      put(1, H, "> " .. shown, colours.white)
    end
  elseif app.footer then
    bottom = H - 2
    local label = app.footer[1]
    put(1, H, (" "):rep(W), nil, bar)
    put(math.floor((W - #label) / 2) + 1, H, label, colours.white, bar)
    button(1, H, W, H, app.footer[2])
  end

  if app.lines then
    local lines = app.lines()
    local space = bottom - top + 1
    local most = math.max(0, #lines - space)
    app.most, app.page = most, space
    if app.stick then app.scroll = most end
    app.scroll = math.max(0, math.min(most, app.scroll))
    for y = top, bottom do
      for _, piece in ipairs(lines[y - top + 1 + app.scroll] or {}) do
        local x, text = piece[1], tostring(piece[2])
        text = text:sub(1, W - x + 1)
        if piece.picture then putPicture(x, y, piece.picture)
        else put(x, y, text, piece[3], piece[5]) end
        if piece[4] then button(x, y, x + #text - 1, y, piece[4]) end
      end
    end
    if app.scroll < most then put(W, bottom, "\25", colours.grey) end
    if app.scroll > 0 then put(W, top, "\24", colours.grey) end
  end

  if toast and os.clock() < toastUntil then
    put(1, 2, (" " .. toast .. (" "):rep(W)):sub(1, W), colours.black, colours.yellow)
  end
end

local function draw()
  win.setVisible(false)
  local app = stack[#stack]
  drawApp(app)
  win.setCursorBlink(false)
  if app.input then
    win.setTextColour(colours.white)
    win.setCursorPos(3 + math.min(#app.input.text, W - 3), H)
    win.setCursorBlink(true)
  end
  win.setVisible(true)
end

-- A tappable row that fills the width
local function row(text, colour, action, right, rightColour)
  local pieces = { { 2, (text .. (" "):rep(W)):sub(1, W - 1), colour, action } }
  if right then pieces[2] = { W - #right, right, rightColour or colours.lightGrey, action } end
  return pieces
end

-- First tap asks, second tap does it
local function confirmed(app, key, question)
  if app.confirm == key and os.clock() < (app.confirmUntil or 0) then
    app.confirm = nil
    return true
  end
  app.confirm, app.confirmUntil = key, os.clock() + 4
  notify(question)
  return false
end

-- Choosing a name ------------------------------------------------
local function withName(action)
  if myName then return action() end
  local ok, reply = try({ cmd = "me" })
  if not ok then return end
  if reply.name then
    myName = reply.name
    return action()
  end
  open({
    title = "Welcome",
    colour = colours.purple,
    lines = function()
      local lines = {}
      for _, text in ipairs(wrap("Choose the name your friends will see. You can't change it later.", W - 2)) do
        lines[#lines + 1] = { { 2, text } }
      end
      lines[#lines + 1] = {}
      lines[#lines + 1] = { { 2, "3-12 letters, numbers, _", colours.lightGrey } }
      return lines
    end,
    input = { text = "", hint = "Your name", max = 12, submit = function(text)
      local done, answer = try({ cmd = "register", name = text })
      if done then
        myName = answer.name
        back()
        action()
        return true
      end
    end },
  })
end

-- Messages -------------------------------------------------------
local inbox, inboxLast = {}, 0
local seen = textutils.unserialize(readFile(SEEN_FILE) or "{}") or {}

local function markSeen(name)
  local newest = seen[name] or 0
  for _, m in ipairs(inbox) do
    if m.from == name then newest = math.max(newest, m.id) end
  end
  if newest ~= seen[name] and newest > 0 then
    seen[name] = newest
    writeFile(SEEN_FILE, textutils.serialize(seen))
  end
end

local function unread(name)
  local count = 0
  for _, m in ipairs(inbox) do
    if m.from ~= myName and (not name or m.from == name) and m.id > (seen[m.from] or 0) then
      count = count + 1
    end
  end
  return count
end

local firstCheck = true
local function checkInbox()
  if not myName then return end
  local reply = request({ cmd = "inbox", since = inboxLast })
  if not reply.ok then return end
  for _, m in ipairs(reply.messages) do
    inbox[#inbox + 1] = m
    if m.from ~= myName then
      if stack[#stack].chatWith == m.from then markSeen(m.from)
      elseif not firstCheck then notify("Message from " .. m.from) end
    end
  end
  while #inbox > 200 do table.remove(inbox, 1) end
  inboxLast, firstCheck = reply.last, false
end

local function chatLines(messages)
  local lines = {}
  for _, m in ipairs(messages) do
    local mine = m.from == myName
    lines[#lines + 1] = {
      { 1, m.from, mine and colours.lime or colours.cyan },
      { #m.from + 2, m.time, colours.grey },
    }
    for _, text in ipairs(wrap(m.text, W - 2)) do lines[#lines + 1] = { { 2, text } } end
  end
  if #lines == 0 then lines[1] = { { 2, "No messages yet", colours.grey } } end
  return lines
end

local function openPrivate(name)
  markSeen(name)
  open({
    title = name, chatWith = name, stick = true, colour = colours.green,
    lines = function()
      local list = {}
      for _, m in ipairs(inbox) do
        if m.from == name or m.to == name then list[#list + 1] = m end
      end
      return chatLines(list)
    end,
    poll = checkInbox,
    input = { text = "", hint = "Message", max = 200, submit = function(text)
      return (try({ cmd = "private", to = name, text = text }))
    end },
  })
end

local function openEveryone()
  local messages, since = {}, 0
  open({
    title = "Everyone", stick = true, colour = colours.green,
    lines = function() return chatLines(messages) end,
    poll = function()
      local reply = request({ cmd = "read", since = since })
      if not reply.ok then return end
      for _, m in ipairs(reply.messages) do messages[#messages + 1] = m end
      while #messages > 50 do table.remove(messages, 1) end
      since = reply.last
    end,
    input = { text = "", hint = "Message", max = 200, submit = function(text)
      return (try({ cmd = "say", from = myName, text = text }))
    end },
  })
end

local function openMessages()
  local people = {}
  open({
    title = "Messages", colour = colours.green,
    poll = function()
      local reply = request({ cmd = "users" })
      if reply.ok then people = reply.users end
      checkInbox()
    end,
    lines = function()
      local lines = { row("# Everyone", colours.yellow, openEveryone), {} }
      for _, name in ipairs(people) do
        local new = unread(name)
        lines[#lines + 1] = row(name, colours.white, function() openPrivate(name) end,
          new > 0 and (new .. " new") or nil, colours.lime)
        lines[#lines + 1] = {}
      end
      if #people == 0 then lines[3] = { { 2, "Nobody else has joined", colours.grey } } end
      return lines
    end,
  })
end

-- Crafted --------------------------------------------------------
local function openPicture(post)
  local pic = pictures[post.id]
  if not pic then return end
  open({
    title = "Photo", full = true, palette = pic.pal,
    draw = function()
      local top = math.floor((H - 2 - #pic.rows) / 2) + 1
      for y, r in ipairs(pic.rows) do putPicture(math.floor((W - #r[1]) / 2) + 1, top + y - 1, r) end
      -- In a photo, white is the darkest and black the brightest colour
      put(1, H, " < Back", colours.black, colours.white)
      put(W - #post.from, H, post.from, colours.black, colours.white)
      button(1, 1, W, H, back)
    end,
  })
end

local function fetchPictures()
  for _ = 1, 2 do
    local id = table.remove(wantPictures, 1)
    if not id then return end
    if not pictures[id] then
      local reply = request({ cmd = "picture", post = id })
      if reply.ok and type(reply.pic) == "table" then pictures[id] = reply.pic end
    end
  end
  wantPictures = {}
end

local function postLines(lines, post, now, onLike, onComments)
  lines[#lines + 1] = {
    { 2, post.from, post.from == myName and colours.lime or colours.orange },
    { #post.from + 3, ago(now, post.at), colours.grey },
  }
  if post.pic then
    local pic = pictures[post.id]
    if pic then
      for _, r in ipairs(pic.thumb) do
        lines[#lines + 1] = { { 2, r[1], nil, function() openPicture(post) end, picture = r } }
      end
    else
      lines[#lines + 1] = { { 2, "Loading photo...", colours.grey } }
      wantPictures[#wantPictures + 1] = post.id
    end
  end
  if post.text ~= "" then
    for _, text in ipairs(wrap(post.text, W - 2)) do
      lines[#lines + 1] = { { 2, text, colours.white, onComments } }
    end
  end
  local likes = "\3 " .. post.likes .. " "
  lines[#lines + 1] = {
    { 2, likes, post.liked and colours.red or colours.lightGrey, onLike },
    { #likes + 4, "Comments " .. post.commentCount, colours.lightGrey, onComments },
  }
end

local function openPost(postId)
  local post, now
  local function refresh()
    local reply = request({ cmd = "openPost", post = postId })
    fetchPictures()
    if reply.ok then post, now = reply.view, reply.now
    elseif reply.err == "Post was deleted" then post = nil notify(reply.err) end
  end
  local app
  app = {
    title = "Post", colour = colours.orange, poll = refresh,
    lines = function()
      if not post then return { { { 2, "Loading...", colours.grey } } } end
      local lines = {}
      postLines(lines, post, now, function()
        if try({ cmd = "like", post = postId }) then refresh() end
      end)
      if post.canDelete then
        lines[#lines + 1] = { { 2, "Delete post", colours.red, function()
          if confirmed(app, "delete", "Tap again to delete")
            and try({ cmd = "deletePost", post = postId }) then back() end
        end } }
      end
      lines[#lines + 1] = { { 1, ("\140"):rep(W), colours.grey } }
      for _, c in ipairs(post.comments) do
        lines[#lines + 1] = { { 2, c.from, c.from == myName and colours.lime or colours.orange } }
        for _, text in ipairs(wrap(c.text, W - 3)) do lines[#lines + 1] = { { 3, text } } end
      end
      if #post.comments == 0 then lines[#lines + 1] = { { 2, "No comments yet", colours.grey } } end
      return lines
    end,
    input = { text = "", hint = "Write a comment", max = 100, submit = function(text)
      if try({ cmd = "comment", post = postId, text = text }) then
        refresh()
        return true
      end
    end },
  }
  open(app)
  refresh()
end

local function openCrafted()
  local posts, rev, now = nil, nil, 0
  local function refresh()
    local reply = request({ cmd = "feed", rev = rev })
    if not reply.ok then return end
    fetchPictures()
    now = reply.now
    if not reply.same then posts, rev = reply.posts, reply.rev end
  end

  local function compose()
    local app
    app = {
      title = "New post", colour = colours.orange,
      lines = function()
        local lines = {}
        for _, text in ipairs(wrap(app.input.text, W - 2)) do lines[#lines + 1] = { { 2, text } } end
        lines[#lines + 1] = {}
        lines[#lines + 1] = { { 2, (200 - #app.input.text) .. " letters left", colours.grey } }
        lines[#lines + 1] = { { 2, " Post it ", colours.white, function()
          app.submit()
        end, colours.orange } }
        return lines
      end,
      input = { text = "", hint = "What's happening?", max = 200, submit = function(text)
        if try({ cmd = "post", text = text }) then
          back()
          refresh()
          return true
        end
      end },
    }
    app.submit = function() app.input.submit(app.input.text) end
    open(app)
  end

  open({
    title = "Crafted", colour = colours.orange, poll = refresh,
    footer = { "+ New post", compose },
    lines = function()
      if not posts then return { { { 2, "Loading...", colours.grey } } } end
      if #posts == 0 then return { { { 2, "Be the first to post!", colours.grey } } } end
      local lines = {}
      for _, post in ipairs(posts) do
        postLines(lines, post, now, function()
          if try({ cmd = "like", post = post.id }) then refresh() end
        end, function() openPost(post.id) end)
        lines[#lines + 1] = {}
      end
      return lines
    end,
  })
end

-- Notes (on this phone) --------------------------------------------
local function goodName(name)
  return #name <= 40 and name:match("^[%w_%-%.]+$") and not name:match("^%.+$")
end

local function edit(path)
  term.redirect(screen)
  shell.run("edit", path)
  term.redirect(screen)
end

local function openNote(name)
  local path = fs.combine(NOTES_DIR, name)
  local app
  app = {
    title = name:sub(1, W - 10), colour = colours.brown,
    lines = function()
      return {
        row("Open and edit", colours.white, function() edit(path) end), {},
        row("Save to server", colours.cyan, function()
          local data = readFile(path)
          if not data then return notify("Write something first") end
          local reply = request({ cmd = "put", name = name, data = data })
          if reply.exists then
            if not confirmed(app, "put", "Exists! Tap to replace") then return end
            reply = request({ cmd = "put", name = name, data = data, overwrite = true })
          end
          notify(reply.ok and "Saved to server" or reply.err)
        end), {},
        row("Delete", colours.red, function()
          if confirmed(app, "delete", "Tap again to delete") then
            if fs.exists(path) then fs.delete(path) end
            back()
          end
        end),
      }
    end,
  }
  open(app)
end

local function openNotes()
  open({
    title = "Notes", colour = colours.brown,
    lines = function()
      local lines = {}
      for _, name in ipairs(fs.list(NOTES_DIR)) do
        lines[#lines + 1] = row(name, colours.white, function() openNote(name) end)
        lines[#lines + 1] = {}
      end
      if #lines == 0 then lines[1] = { { 2, "No notes yet", colours.grey } } end
      return lines
    end,
    footer = { "+ New note", function()
      open({
        title = "New note", colour = colours.brown,
        lines = function() return { { { 2, "Name, like shopping.txt", colours.lightGrey } } } end,
        input = { text = "", hint = "Name", max = 40, submit = function(name)
          if not goodName(name) then return notify("Letters, numbers, . _ -") end
          back()
          edit(fs.combine(NOTES_DIR, name))
          return true
        end },
      })
    end },
  })
end

-- Files (on the server) ----------------------------------------------
local function openFiles()
  local files, free
  local function refresh()
    local reply = request({ cmd = "list" })
    if reply.ok then files, free = reply.files, reply.free end
  end

  local function openFile(file)
    local app
    app = {
      title = file.name:sub(1, W - 10), colour = colours.cyan,
      lines = function()
        return {
          { { 2, file.size .. " bytes", colours.lightGrey } }, {},
          row("Save to Notes", colours.white, function()
            if not goodName(file.name) then return notify("Bad file name") end
            local path = fs.combine(NOTES_DIR, file.name)
            if fs.exists(path) and not confirmed(app, "get", "Exists! Tap to replace") then return end
            local ok, reply = try({ cmd = "get", name = file.name })
            if ok and writeFile(path, reply.data) then notify("Saved, open Notes") end
          end), {},
          row("Delete from server", colours.red, function()
            if confirmed(app, "delete", "Tap again to delete")
              and try({ cmd = "delete", name = file.name }) then
              back()
              refresh()
            end
          end),
        }
      end,
    }
    open(app)
  end

  open({
    title = "Files", colour = colours.cyan, poll = refresh,
    lines = function()
      if not files then return { { { 2, "Loading...", colours.grey } } } end
      local lines = { { { 2, math.floor(free / 1000) .. " KB free", colours.lightGrey } }, {} }
      for _, file in ipairs(files) do
        lines[#lines + 1] = row(file.name, colours.white, function() openFile(file) end)
      end
      if #files == 0 then lines[3] = { { 2, "No files yet", colours.grey } } end
      return lines
    end,
  })
end

-- Job board -------------------------------------------------------------
local board, boardTime = nil, 0
local STATE_COLOUR = {
  ONLINE = colours.lime, OK = colours.lime, WORKING = colours.yellow,
  OFFLINE = colours.red, ALERT = colours.red,
}

local function openJobs()
  open({
    title = "Job Board", colour = colours.red,
    footer = { "Refuel turtles", function()
      rednet.broadcast({ order = "refuel" }, PROTOCOL .. "_village")
      notify("Turtles told to refuel")
    end },
    lines = function()
      if not board or os.clock() - boardTime > 15 then
        return { { { 2, "Job board not found", colours.grey } } }
      end
      local lines = {}
      for _, r in ipairs(board) do
        local state = tostring(r.state)
        lines[#lines + 1] = { { 2, r.name },
          { W - #state, state, STATE_COLOUR[state] or colours.lightGrey } }
        lines[#lines + 1] = { { 3, r.job, colours.lightGrey } }
      end
      return lines
    end,
  })
end

local function listenForBoard()
  while true do
    local _, list = rednet.receive(PROTOCOL .. "_board")
    if type(list) == "table" then
      board, boardTime = {}, os.clock()
      for i = 1, math.min(#list, 30) do
        if type(list[i]) == "table" then board[#board + 1] = list[i] end
      end
    end
  end
end

-- Internet and updates -------------------------------------------------------
local repo = (readFile(SYSTEM .. "/repo") or ""):gsub("%s", "")
local installed = textutils.unserialize(readFile(APP_LIST) or "{}") or {}
local phoneUpdate = nil   -- newer code for the phone
local appUpdates = {}     -- app id = newer code
local catalog, storeProblem = nil, nil

local function download(url, headers)
  if not http then return nil, "Internet is turned off" end
  local ok, response, err = pcall(http.get, url, headers, true)
  if not ok or not response then return nil, tostring(not ok and response or err) end
  local data = response.readAll() or ""
  response.close()
  return data
end

local function fromRepo(file)
  if repo == "" then return nil, "Not set up, run install again" end
  return download("https://raw.githubusercontent.com/" .. repo .. "/main/" .. file)
end

local function isCode(data)
  return data and #data > 0 and load(data, "=download", "t", {}) ~= nil
end

local function updateCount()
  local count = phoneUpdate and 1 or 0
  for _ in pairs(appUpdates) do count = count + 1 end
  return count
end

local function checkUpdates()
  local before = updateCount()
  local data = fromRepo("phone.lua")
  -- Only offer complete, working files, and not one that crashed before
  if data and data:find("END OF CRAFTPHONE%s*$") and isCode(data)
    and data ~= readFile(MAIN_FILE) and data ~= readFile(BAD_FILE) then
    phoneUpdate = data
  elseif data then
    phoneUpdate = nil
  end
  for id in pairs(installed) do
    local code = fromRepo("apps/" .. id .. ".lua")
    appUpdates[id] = isCode(code) and code ~= readFile(fs.combine(APP_DIR, id .. ".lua")) and code or nil
  end
  if updateCount() > before then notify("Update in App Store") end
end

local function installPhoneUpdate()
  local old = readFile(MAIN_FILE)
  if fs.getFreeSpace("/") < #phoneUpdate + #(old or "") + 5000 then return notify("Phone storage is full") end
  if old then writeFile(OLD_FILE, old) end
  if writeFile(MAIN_FILE, phoneUpdate) then
    writeFile(NEW_FLAG, "1")
    writeFile(RESTART_FLAG, "1")
    running = false
  end
end

-- Apps from the store ----------------------------------------------------------
local function appCrashed(err)
  while #stack > 1 and stack[#stack].fromStore do stack[#stack] = nil end
  notify("App crashed: " .. tostring(err))
end

-- Run something; if it belongs to a store app, a crash only closes that app
local function guarded(app, action, ...)
  if not (app and app.fromStore) then return action(...) end
  local ok, result = pcall(action, ...)
  if ok then return result end
  if result == "Terminated" then error(result, 0) end
  appCrashed(result)
end

local function launch(id)
  local code = readFile(fs.combine(APP_DIR, id .. ".lua"))
  if not code then return notify("App is missing") end
  local dataFile = fs.combine(DATA_DIR, id)
  local phone = {
    width = W, height = H,
    open = function(app)
      app.fromStore = true
      app.title = app.title or installed[id].name
      app.colour = app.colour or colours[installed[id].colour] or colours.blue
      open(app)
    end,
    back = back, notify = notify, put = put, button = button, wrap = wrap,
    request = request, download = download, withName = withName,
    picture = putPicture, blackout = usePalette,
    -- After the modem was swapped for something else
    reconnect = function() peripheral.find("modem", rednet.open) return rednet.isOpen() end,
    askComputer = function(which, msg, seconds)
      local channel = PROTOCOL .. "_" .. which
      local brain = rednet.lookup(channel, which)
      if not brain then return nil, which:sub(1, 1):upper() .. which:sub(2) .. " computer not found" end
      msg.rid = math.random(1, 1000000000)
      rednet.send(brain, msg, channel)
      local deadline = os.clock() + seconds
      while os.clock() < deadline do
        local id, answer = rednet.receive(channel, deadline - os.clock())
        if id == brain and type(answer) == "table" and answer.rid == msg.rid then return answer end
      end
      return nil, which:sub(1, 1):upper() .. which:sub(2) .. " computer did not answer"
    end,
    myName = function() return myName end,
    getJSON = function(url)
      local data, err = download(url)
      if not data then return nil, err end
      return textutils.unserialiseJSON(data)
    end,
    encode = textutils.urlEncode,
    save = function(value) return writeFile(dataFile, textutils.serialize(value)) end,
    load = function() return textutils.unserialize(readFile(dataFile) or "") end,
  }
  phone.askBrain = function(msg, seconds) return phone.askComputer("brain", msg, seconds) end
  local app, err = load(code, "=" .. id, "t", _ENV or getfenv())
  if not app then return notify("App is broken: " .. tostring(err)) end
  local ok, problem = pcall(app, phone)
  if not ok then
    if problem == "Terminated" then error(problem, 0) end
    appCrashed(problem)
  end
end

local function saveInstalled() writeFile(APP_LIST, textutils.serialize(installed)) end

local function installApp(entry, code)
  if not code then
    local err
    code, err = fromRepo("apps/" .. entry.id .. ".lua")
    if not code then return notify("Failed: " .. tostring(err)) end
  end
  if not isCode(code) then return notify("This app is broken") end
  if fs.getFreeSpace("/") < #code + 5000 then return notify("Phone storage is full") end
  if writeFile(fs.combine(APP_DIR, entry.id .. ".lua"), code) then
    installed[entry.id] = { name = entry.name, icon = entry.icon, colour = entry.colour }
    appUpdates[entry.id] = nil
    saveInstalled()
    notify(entry.name .. " installed")
  end
end

local function removeApp(id)
  for _, path in ipairs({ fs.combine(APP_DIR, id .. ".lua"), fs.combine(DATA_DIR, id) }) do
    if fs.exists(path) then fs.delete(path) end
  end
  installed[id], appUpdates[id] = nil, nil
  saveInstalled()
end

local function loadCatalog()
  local data, err = fromRepo("apps.json")
  if not data then storeProblem = err return end
  local ok, list = pcall(textutils.unserialiseJSON, data)
  if not ok or type(list) ~= "table" then storeProblem = "apps.json has a mistake in it" return end
  storeProblem, catalog = nil, {}
  for _, entry in ipairs(list) do
    if type(entry) == "table" and type(entry.id) == "string" and entry.id:match("^[%w_%-]+$") then
      catalog[#catalog + 1] = {
        id = entry.id, name = tostring(entry.name or entry.id):sub(1, 10),
        about = tostring(entry.about or ""), icon = tostring(entry.icon or entry.id:sub(1, 1):upper()):sub(1, 3),
        colour = colours[entry.colour] and entry.colour or "blue",
      }
    end
  end
end

local function openStoreApp(entry)
  local app
  app = {
    title = entry.name, colour = colours[entry.colour],
    lines = function()
      local lines = {}
      for _, text in ipairs(wrap(entry.about, W - 2)) do lines[#lines + 1] = { { 2, text } } end
      lines[#lines + 1] = {}
      if not installed[entry.id] then
        lines[#lines + 1] = row("Install", colours.lime, function() installApp(entry) end)
        return lines
      end
      lines[#lines + 1] = row("Open", colours.white, function() launch(entry.id) end)
      lines[#lines + 1] = {}
      if appUpdates[entry.id] then
        lines[#lines + 1] = row("Update", colours.lime, function() installApp(entry, appUpdates[entry.id]) end)
        lines[#lines + 1] = {}
      end
      lines[#lines + 1] = row("Remove", colours.red, function()
        if confirmed(app, "remove", "Tap again to remove") then removeApp(entry.id) end
      end)
      return lines
    end,
  }
  open(app)
end

local function openStore()
  local checked = false
  open({
    title = "App Store", colour = colours.lightBlue,
    poll = function()
      if checked then return end
      checked = true
      loadCatalog()
      checkUpdates()
    end,
    footer = { "Check again", function() checked = false notify("Checking...") end },
    lines = function()
      local lines = {}
      if phoneUpdate then
        lines[1] = row("Phone update ready!", colours.yellow, installPhoneUpdate)
        lines[2] = row("Tap to install, restarts", colours.lightGrey, installPhoneUpdate)
        lines[3] = {}
      end
      if storeProblem then
        for _, text in ipairs(wrap("Store problem: " .. storeProblem, W - 2)) do
          lines[#lines + 1] = { { 2, text, colours.red } }
        end
      elseif not catalog then
        lines[#lines + 1] = { { 2, "Loading...", colours.grey } }
      end
      for _, entry in ipairs(catalog or {}) do
        local state = appUpdates[entry.id] and "UPDATE" or installed[entry.id] and "installed" or "GET"
        lines[#lines + 1] = row(entry.name, colours.white, function() openStoreApp(entry) end, state,
          state == "installed" and colours.grey or colours.lime)
        lines[#lines + 1] = { { 2, entry.about, colours.lightGrey, function() openStoreApp(entry) end } }
        lines[#lines + 1] = {}
      end
      return lines
    end,
  })
end

-- Home screen --------------------------------------------------------------
local function homeIcons()
  local icons = {
    { "Messages", "\7\7\7", colours.green, function() withName(openMessages) end, unread() },
    { "Crafted", " \3 ", colours.orange, function() withName(openCrafted) end },
    { "Notes", "\140\140\140", colours.brown, openNotes },
    { "Files", "[=]", colours.cyan, openFiles },
    { "Job Board", ">_ ", colours.red, openJobs },
    { "App Store", " + ", colours.lightBlue, openStore, updateCount() },
  }
  local ids = {}
  for id in pairs(installed) do ids[#ids + 1] = id end
  table.sort(ids)
  for _, id in ipairs(ids) do
    local app = installed[id]
    icons[#icons + 1] = { app.name, app.icon, colours[app.colour] or colours.blue, function() launch(id) end }
  end
  icons[#icons + 1] = { "Turn off", " x ", colours.grey, function() running = false end }
  return icons
end

local function drawHome(app)
  local size, gap = 10, W - 24
  local icons = homeIcons()
  local visible = math.floor((H - 2) / 6)
  app.mostRows = math.max(0, math.ceil(#icons / 2) - visible)
  app.scroll = math.max(0, math.min(app.mostRows, app.scroll))
  for i, icon in ipairs(icons) do
    local line = math.floor((i - 1) / 2) - app.scroll
    if line >= 0 and line < visible then
      local x = (i - 1) % 2 == 0 and 2 or 2 + size + gap + 1
      local y = 3 + line * 6
      for dy = 0, 3 do put(x, y + dy, (" "):rep(size), nil, icon[3]) end
      put(x + math.floor((size - #icon[2]) / 2), y + 1, icon[2], colours.white, icon[3])
      put(x + math.floor((size - #icon[1]) / 2), y + 4, icon[1], colours.white)
      if (icon[5] or 0) > 0 then
        put(x + size - 2, y, (" " .. icon[5]):sub(-2), colours.white, colours.red)
      end
      button(x, y, x + size - 1, y + 4, icon[4])
    end
  end
  if app.scroll < app.mostRows then put(W, H, "\25", colours.lightGrey) end
  if app.scroll > 0 then put(W, 3, "\24", colours.lightGrey) end
end

-- Main loops -----------------------------------------------------------------
local function screenLoop()
  open({ title = PHONE_NAME, draw = drawHome })
  while running do
    local shown = stack[#stack]
    guarded(shown, draw)
    if stack[#stack] ~= shown then draw() end -- it crashed and was closed
    local event, a, b, c = os.pullEvent()
    local app = stack[#stack]
    local input = app.input
    if app.event then guarded(app, app.event, event, a, b, c) end
    if event == "mouse_click" then
      for _, area in ipairs(buttons) do
        if b >= area[1] and b <= area[3] and c >= area[2] and c <= area[4] then
          guarded(app, area[5])
          break
        end
      end
    elseif event == "mouse_scroll" or (event == "key" and (a == keys.up or a == keys.down)) then
      if event == "key" then a = a == keys.up and -1 or 1 end
      if app.mostRows then
        app.scroll = app.scroll + a
      elseif app.lines then
        local stuck = app.stick
        app.scroll = math.max(0, math.min(app.most or 0, app.scroll + a * 2))
        -- Chats follow new messages only while you're at the bottom
        if stuck ~= nil then app.stick = app.scroll >= (app.most or 0) end
      end
    elseif input and (event == "char" or event == "paste") then
      input.text = (input.text .. a):sub(1, input.max)
    elseif input and event == "key" and a == keys.backspace then
      input.text = input.text:sub(1, -2)
    elseif input and event == "key" and a == keys.enter then
      if input.text ~= "" and guarded(app, input.submit, input.text) then
        input.text = ""
        if app.stick ~= nil then app.stick = true end
      end
    end
  end
end

local function networkLoop()
  local count = 0
  while true do
    -- Runs fine for half a minute: the update is good
    if count == 30 and fs.exists(NEW_FLAG) then fs.delete(NEW_FLAG) end
    if count % 1800 == 5 and repo ~= "" then checkUpdates() end
    local app = stack[#stack]
    if app and app.poll and (server or app.fromStore or app.title == "App Store") then
      guarded(app, app.poll)
    end
    if not server then server = rednet.lookup(PROTOCOL, HOSTNAME) end
    if server then
      if not myName then
        local reply = request({ cmd = "me" })
        if reply.ok then myName = reply.name end
      end
      if count % 3 == 0 and myName then checkInbox()
      elseif not (app and app.poll) and count % 5 == 0 then request({ cmd = "me" }) end
    end
    count = count + 1
    os.queueEvent("phone_update")
    sleep(1)
  end
end

local ok, err = pcall(parallel.waitForAny, screenLoop, networkLoop, listenForBoard)
term.redirect(screen)
win.setVisible(false)
term.setBackgroundColour(colours.black)
term.setTextColour(colours.white)
term.clear()
term.setCursorPos(1, 1)
if not ok and err ~= "Terminated" then error(err, 0) end
if not fs.exists(RESTART_FLAG) then print("Phone off. Type phone to turn it on.") end

-- END OF CRAFTPHONE
