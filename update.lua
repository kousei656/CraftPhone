-- UPDATE COMPUTER: tells your machines to get their new code from GitHub
-- Needs an ender modem. Run: update

-- SETTINGS ---------------------------------------------------
local PROTOCOL = "mydc"   -- must be the same on every computer
---------------------------------------------------------------

peripheral.find("modem", rednet.open)
if not rednet.isOpen() then error("No modem attached", 0) end
local CHANNEL = PROTOCOL .. "_update"

-- Ask and collect the answers for some seconds
local function send(ask, what, seconds)
  local found = {}
  rednet.broadcast({ ask = ask, what = what }, CHANNEL)
  local stop = os.clock() + seconds
  while os.clock() < stop do
    local id, msg = rednet.receive(CHANNEL, stop - os.clock())
    if type(msg) == "table" and type(msg.answer) == "string" then
      found[#found + 1] = msg
      local good = msg.answer == "ready" or msg.answer:find("^updated") or msg.answer:find("^already")
      term.setTextColour(good and colours.lime or colours.red)
      print("  " .. tostring(msg.name) .. " (" .. tostring(msg.program) .. "): " .. msg.answer)
      term.setTextColour(colours.white)
    end
  end
  return found
end

term.clear()
term.setCursorPos(1, 1)
while true do
  print("Machines that can be updated:")
  local found = send("who", nil, 2)
  if #found == 0 then print("  none found") end
  print()
  print("village = all villagers    all = everything")
  print("Or type a program name. Enter = look again")
  write("> ")
  local what = read():lower():gsub("%s", "")
  if what == "exit" then break end
  if what ~= "" then
    print("Updating...")
    local answers = send("update", what ~= "all" and what or nil, 14)
    if #answers == 0 then print("  nobody answered") end
    print()
  end
end
