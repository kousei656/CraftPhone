-- CRAFTPHONE INSTALLER
-- On a phone:  wget run https://raw.githubusercontent.com/NAME/REPO/main/install.lua

-- Put your own GitHub name and repository here:
local REPO = "kousei656/CraftPhone"

if REPO:find("YOURNAME") then
  print("GitHub name and repository, like")
  print("steve/craftphone")
  write("> ")
  REPO = read():gsub("%s", "")
end
if not REPO:match("^[%w_%-]+/[%w_%-%.]+$") then error("That is not a name/repository", 0) end
if not http then error("Internet (http) is turned off on this server", 0) end

local function get(file)
  local url = "https://raw.githubusercontent.com/" .. REPO .. "/main/" .. file
  local response, err = http.get(url, nil, true)
  if not response then error("Can't download " .. file .. ": " .. tostring(err), 0) end
  local data = response.readAll() or ""
  response.close()
  if not load(data, "=" .. file, "t", {}) then error(file .. " is broken", 0) end
  return data
end

local function save(path, data)
  local f = fs.open(path, "wb")
  f.write(data)
  f.close()
end

print("Downloading...")
local launcher, phone = get("launcher.lua"), get("phone.lua")
if not phone:find("END OF CRAFTPHONE%s*$") then error("phone.lua is not complete", 0) end

if not fs.exists("/phone_os") then fs.makeDir("/phone_os") end
save("/phone_os/main.lua", phone)
save("/phone_os/repo", REPO)
save("/phone.lua", launcher)
for _, name in ipairs({ "new", "bad.lua", "restart" }) do
  if fs.exists("/phone_os/" .. name) then fs.delete("/phone_os/" .. name) end
end
if not fs.exists("/startup.lua") then save("/startup.lua", 'shell.run("phone")\n') end

print("Installed! Type phone, or restart with Ctrl+R.")
