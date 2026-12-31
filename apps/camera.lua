-- CAMERA: photos drawn from the blocks around you, or your real F2 screenshots
local phone = ...

local camera = (function(...)
-- CAMERA ENGINE: draws a first-person picture from scanned blocks
local camera = {}
local floor, abs, sqrt, sin, cos, rad, huge = math.floor, math.abs, math.sqrt, math.sin, math.cos, math.rad, math.huge

-- Colours by words in the block's name; the first match wins
local WORDS = {
  { "water", 52, 92, 200 }, { "lava", 240, 110, 20 }, { "fire", 250, 160, 40 },
  { "glowstone", 250, 215, 130 }, { "lantern", 250, 200, 110 }, { "torch", 255, 215, 110 }, { "lamp", 245, 200, 130 }, { "shroomlight", 245, 160, 80 },
  { "grass_block", 104, 158, 62, 134, 96, 67 }, { "short_grass", 100, 155, 60 }, { "tall_grass", 100, 155, 60 }, { "fern", 90, 145, 60 },
  { "leaves", 62, 118, 40 }, { "vine", 62, 118, 40 }, { "moss", 95, 118, 48 }, { "cactus", 72, 128, 50 },
  { "poppy", 210, 45, 40 }, { "tulip", 220, 90, 60 }, { "dandelion", 250, 215, 60 }, { "flower", 235, 130, 190 },
  { "turtle", 100, 160, 90 }, { "monitor", 40, 48, 62 }, { "computer", 105, 108, 112 }, { "modem", 90, 92, 98 },
  { "glass", 190, 220, 230 }, { "ice", 150, 185, 245 }, { "snow", 240, 248, 250 },
  { "white", 232, 235, 236 }, { "orange", 235, 118, 25 }, { "magenta", 188, 70, 180 }, { "light_blue", 65, 175, 215 }, { "yellow", 248, 196, 40 },
  { "lime", 115, 185, 28 }, { "pink", 235, 140, 172 }, { "light_gray", 142, 142, 135 }, { "gray", 64, 70, 74 }, { "cyan", 24, 138, 146 },
  { "purple", 122, 44, 172 }, { "blue", 54, 58, 158 }, { "brown", 114, 72, 42 }, { "green", 86, 110, 30 }, { "red_sand", 190, 102, 34 }, { "red", 162, 42, 36 },
  { "blackstone", 44, 38, 46 }, { "black", 24, 26, 31 },
  { "diamond", 100, 225, 218 }, { "emerald", 45, 200, 90 }, { "gold", 246, 208, 62 }, { "copper", 192, 108, 80 }, { "iron", 214, 212, 208 }, { "lapis", 34, 68, 142 }, { "redstone", 170, 25, 5 }, { "coal", 52, 52, 54 },
  { "netherrack", 98, 40, 40 }, { "nether", 50, 24, 28 }, { "obsidian", 18, 14, 28 }, { "quartz", 236, 230, 224 }, { "end_stone", 220, 224, 160 }, { "prismarine", 98, 156, 150 },
  { "sandstone", 216, 204, 156 }, { "sand", 220, 208, 164 }, { "gravel", 132, 127, 126 }, { "clay", 160, 166, 178 }, { "dirt", 134, 96, 67 }, { "mud", 62, 58, 62 }, { "podzol", 92, 64, 26, 134, 96, 67 }, { "path", 148, 122, 66 }, { "farmland", 110, 76, 48 },
  { "birch_log", 216, 214, 206 }, { "log", 108, 86, 52 }, { "wood", 108, 86, 52 }, { "dark_oak", 68, 44, 22 }, { "spruce", 116, 86, 50 }, { "birch", 194, 176, 122 }, { "jungle", 162, 116, 82 }, { "acacia", 170, 92, 50 }, { "cherry", 226, 176, 170 }, { "mangrove", 118, 54, 48 }, { "bamboo", 194, 174, 82 }, { "crimson", 102, 50, 72 }, { "warped", 44, 106, 100 },
  { "plank", 164, 132, 80 }, { "oak", 164, 132, 80 }, { "chest", 166, 116, 42 }, { "barrel", 136, 102, 58 }, { "bookshelf", 150, 110, 70 }, { "crafting", 150, 106, 62 }, { "door", 150, 116, 68 },
  { "brick", 152, 98, 84 }, { "deepslate", 78, 78, 82 }, { "cobble", 126, 126, 126 }, { "granite", 150, 104, 86 }, { "diorite", 190, 190, 192 }, { "andesite", 136, 136, 138 }, { "tuff", 108, 110, 102 }, { "stone", 126, 126, 127 }, { "bedrock", 84, 84, 84 }, { "concrete", 130, 130, 130 }, { "wool", 220, 220, 220 },
}
local THIN = { "torch", "short_grass", "tall_grass", "fern", "poppy", "tulip", "dandelion", "flower", "sapling", "cable", "button", "lever", "rail", "redstone_wire", "carpet", "vine", "modem" }
local cache = {}
local function look(name)
  local c = cache[name]
  if c then return c end
  local short = name:gsub("^.-:", "")
  if short:find("brick") and short:find("stone") then short = "stone" end
  for _, w in ipairs(WORDS) do
    if short:find(w[1], 1, true) then c = { w[2], w[3], w[4], side = w[5] and { w[5], w[6], w[7] } } break end
  end
  if not c then -- unknown block: its own soft colour, always the same
    local h = 7
    for i = 1, #short do h = (h * 31 + short:byte(i)) % 99991 end
    c = { 95 + h % 90, 95 + floor(h / 90) % 80, 95 + floor(h / 7200) * 6 }
  end
  for _, word in ipairs(THIN) do if short:find(word, 1, true) then c.thin = true end end
  c.glow = short:find("torch") or short:find("lantern") or short:find("glow") or short:find("lamp") or short:find("lava") or short:find("fire")
  c.clear = short:find("glass") or short:find("water") or short:find("ice")
  cache[name] = c
  return c
end

local function grain(x, y, z) -- small brightness differences, like a texture
  local n = (x * 73856093 + y * 19349663 + z * 83492791) % 1009
  return 0.9 + (n / 1009) * 0.2
end

-- blocks["x,y,z"] = name (relative to the player's block), eye = {x,y,z} inside that space
-- options: yaw, pitch, w, h, night, reach, figures = { {x,y,z,r,g,b}, ... }
function camera.render(blocks, eye, o)
  local w, h, reach = o.w, o.h, o.reach or 16
  local yaw, pitch = rad(o.yaw), rad(o.pitch)
  local fx, fy, fz = -sin(yaw) * cos(pitch), -sin(pitch), cos(yaw) * cos(pitch)
  local rx, rz = -cos(yaw), -sin(yaw)                       -- to the right
  local ux, uy, uz = -rz * fy, rz * fx - rx * fz, rx * fy   -- up
  if uy < 0 then ux, uy, uz = -ux, -uy, -uz end
  local zoom = 0.78
  local pixels = {}
  local SHADE = { 0.62, 1.0, 0.8 } -- faces along x, y, z

  for py = 0, h - 1 do
    for px = 0, w - 1 do
      local a, b = ((px + 0.5) / w * 2 - 1) * zoom, (1 - (py + 0.5) / h * 2) * zoom * h / w
      local dx, dy, dz = fx + rx * a + ux * b, fy + uy * b, fz + rz * a + uz * b
      local len = sqrt(dx * dx + dy * dy + dz * dz)
      dx, dy, dz = dx / len, dy / len, dz / len

      -- Sky behind everything
      local t = math.max(0, math.min(1, dy * 1.4 + 0.15))
      local R, G, B = 188 - 78 * t, 212 - 47 * t, 250 - 5 * t
      if o.night then R, G, B = 26 - 14 * t, 30 - 16 * t, 54 - 22 * t end
      if o.cave then R, G, B = 14, 14, 18 end
      local depth, tint = huge, nil

      local x, y, z = floor(eye[1]), floor(eye[2]), floor(eye[3])
      local sx, sy, sz = dx < 0 and -1 or 1, dy < 0 and -1 or 1, dz < 0 and -1 or 1
      local tx = dx ~= 0 and ((dx > 0 and x + 1 or x) - eye[1]) / dx or huge
      local ty = dy ~= 0 and ((dy > 0 and y + 1 or y) - eye[2]) / dy or huge
      local tz = dz ~= 0 and ((dz > 0 and z + 1 or z) - eye[3]) / dz or huge
      local ex, ey, ez = dx ~= 0 and abs(1 / dx) or huge, dy ~= 0 and abs(1 / dy) or huge, dz ~= 0 and abs(1 / dz) or huge
      local at, side = 0, 2
      while at < reach do
        if tx < ty and tx < tz then x, at, tx, side = x + sx, tx, tx + ex, 1
        elseif ty < tz then y, at, ty, side = y + sy, ty, ty + ey, 2
        else z, at, tz, side = z + sz, tz, tz + ez, 3 end
        local name = blocks[x .. "," .. y .. "," .. z]
        if name then
          local c = look(name)
          local hx, hy, hz = eye[1] + dx * at, eye[2] + dy * at, eye[3] + dz * at
          local solid = true
          if c.thin then -- a small post in the middle of the block
            local mx, mz = x + 0.5 - eye[1], z + 0.5 - eye[3]
            local flat = dx * dx + dz * dz
            local s = flat > 0 and (mx * dx + mz * dz) / flat or 0
            local ox, oz, oy = dx * s - mx, dz * s - mz, eye[2] + dy * s - y
            solid = ox * ox + oz * oz < 0.03 and oy > 0 and oy < 0.7
          end
          if solid and c.clear then
            tint = tint or { c, 0.35 }
            if name:find("water") then tint[2] = 0.65 end
          elseif solid then
            local base = c.side and side ~= 2 and hy - floor(hy) < 0.78 and c.side or c
            local light = c.glow and 1.15 or SHADE[side]
            if not c.glow then
              light = light * grain(floor(hx * 4), floor(hy * 4), floor(hz * 4))
              if o.night then light = light * 0.45 end
              if o.cave then light = light * math.max(0.25, 1 - at / 16) end
              -- darker line at block edges
              local p, q = side == 1 and hz or hx, side == 2 and hz or hy
              p, q = p - floor(p), q - floor(q)
              if at < 7 and (p < 0.05 or q < 0.05) then light = light * 0.8 end
            end
            local fog = o.cave and 0 or math.max(0, (at / reach - 0.55) / 0.45) ^ 2 * 0.8
            R, G, B = base[1] * light * (1 - fog) + R * fog, base[2] * light * (1 - fog) + G * fog, base[3] * light * (1 - fog) + B * fog
            depth = at
            break
          end
        end
      end

      -- Players and animals as simple figures
      for _, f in ipairs(o.figures or {}) do
        local mx, mz = f[1] - eye[1], f[3] - eye[3]
        local flat = dx * dx + dz * dz
        local s = flat > 0.001 and (mx * dx + mz * dz) / flat or -1
        if s > 0.4 and s < depth then
          local across = (mx * dz - mz * dx) / sqrt(flat)
          local up = eye[2] + dy * s - f[2]
          local tall = f.tall or 1.8
          local v = up / tall
          if v > 0 and v < 1 then
            local head = v > 0.76
            local wide = head and 0.25 or v > 0.4 and 0.45 or 0.24
            if abs(across) < wide * tall / 1.8 then
              local l = (abs(across) > 0.25 and not head) and 0.8 or 1
              if head then R, G, B = 222, 176, 142
                if v > 0.93 then R, G, B = 88, 60, 38 end
                if v > 0.85 and v < 0.89 and abs(across) > 0.08 and abs(across) < 0.17 then R, G, B = 40, 40, 90 end
              elseif v > 0.4 then R, G, B = f[4] * l, f[5] * l, f[6] * l
              else R, G, B = 58, 58, 110 end
              depth = s
            end
          end
        end
      end
      if tint then
        local k = tint[2]
        R, G, B = R * (1 - k) + tint[1][1] * k, G * (1 - k) + tint[1][2] * k, B * (1 - k) + tint[1][3] * k
      end
      pixels[py * w + px + 1] = { math.min(255, R), math.min(255, G), math.min(255, B) }
    end
    if o.pause and py % 6 == 5 then o.pause() end
  end
  return pixels
end

-- The 16 colours that fit the picture best (median cut)
function camera.palette(pixels)
  local boxes = { {} }
  for i, p in ipairs(pixels) do boxes[1][i] = p end
  while #boxes < 16 do
    local best, axis, most = nil, 1, -1
    for i, box in ipairs(boxes) do
      if #box > 1 then
        for c = 1, 3 do
          local lo, hi = 255, 0
          for _, p in ipairs(box) do lo, hi = math.min(lo, p[c]), math.max(hi, p[c]) end
          local score = (hi - lo) * (#box) ^ 0.4
          if score > most then best, axis, most = i, c, score end
        end
      end
    end
    if not best or most <= 0 then break end
    local box = boxes[best]
    table.sort(box, function(m, n) return m[axis] < n[axis] end)
    local lo, hi = box[1][axis], box[#box][axis]
    local cut = 1
    while cut < #box and box[cut + 1][axis] <= (lo + hi) / 2 do cut = cut + 1 end
    cut = math.max(1, math.min(#box - 1, cut))
    local one, two = {}, {}
    for i, p in ipairs(box) do if i <= cut then one[#one + 1] = p else two[#two + 1] = p end end
    boxes[best] = one
    boxes[#boxes + 1] = two
  end
  local pal = {}
  for i, box in ipairs(boxes) do
    local r, g, b = 0, 0, 0
    for _, p in ipairs(box) do r, g, b = r + p[1], g + p[2], b + p[3] end
    pal[i] = { floor(r / #box + 0.5), floor(g / #box + 0.5), floor(b / #box + 0.5) }
  end
  while #pal < 16 do pal[#pal + 1] = { 0, 0, 0 } end
  table.sort(pal, function(m, n) return m[1] * 3 + m[2] * 6 + m[3] < n[1] * 3 + n[2] * 6 + n[3] end)
  return pal
end

-- Pixels to characters with two colours each. Gives rows of { text, front, back }
function camera.encode(pixels, w, h, pal)
  local rows = {}
  local HEX = "0123456789abcdef"
  for cy = 0, floor(h / 3) - 1 do
    local text, front, back = {}, {}, {}
    for cx = 0, floor(w / 2) - 1 do
      local cell, dist = {}, {}
      for i = 0, 5 do
        local p = pixels[(cy * 3 + floor(i / 2)) * w + cx * 2 + i % 2 + 1]
        dist[i + 1] = {}
        for c = 1, 16 do
          local q = pal[c]
          local r, g, b = p[1] - q[1], p[2] - q[2], p[3] - q[3]
          dist[i + 1][c] = r * r * 3 + g * g * 4 + b * b * 2
        end
      end
      -- only the closest colour of each pixel can be useful
      local useful, have = {}, {}
      for i = 1, 6 do
        local best = 1
        for c = 2, 16 do if dist[i][c] < dist[i][best] then best = c end end
        if not have[best] then have[best] = true useful[#useful + 1] = best end
      end
      local bestA, bestB, bestError = useful[1], useful[1], huge
      for m = 1, #useful do
        for n = m, #useful do
          local e = 0
          for i = 1, 6 do e = e + math.min(dist[i][useful[m]], dist[i][useful[n]]) end
          if e < bestError then bestA, bestB, bestError = useful[m], useful[n], e end
        end
      end
      local bits, last = 0, dist[6][bestA] < dist[6][bestB]
      if last then bestA, bestB = bestB, bestA end -- the last pixel must be the back colour
      for i = 1, 5 do
        if dist[i][bestA] < dist[i][bestB] then bits = bits + 2 ^ (i - 1) end
      end
      text[cx + 1] = string.char(48 + bits) -- plain letters, +80 makes the real character
      front[cx + 1], back[cx + 1] = HEX:sub(bestA, bestA), HEX:sub(bestB, bestB)
    end
    rows[cy + 1] = { table.concat(text), table.concat(front), table.concat(back) }
  end
  return rows
end

return camera
end)()
local png = (function(...)
-- PNG READER: goes through a screenshot row by row, without keeping all of it
local png = {}

local LENGTH, LEXTRA, DIST, DEXTRA = {}, {}, {}, {}
do
  local base = 3
  for i = 0, 27 do
    local extra = i < 8 and 0 or math.floor(i / 4) - 1
    LENGTH[i], LEXTRA[i] = base, extra
    base = base + 2 ^ extra
  end
  LENGTH[28], LEXTRA[28] = 258, 0
  base = 1
  for i = 0, 29 do
    local extra = i < 4 and 0 or math.floor(i / 2) - 1
    DIST[i], DEXTRA[i] = base, extra
    base = base + 2 ^ extra
  end
end
local ORDER = { 16, 17, 18, 0, 8, 7, 9, 6, 10, 5, 11, 4, 12, 3, 13, 2, 14, 1, 15 }

-- Full lookup table: index = the next bits, value = symbol * 16 + length
local function huffman(lengths, count)
  local most, amount = 0, {}
  for i = 0, 15 do amount[i] = 0 end
  for i = 0, count - 1 do
    local l = lengths[i] or 0
    amount[l] = amount[l] + 1
    if l > most then most = l end
  end
  if most == 0 then return { [0] = 1, [1] = 1 }, 2 end
  local code, nextCode = 0, {}
  amount[0] = 0
  for i = 1, 15 do
    code = (code + amount[i - 1]) * 2
    nextCode[i] = code
  end
  local size, lookup = 2 ^ most, {}
  for symbol = 0, count - 1 do
    local l = lengths[symbol] or 0
    if l > 0 then
      local c, reversed = nextCode[l], 0
      nextCode[l] = c + 1
      for _ = 1, l do
        reversed = reversed * 2 + c % 2
        c = (c - c % 2) / 2
      end
      local step, value = 2 ^ l, symbol * 16 + l
      for i = reversed, size - 1, step do lookup[i] = value end
    end
  end
  return lookup, size
end

local function u32(s, at)
  local a, b, c, d = s:byte(at, at + 3)
  if not d then error("the file is cut off", 0) end
  return ((a * 256 + b) * 256 + c) * 256 + d
end

-- onStart(width, height, channels), onRow(y, bytes): bytes[1..] of that row
function png.read(data, onStart, onRow, pause)
  if data:sub(1, 8) ~= "\137PNG\r\n\26\n" then error("not a PNG screenshot", 0) end
  local width, height = u32(data, 17), u32(data, 21)
  local depth, kind, _, _, interlace = data:byte(25, 29)
  local channels = ({ [0] = 1, [2] = 3, [3] = 1, [4] = 2, [6] = 4 })[kind]
  if depth ~= 8 or not channels or kind == 3 or interlace ~= 0 then error("this kind of PNG doesn't work", 0) end
  if width < 1 or height < 1 or width > 8192 or height > 8192 then error("the picture is too big", 0) end
  local parts, at = {}, 9
  while at < #data do
    local size, name = u32(data, at), data:sub(at + 4, at + 7)
    if name == "IDAT" then parts[#parts + 1] = data:sub(at + 8, at + 7 + size) end
    if name == "IEND" then break end
    at = at + 12 + size
  end
  data = table.concat(parts)
  parts = nil
  onStart(width, height, channels)

  local byte = string.byte
  local pos, hold, bits, finish = 3, 0, 0, #data -- 2 bytes of header are skipped
  local function need(n)
    while bits < n do
      local b = byte(data, pos)
      if not b then
        if pos > finish + 8 then error("the file is cut off", 0) end
        b = 0
      end
      pos = pos + 1
      hold = hold + b * 2 ^ bits
      bits = bits + 8
    end
  end
  local function take(n)
    if n == 0 then return 0 end
    need(n)
    local p = 2 ^ n
    local v = hold % p
    hold, bits = (hold - v) / p, bits - n
    return v
  end
  local function symbol(lookup, size)
    need(15)
    local v = lookup[hold % size]
    if not v then error("the file is damaged", 0) end
    local l = v % 16
    local p = 2 ^ l
    hold, bits = (hold - hold % p) / p, bits - l
    return (v - l) / 16
  end

  local window, wp = {}, 0
  local stride = width * channels
  local row, before, n, y = {}, {}, 0, 0
  for i = 1, stride do before[i] = 0 end

  local function finishRow()
    local filter = row[0]
    local c = channels
    if filter == 1 then
      for i = c + 1, stride do row[i] = (row[i] + row[i - c]) % 256 end
    elseif filter == 2 then
      for i = 1, stride do row[i] = (row[i] + before[i]) % 256 end
    elseif filter == 3 then
      for i = 1, stride do
        local s = (i > c and row[i - c] or 0) + before[i]
        row[i] = (row[i] + (s - s % 2) / 2) % 256
      end
    elseif filter == 4 then
      for i = 1, c do row[i] = (row[i] + before[i]) % 256 end
      for i = c + 1, stride do
        local a, b, d = row[i - c], before[i], before[i - c]
        local pa, pb = b - d, a - d
        local pc = pa + pb
        if pa < 0 then pa = -pa end
        if pb < 0 then pb = -pb end
        if pc < 0 then pc = -pc end
        if pa <= pb and pa <= pc then b = a elseif pb > pc then b = d end
        row[i] = (row[i] + b) % 256
      end
    end
    onRow(y, row)
    row, before = before, row
    y, n = y + 1, 0
    if pause and y % 12 == 0 then pause(y / height) end
  end

  local fixedL, fixedLS, fixedD, fixedDS
  repeat
    local last, type_ = take(1), take(2)
    if type_ == 0 then
      take(bits % 8)
      local size = take(16)
      take(16)
      for _ = 1, size do
        local b = take(8)
        window[wp] = b
        wp = (wp + 1) % 32768
        if y < height then
          row[n] = b
          n = n + 1
          if n > stride then finishRow() end
        end
      end
    elseif type_ == 3 then
      error("the file is damaged", 0)
    else
      local lit, litSize, dist, distSize
      if type_ == 1 then
        if not fixedL then
          local l, d = {}, {}
          for i = 0, 287 do l[i] = i < 144 and 8 or i < 256 and 9 or i < 280 and 7 or 8 end
          for i = 0, 29 do d[i] = 5 end
          fixedL, fixedLS = huffman(l, 288)
          fixedD, fixedDS = huffman(d, 30)
        end
        lit, litSize, dist, distSize = fixedL, fixedLS, fixedD, fixedDS
      else
        local nl, nd, nc = take(5) + 257, take(5) + 1, take(4) + 4
        local cl = {}
        for i = 1, nc do cl[ORDER[i]] = take(3) end
        local codes, size = huffman(cl, 19)
        local all, i = {}, 0
        while i < nl + nd do
          local s = symbol(codes, size)
          if s < 16 then all[i] = s i = i + 1
          else
            local value, times = 0, 0
            if s == 16 then value, times = all[i - 1], 3 + take(2)
            elseif s == 17 then times = 3 + take(3)
            else times = 11 + take(7) end
            for _ = 1, times do all[i] = value i = i + 1 end
          end
        end
        local d = {}
        for k = 0, nd - 1 do d[k] = all[nl + k] end
        lit, litSize = huffman(all, nl)
        dist, distSize = huffman(d, nd)
      end
      while true do
        local s = symbol(lit, litSize)
        if s < 256 then
          window[wp] = s
          wp = (wp + 1) % 32768
          if y < height then
            row[n] = s
            n = n + 1
            if n > stride then finishRow() end
          end
        elseif s == 256 then
          break
        else
          s = s - 257
          local size = LENGTH[s] + take(LEXTRA[s])
          local d = symbol(dist, distSize)
          local from = (wp - DIST[d] - take(DEXTRA[d])) % 32768
          for _ = 1, size do
            local b = window[from]
            if not b then error("the file is damaged", 0) end
            from = (from + 1) % 32768
            window[wp] = b
            wp = (wp + 1) % 32768
            if y < height then
              row[n] = b
              n = n + 1
              if n > stride then finishRow() end
            end
          end
        end
      end
    end
  until last == 1 or y >= height
  if y < height then error("the file is cut off", 0) end
end

return png
end)()

local W, H = phone.width, phone.height
local PW, PH = 52, 54 -- photo size in small pixels
local floor = math.floor
local NORMAL = {} -- the 16 normal colours, for the small preview in the feed
for i = 0, 15 do
  local c = term.nativePaletteColour(2 ^ i)
  if type(c) ~= "number" then c = 0 end
  NORMAL[i + 1] = { floor(c / 65536) % 256, floor(c / 256) % 256, c % 256 }
end

local working, share = nil, 0 -- what it is doing, and how much is done
local function progress(text, done)
  working, share = text, done or share
  phone.blackout() -- normal colours
  -- Draw the bar directly, the phone is busy
  term.setCursorPos(1, 12)
  term.setBackgroundColour(colours.black)
  term.setTextColour(colours.white)
  term.clearLine()
  term.write(" " .. text)
  term.setCursorPos(2, 14)
  term.setBackgroundColour(colours.grey)
  term.write((" "):rep(W - 2))
  term.setCursorPos(2, 14)
  term.setBackgroundColour(colours.lime)
  term.write((" "):rep(floor((W - 2) * math.min(1, share))))
  term.setBackgroundColour(colours.black)
  sleep(0)
end

-- Makes another size out of a list of pixels
local function resize(pixels, w, h, left, top, cw, ch, nw, nh)
  local result = {}
  for y = 0, nh - 1 do
    local y1, y2 = floor(top + y * ch / nh), math.max(floor(top + y * ch / nh), floor(top + (y + 1) * ch / nh) - 1)
    for x = 0, nw - 1 do
      local x1, x2 = floor(left + x * cw / nw), math.max(floor(left + x * cw / nw), floor(left + (x + 1) * cw / nw) - 1)
      local r, g, b, n = 0, 0, 0, 0
      for sy = y1, y2 do
        for sx = x1, x2 do
          local p = pixels[sy * w + sx + 1]
          if p then r, g, b, n = r + p[1], g + p[2], b + p[3], n + 1 end
        end
      end
      if n == 0 then n = 1 end
      result[#result + 1] = { r / n, g / n, b / n }
    end
  end
  return result
end

local function finish(pixels) -- PW x PH pixels to a photo that can be posted
  local pal = camera.palette(pixels)
  local pic = { rows = camera.encode(pixels, PW, PH, pal), pal = {} }
  for i, c in ipairs(pal) do pic.pal[i] = c[1] * 65536 + c[2] * 256 + c[3] end
  local small = resize(pixels, PW, PH, 0, PH * 0.22, PW, PH * 0.56, 48, 27)
  pic.thumb = camera.encode(small, 48, 27, NORMAL)
  return pic
end

-- Showing the photo -------------------------------------------------
local function preview(pic, aim, help)
  local app
  local function post(text)
    local reply = phone.request({ cmd = "post", text = text, pic = { rows = pic.rows, thumb = pic.thumb, pal = pic.pal } })
    phone.notify(reply.ok and "Posted on Crafted!" or reply.err)
    if reply.ok then phone.back() end
    return reply.ok
  end
  app = {
    title = "Photo", full = true, palette = pic.pal,
    draw = function()
      for y, r in ipairs(pic.rows) do phone.picture(1, y, r) end
      -- In a photo, white is the darkest and black the brightest colour
      phone.put(1, H - 1, (help .. (" "):rep(W)):sub(1, W), colours.black, colours.white)
      phone.put(1, H, " Post ", colours.white, colours.black)
      phone.put(8, H, " Text ", colours.white, colours.black)
      phone.put(17, H, " Delete ", colours.white, colours.black)
      phone.button(1, H, 6, H, function() phone.withName(function() post("") end) end)
      phone.button(8, H, 13, H, function()
        phone.withName(function()
          phone.open({
            title = "Add text", colour = colours.magenta,
            lines = function() return { { { 2, "Then press Enter to post" } } } end,
            input = { text = "", hint = "Text", max = 200, submit = function(text)
              if post(text) then phone.back() return true end
            end },
          })
        end)
      end)
      phone.button(17, H, 24, H, phone.back)
    end,
    event = function(event, a, b, c)
      local x, y = 0, 0
      if event == "key" then
        if a == keys.left then x = -1 elseif a == keys.right then x = 1
        elseif a == keys.up then y = -1 elseif a == keys.down then y = 1 end
      elseif event == "mouse_click" and c < H - 1 then
        if b < 7 then x = -1 elseif b > W - 6 then x = 1 elseif c < 6 then y = -1 elseif c > 13 then y = 1 end
      end
      if x ~= 0 or y ~= 0 then
        local newer = aim(x, y)
        if newer then pic = newer app.palette = pic.pal end
      end
    end,
  }
  phone.open(app)
end

-- 1. The shutter ------------------------------------------------------
local function isScanner(kind) return kind == "geo_scanner" or kind == "geoScanner" end

local function equip(good) -- cycles through the upgrades in the inventory
  for _ = 1, 6 do
    if good(peripheral.getType("back")) then return true end
    if not pocket.equipBack() then break end
  end
  return good(peripheral.getType("back"))
end

local function scan()
  local scanner = peripheral.wrap("back")
  local run = scanner.scanBlocks or scanner.scan
  local problem
  for try, radius in ipairs({ 14, 8, 8 }) do
    if try == 3 then sleep(2.2) end -- it may need a break
    local ok, list, err = pcall(run, radius)
    if ok and type(list) == "table" then return list, radius end
    problem = ok and err or list
  end
  return nil, tostring(problem)
end

-- Scanned positions count from the player. Find out from where exactly.
local function toWorld(list, axis, exact, eye)
  local sample = list[1] and list[1][axis] or 0
  local centers = { floor(exact), floor(exact) + 0.5, exact, exact + eye }
  for _, center in ipairs(centers) do
    local v = sample + center
    if math.abs(v - floor(v + 0.5)) < 0.03 then return center end
  end
  return exact
end

local function shutter()
  if not pocket then return phone.notify("Only works on a phone") end
  progress("Finding you...", 0.05)
  local x, y, z = gps.locate(2)
  local info, problem
  if x then
    info, problem = phone.askBrain({ where = { x = x, y = y, z = z } }, 5)
    if info and info.err then info, problem = nil, info.err end
  else
    problem = "No GPS here"
  end
  progress("Hold still...", 0.2)
  local ready = equip(isScanner)
  local list, radius
  if ready then list, radius = scan() end
  local back = equip(function(kind) return kind == "modem" end)
  phone.reconnect()
  if not back then phone.notify("Put the modem back on!") end
  if not ready then return phone.notify("You need a Geo Scanner") end
  if not list then return phone.notify("Scan: " .. radius) end

  local me = info and info.me or { x = 0.5, y = 0, z = 0.5 }
  local exact = me.x ~= floor(me.x) or me.z ~= floor(me.z)
  local px, py, pz = me.x + (exact and 0 or 0.5), me.y, me.z + (exact and 0 or 0.5)
  local eye = me.eye or 1.62
  local ox, oy, oz = floor(px), floor(py), floor(pz)
  local cx, cy, cz = toWorld(list, "x", px, 0), toWorld(list, "y", py, eye), toWorld(list, "z", pz, 0)
  progress("Looking at blocks...", 0.4)
  local blocks, roof = {}, 0
  for i, b in ipairs(list) do
    if not b.name:find("air$") then
      local bx, by, bz = floor(b.x + cx - ox + 0.5), floor(b.y + cy - oy + 0.5), floor(b.z + cz - oz + 0.5)
      blocks[bx .. "," .. by .. "," .. bz] = b.name
      if by > 1 and math.abs(bx) <= 1 and math.abs(bz) <= 1 then roof = roof + 1 end
    end
    if i % 4000 == 0 then sleep(0) end
  end
  blocks["0,0,0"], blocks["0,1,0"] = nil, nil
  local figures = {}
  for i, p in ipairs(info and info.others or {}) do
    local colour = NORMAL[({ 2, 4, 5, 6, 10, 11, 12, 15 })[i % 8 + 1]]
    figures[i] = { p.x - ox, p.y - oy, p.z - oz, colour[1], colour[2], colour[3] }
  end
  local time = os.time()
  local look = {
    w = PW, h = PH, yaw = me.yaw or 0, pitch = me.pitch or 0, reach = radius + 2, figures = figures,
    cave = roof >= 5, night = time > 18.7 or time < 5.3, pause = function() sleep(0) end,
  }
  local from = { px - ox, py - oy + eye, pz - oz }
  local function draw()
    progress("Drawing...", 0.7)
    return finish(camera.render(blocks, from, look))
  end
  local pic = draw()
  working = nil
  if problem then phone.notify(problem) end
  preview(pic, function(mx, my)
    look.yaw = look.yaw + mx * 20
    look.pitch = math.max(-85, math.min(85, look.pitch + my * 15))
    local newer = draw()
    working = nil
    return newer
  end, " Tap the edges to aim")
end

-- 2. A real screenshot, dragged onto the phone ---------------------------
local function screenshot(file)
  local data = file.readAll()
  progress("Reading screenshot...", 0)
  local w, h, channels, columns, rows, keep
  local pixels, sw, sh, wantRow = {}, 0, 0, 0
  local ok, err = pcall(png.read, data, function(width, height, c)
    w, h, channels = width, height, c
    sw = math.min(208, w)
    sh = math.max(1, floor(h * sw / w + 0.5))
    columns, keep = {}, {}
    for x = 0, sw - 1 do columns[x] = floor((x + 0.5) * w / sw) * c end
  end, function(y, r)
    while wantRow < sh and y == math.min(h - 1, floor((wantRow + 0.5) * h / sh)) do
      for x = 0, sw - 1 do
        local i = columns[x]
        if channels >= 3 then pixels[wantRow * sw + x + 1] = { r[i + 1], r[i + 2], r[i + 3] }
        else pixels[wantRow * sw + x + 1] = { r[i + 1], r[i + 1], r[i + 1] } end
      end
      wantRow = wantRow + 1
    end
  end, function(done) progress("Reading screenshot...", done * 0.9) end)
  if not ok then
    working = nil
    if err == "Terminated" then error(err, 0) end
    return phone.notify(tostring(err))
  end
  -- Cut out an almost square part, which can be moved
  local ch = math.min(sh, sw * PH / PW)
  local cw = ch * PW / PH
  local left, top = (sw - cw) / 2, (sh - ch) / 2
  local function cut()
    progress("Making pixels...", 0.95)
    return finish(resize(pixels, sw, sh, left, top, cw, ch, PW, PH))
  end
  local pic = cut()
  working = nil
  preview(pic, function(mx, my)
    left = math.max(0, math.min(sw - cw, left + mx * cw * 0.2))
    top = math.max(0, math.min(sh - ch, top + my * ch * 0.2))
    local newer = cut()
    working = nil
    return newer
  end, " Tap left/right to move")
end

phone.open({
  title = "Camera", colour = colours.magenta,
  draw = function()
    for y = 4, 7 do phone.put(8, y, (" "):rep(12), nil, colours.magenta) end
    phone.put(10, 5, "Take a", colours.white, colours.magenta)
    phone.put(11, 6, "photo", colours.white, colours.magenta)
    phone.button(8, 4, 19, 7, shutter)
    phone.put(2, 9, "Look at something, hold", colours.lightGrey)
    phone.put(2, 10, "still and tap. Needs a", colours.lightGrey)
    phone.put(2, 11, "Geo Scanner with you.", colours.lightGrey)
    phone.put(2, 14, "Or use a real screenshot:", colours.yellow)
    phone.put(2, 15, "press F2, then drag the", colours.lightGrey)
    phone.put(2, 16, "file onto this screen.", colours.lightGrey)
    phone.put(2, 17, "Too big? Use a smaller", colours.lightGrey)
    phone.put(2, 18, "Minecraft window.", colours.lightGrey)
  end,
  event = function(event, files)
    if event == "file_transfer" then
      local list = files.getFiles()
      if list[1] then screenshot(list[1]) end
      for _, file in ipairs(list) do pcall(file.close) end
    end
  end,
})
