-- CRAFTPHONE LAUNCHER: starts the phone, restarts it after an update and
-- goes back to the old version if a new one crashes.
-- Run: phone        Go back to the version before: phone old

local MAIN, OLD, BAD = "/phone_os/main.lua", "/phone_os/old.lua", "/phone_os/bad.lua"
local NEW, RESTART = "/phone_os/new", "/phone_os/restart"

local function goBack()
  if fs.exists(BAD) then fs.delete(BAD) end
  fs.move(MAIN, BAD) -- remembered, so the same version isn't offered again
  fs.move(OLD, MAIN)
  if fs.exists(NEW) then fs.delete(NEW) end
end

if ... == "old" then
  if not fs.exists(OLD) then print("There is no older version") return end
  goBack()
end

if fs.exists(RESTART) then fs.delete(RESTART) end
while true do
  local ok = shell.run(MAIN)
  if fs.exists(RESTART) then
    fs.delete(RESTART)
  elseif not ok and fs.exists(NEW) and fs.exists(OLD) then
    print("The update has a problem. Going back...")
    goBack()
    sleep(3)
  else
    if not ok then
      print("The phone crashed. Type phone to try again")
      if fs.exists(OLD) then print("or: phone old") end
    end
    break
  end
end
