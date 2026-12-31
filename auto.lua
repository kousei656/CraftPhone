-- AUTO: runs a program and keeps it up to date from your GitHub
-- Examples:  auto village guard      auto brain
-- It downloads the program if it's missing, updates it when the update
-- computer says so, and goes back to the old version if a new one crashes.

-- SETTINGS ---------------------------------------------------
local REPO = "kousei656/CraftPhone" -- your GitHub name and repository
local PROTOCOL = "mydc"            -- must be the same on every computer
---------------------------------------------------------------

local args = { ... }
local program = table.remove(args, 1)
if not program or not program:match("^[%w_%-]+$") then
  print("Usage: auto <program> [options]")
  print("Example: auto village guard")
  return
end

local FILE = "/" .. program .. ".lua"
local DIR = "/auto_data"
local OLD, BAD, NEW = DIR .. "/old.lua", DIR .. "/bad.lua", DIR .. "/new"
if not fs.exists(DIR) then fs.makeDir(DIR) end

local function readFile(path)
  if not fs.exists(path) then return nil end
  local f = fs.open(path, "rb")
  local data = f.readAll() or ""
  f.close()
  return data
end

local function writeFile(path, data)
  local f = fs.open(path, "wb")
  f.write(data)
  f.close()
end

-- Which GitHub repository?
if REPO:find("YOURNAME") then
  REPO = readFile(DIR .. "/repo")
  if not REPO then
    print("GitHub name and repository, like")
    print("steve/craftphone")
    write("> ")
    REPO = read():gsub("%s", "")
    if not REPO:match("^[%w_%-]+/[%w_%-%.]+$") then error("That is not a name/repository", 0) end
    writeFile(DIR .. "/repo", REPO)
  end
end

local function download()
  if not http then return nil, "internet is off" end
  local response, err = http.get("https://raw.githubusercontent.com/" .. REPO .. "/main/" .. program .. ".lua", nil, true)
  if not response then return nil, tostring(err) end
  local data = response.readAll() or ""
  response.close()
  if #data == 0 or not load(data, "=" .. program, "t", {}) then return nil, "the file on GitHub is broken" end
  return data
end

if not fs.exists(FILE) then
  print("Downloading " .. program .. "...")
  local data, err = download()
  if not data then error("Can't download " .. program .. ".lua: " .. err, 0) end
  writeFile(FILE, data)
end

-- Start by itself from now on
local command = "auto " .. table.concat({ program, table.unpack(args) }, " ")
local startup = readFile("/startup.lua")
if not startup or (#startup < 200 and not startup:find("auto ", 1, true)) then
  if startup then writeFile(DIR .. "/startup_before.lua", startup) end
  writeFile("/startup.lua", ("shell.run(%q)\n"):format(command))
  print("Starts by itself from now on")
elseif #startup >= 200 then
  print("startup.lua is a big program, so I left it alone")
end

peripheral.find("modem", rednet.open)
local CHANNEL = PROTOCOL .. "_update"

local function name() return os.getComputerLabel() or ("Computer " .. os.getComputerID()) end

local function waitForUpdate()
  if not rednet.isOpen() then while true do sleep(3600) end end
  while true do
    local id, msg = rednet.receive(CHANNEL)
    if type(msg) == "table" and (msg.what == nil or msg.what == program) then
      local function answer(text)
        rednet.send(id, { answer = text, name = name(), program = program }, CHANNEL)
      end
      if msg.ask == "who" then
        answer("ready")
      elseif msg.ask == "update" then
        sleep(math.random() * 3) -- not all at the same moment
        local data, err = download()
        if not data then answer("failed: " .. err)
        elseif data == readFile(FILE) then answer("already up to date")
        elseif data == readFile(BAD) then answer("skipped, this version crashed before")
        elseif fs.getFreeSpace("/") < #data + 5000 then answer("failed: disk is full")
        else
          writeFile(OLD, readFile(FILE) or "")
          writeFile(FILE, data)
          writeFile(NEW, "1")
          answer("updated, restarting")
          sleep(0.5)
          return
        end
      end
    end
  end
end

while true do
  local finished, ok = false, false
  parallel.waitForAny(
    function()
      ok = shell.run(program, table.unpack(args))
      finished = true
    end,
    waitForUpdate,
    function()
      sleep(40) -- still running after 40 seconds: the new version is good
      if fs.exists(NEW) then fs.delete(NEW) end
      while true do sleep(3600) end
    end
  )
  if not finished then
    os.reboot()
    sleep(5)
  elseif fs.exists(NEW) and fs.exists(OLD) then
    print("The new version has a problem. Going back...")
    writeFile(BAD, readFile(FILE) or "")
    writeFile(FILE, readFile(OLD))
    fs.delete(NEW)
    sleep(3)
    os.reboot()
    sleep(5)
  elseif ok then
    break -- it ended normally
  else
    print(program .. " crashed. Starting again in 15 seconds")
    sleep(15)
  end
end
